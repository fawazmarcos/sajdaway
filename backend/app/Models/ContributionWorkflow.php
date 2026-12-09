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
    /**
     * @param  array<string,mixed>  $fields
     * @param  array<int,UploadedFile>  $photos
     */
    public function submit(User $author, array $fields, array $photos): MosqueContribution
    {
        return DB::transaction(function () use ($author, $fields, $photos): MosqueContribution {
            $author = User::query()->lockForUpdate()->findOrFail($author->id);
            $signed = $fields['visibility'] !== 'anonymous';
            if ($signed && ($fields['visibility'] !== $author->contributor_visibility || ($fields['visibility'] === 'pseudonym' && ! $author->pseudonym))) {
                throw ValidationException::withMessages(['visibility' => 'Vérifiez votre signature dans Mon compte.']);
            }
            $item = $author->contributions()->make($fields + ['status' => 'pending']);
            $item->signed_by_author = $signed;
            $item->save();
            foreach ($photos as $file) {
                $this->storePhoto($item, $file);
            }
            DB::afterCommit(static function (): void {
                $moderators = User::query()->whereIn('role', ['moderator', 'admin'])->get();
                Notification::send($moderators, new NewModerationItem('Nouvelle contribution de mosquée'));
            });

            return $item;
        });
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

    public function review(MosqueContribution $item, User $actor, string $status, ?string $note): MosqueContribution
    {
        return DB::transaction(function () use ($item, $actor, $status, $note): MosqueContribution {
            $updated = MosqueContribution::query()->whereKey($item->id)->where('status', 'pending')->update([
                'status' => $status,
                'moderator_note' => $note,
                'reviewed_by' => $actor->id,
                'reviewed_at' => now(),
            ]);
            abort_unless($updated === 1, 409, 'Cette contribution a déjà été traitée.');
            $item->refresh();
            if ($status === 'published') {
                $this->publish($item);
            } else {
                $item->photos()->update(['status' => $status]);
            }
            DB::afterCommit(static fn () => $item->contributor()->firstOrFail()->notify(new ContributionStatusChanged($item)));

            return $item;
        }, 3);
    }

    private function publish(MosqueContribution $item): void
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
        $mosque->publication_status = 'published';
        $mosque->last_verified_at = now();
        try {
            $mosque->save();
        } catch (UniqueConstraintViolationException) {
            abort(409, 'Une fiche existe déjà pour cette contribution ou ce nom dans cette ville.');
        }
        $item->photos()->update(['status' => 'published']);
    }

    public function withdraw(Mosque $mosque, User $actor, string $reason): void
    {
        DB::transaction(static function () use ($mosque, $actor, $reason): void {
            $updated = Mosque::query()->whereKey($mosque->id)->published()->update([
                'publication_status' => 'archived',
                'withdrawn_by' => $actor->id,
                'withdrawn_at' => now(),
                'withdrawal_reason' => $reason,
            ]);
            abort_unless($updated === 1, 409, 'Cette fiche n’est plus publiée.');
            if ($mosque->mosque_contribution_id !== null) {
                MosqueContributionPhoto::query()->where('mosque_contribution_id', $mosque->mosque_contribution_id)->update(['status' => 'archived']);
            }
        }, 3);
    }
}
