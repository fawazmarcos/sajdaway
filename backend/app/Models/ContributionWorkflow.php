<?php

namespace App\Models;

use App\Notifications\ContributionStatusChanged;
use App\Notifications\NewModerationItem;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Notification;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;
use League\Flysystem\FilesystemException;

final class ContributionWorkflow
{
    public function __construct(private readonly MosqueMatches $matches) {}

    /**
     * @param  array<string,mixed>  $fields
     * @param  array<int,UploadedFile>  $photos
     */
    public function submit(User $author, array $fields, array $photos, ?int $id = null, int $revision = 1, string $action = 'keep'): MosqueContribution
    {
        return DB::transaction(function () use ($author, $fields, $photos, $id, $revision, $action): MosqueContribution {
            $author = User::query()->lockForUpdate()->findOrFail($author->id);
            $signed = $fields['visibility'] !== 'anonymous';
            if ($signed && ($fields['visibility'] !== $author->contributor_visibility || ($fields['visibility'] === 'pseudonym' && ! $author->pseudonym))) {
                throw ValidationException::withMessages(['visibility' => 'Vérifiez votre signature dans Mon compte.']);
            }
            $item = $id === null ? $author->contributions()->make() : $this->reopen($author, $id, $revision, $action);
            $item->fill($fields);
            $item->status = 'pending';
            $item->signed_by_author = $signed;
            $item->save();
            if ($id !== null) {
                ModerationJournal::proposal($item);
            }
            foreach ($photos as $file) {
                $this->storePhoto($item, $file);
            }
            DB::afterCommit(static function () use ($id, $item): void {
                $label = $id !== null ? 'Proposition corrigée' : 'Nouvelle contribution de mosquée';
                $revision = $item->revision ?? 1;
                $moderators = TerritoryScope::recipients($item->territory_key)->get();
                Notification::send($moderators, new NewModerationItem($label." n° {$item->id} · v{$revision}", "proposal:{$item->id}:{$revision}", $item->territory_key));
            });

            return $item;
        });
    }

    private function reopen(User $author, int $id, int $revision, string $action): MosqueContribution
    {
        $item = $author->contributions()->lockForUpdate()->findOrFail($id);
        abort_unless($item->status === 'needs_correction' && (int) $item->revision === $revision, 409, 'Actualisez vos contributions.');
        DB::table('contribution_corrections')->insert([
            ...$item->only(['revision', 'reviewed_by', 'reviewed_at', 'moderator_note']),
            'mosque_contribution_id' => $id, 'resubmitted_at' => now(),
        ]);
        $item->revision = $revision + 1;
        $item->reviewed_by = $item->reviewed_at = $item->moderator_note = null;
        if ($action === 'keep') {
            $item->photos()->update(['status' => 'pending']);
        } else {
            $paths = $item->photos()->pluck('path')->all();
            $item->photos()->delete();
            if ($paths) {
                DB::afterCommit(static function () use ($paths): void {
                    try {
                        if (! Storage::disk('local')->delete($paths)) {
                            Log::error('Nettoyage des photos remplacées à reprendre', ['paths' => $paths]);
                        }
                    } catch (FilesystemException $e) {
                        report($e);
                    }
                });
            }
        }

        return $item;
    }

    private function storePhoto(MosqueContribution $item, UploadedFile $file): void
    {
        $disk = Storage::disk('local');
        $directory = 'contributions/'.$item->id;
        $name = Str::uuid().'.'.$file->extension();
        $path = $directory.'/'.$name;
        DB::afterRollBack(static function () use ($disk, $path): void {
            try {
                if ($disk->delete($path)) {
                    return;
                }
            } catch (FilesystemException $exception) {
                report($exception);
            }
            Log::error('Nettoyage de photo à reprendre', ['path' => $path]);
        });
        try {
            $stored = $disk->putFileAs($directory, $file, $name, 'private');
            abort_unless($stored === $path && $disk->size($path) === $file->getSize(), 503, 'Stockage indisponible.');
        } catch (FilesystemException $exception) {
            report($exception);
            abort(503, 'Stockage indisponible.');
        }
        $item->photos()->create(['path' => $path, 'mime_type' => $file->getMimeType(), 'size' => $file->getSize()]);
    }

    public function review(MosqueContribution $item, User $actor, string $status, ?string $note, int $revision = 1, array $distinct = []): MosqueContribution
    {
        return DB::transaction(function () use ($item, $actor, $status, $note, $revision, $distinct): MosqueContribution {
            $scope = TerritoryScope::locked($actor);
            $scope->proposals()->lockForUpdate()->findOrFail($item->id);
            $updated = $scope->proposals()->whereKey($item->id)->where('revision', $revision)->where('status', 'pending')->update([
                'status' => $status,
                'moderator_note' => $note,
                'reviewed_by' => $actor->id,
                'reviewed_at' => now(),
            ]);
            abort_unless($updated === 1, 409, 'Cette contribution a déjà été traitée.');
            $item->refresh();
            $placeId = null;
            if ($status === 'published') {
                $placeId = $this->publish($item, $this->matches->verify($item, $distinct));
            } else {
                $item->photos()->update(['status' => $status]);
            }
            ModerationJournal::proposal($item, $placeId);
            DB::afterCommit(static fn () => $item->contributor()->firstOrFail()->notify(new ContributionStatusChanged($item)));

            return $item;
        }, 3);
    }

    private function publish(MosqueContribution $item, array $distinct): int
    {
        // Private files stay at stable paths. Only the database controls visibility.
        $disk = Storage::disk('local');
        foreach ($item->photos()->get() as $photo) {
            try {
                abort_unless($disk->exists($photo->path) && $disk->size($photo->path) === (int) $photo->size, 503, 'Photo indisponible.');
            } catch (FilesystemException $exception) {
                report($exception);
                abort(503, 'Photo indisponible.');
            }
        }
        $mosque = new Mosque($item->only(['name', 'description', 'address', 'city', 'country', 'latitude', 'longitude']));
        $mosque->mosque_contribution_id = $item->id;
        $mosque->distinct_from = $distinct;
        $mosque->publication_status = 'published';
        $mosque->last_verified_at = now();
        try {
            $mosque->save();
        } catch (UniqueConstraintViolationException) {
            abort(409, 'Une fiche existe déjà pour cette contribution.');
        }
        PrayerObservation::record($mosque, $item->prayer ?? [], $item->user_id, $item->reviewed_by);
        $item->photos()->update(['status' => 'published']);

        return $mosque->id;
    }

    public function withdraw(Mosque $mosque, User $actor, string $reason, ?MosqueReport $report = null): void
    {
        DB::transaction(static function () use ($mosque, $actor, $reason, $report): void {
            $scope = TerritoryScope::locked($actor);
            $scope->mosques()->lockForUpdate()->findOrFail($mosque->id);
            $updated = $scope->mosques()->whereKey($mosque->id)->published()->update([
                'publication_status' => 'archived',
                'withdrawn_by' => $actor->id,
                'withdrawn_at' => now(),
                'withdrawal_reason' => $reason,
            ]);
            abort_unless($updated === 1, 409, 'Cette fiche n’est plus publiée.');
            // A report-driven withdrawal is logged once, with its resolution and reply.
            if ($report === null) {
                ModerationJournal::withdrawal($mosque->refresh());
            }
            if ($mosque->mosque_contribution_id !== null) {
                MosqueContributionPhoto::query()->where('mosque_contribution_id', $mosque->mosque_contribution_id)->update(['status' => 'archived']);
            }
        }, 3);
    }
}
