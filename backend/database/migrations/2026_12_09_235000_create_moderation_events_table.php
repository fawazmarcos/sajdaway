<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('moderation_events', function (Blueprint $table): void {
            $table->id();
            $table->enum('kind', ['proposal', 'report', 'mosque']);
            $table->unsignedBigInteger('case_id');
            $table->string('action', 40);
            $table->unsignedInteger('revision')->nullable();
            // Logical references survive account removal without cascading edits.
            $table->unsignedBigInteger('actor_id')->nullable();
            $table->unsignedBigInteger('mosque_id')->nullable();
            $table->unsignedBigInteger('photo_id')->nullable();
            $table->text('note')->nullable();
            $table->text('reply')->nullable();
            $table->boolean('imported')->default(false);
            $table->timestamp('occurred_at');
            $table->index(['occurred_at', 'id']);
            $table->index(['kind', 'case_id', 'occurred_at']);
            $table->index(['actor_id', 'occurred_at']);
            $table->index(['action', 'occurred_at']);
            $table->index(['mosque_id', 'occurred_at']);
        });

        $this->importHistory();
        if (DB::getDriverName() === 'pgsql') {
            DB::unprepared(<<<'SQL'
                CREATE OR REPLACE FUNCTION prevent_moderation_edit() RETURNS trigger LANGUAGE plpgsql AS $$
                BEGIN
                    RAISE EXCEPTION 'Immutable moderation journal';
                END;
                $$;
                CREATE TRIGGER protect_moderation_events BEFORE UPDATE OR DELETE OR TRUNCATE
                ON moderation_events FOR EACH STATEMENT EXECUTE FUNCTION prevent_moderation_edit();
            SQL);
        } else {
            // SQLite REPLACE may delete a conflicting row without firing a DELETE trigger.
            DB::unprepared("CREATE TRIGGER protect_moderation_replace BEFORE INSERT ON moderation_events
                WHEN EXISTS (SELECT 1 FROM moderation_events WHERE id=NEW.id)
                BEGIN SELECT RAISE(ABORT, 'Immutable moderation journal'); END");
            foreach (['UPDATE', 'DELETE'] as $op) {
                DB::unprepared("CREATE TRIGGER protect_moderation_$op BEFORE $op ON moderation_events
                    BEGIN SELECT RAISE(ABORT, 'Immutable moderation journal'); END");
            }
        }
    }

    private function importHistory(): void
    {
        $events = DB::table('moderation_events');
        $common = ['kind', 'case_id', 'action', 'occurred_at', 'imported'];
        $review = [...$common, 'actor_id', 'note', 'revision'];
        $events->insertUsing($review, DB::table('contribution_corrections')->whereNotNull('reviewed_at')
            ->selectRaw("'proposal', mosque_contribution_id, 'needs_correction', reviewed_at, TRUE, reviewed_by, moderator_note, revision"));
        $events->insertUsing([...$common, 'revision'], DB::table('contribution_corrections')
            ->selectRaw("'proposal', mosque_contribution_id, 'resubmitted', resubmitted_at, TRUE, revision + 1"));
        $events->insertUsing([...$review, 'mosque_id'], DB::table('mosque_contributions as c')
            ->leftJoin('mosques as m', 'm.mosque_contribution_id', '=', 'c.id')
            ->whereNotNull('c.reviewed_at')->where('c.status', '!=', 'pending')
            ->selectRaw("'proposal', c.id, c.status, c.reviewed_at, TRUE, c.reviewed_by, c.moderator_note, c.revision, m.id"));
        $events->insertUsing([...$common, 'actor_id', 'note', 'reply', 'mosque_id', 'photo_id'],
            DB::table('mosque_reports')->whereNotNull('reviewed_at')->whereIn('status', ['resolved', 'dismissed'])
                ->selectRaw("'report', id, CASE withdrawal WHEN 'photo' THEN 'withdraw_photo' WHEN 'mosque' THEN 'withdraw_mosque' ELSE status END,
                reviewed_at, TRUE, reviewed_by, moderator_note, reporter_reply, mosque_id, photo_id"));
        $events->insertUsing([...$common, 'actor_id', 'note', 'mosque_id'], DB::table('mosques as m')
            ->whereNotNull('m.withdrawn_at')->whereNotExists(fn ($q) => $q->selectRaw('1')->from('mosque_reports')
            ->whereColumn('mosque_id', 'm.id')->where('withdrawal', 'mosque')->where('status', 'resolved')->whereNotNull('reviewed_at'))
            ->selectRaw("'mosque', m.id, 'withdraw_mosque', m.withdrawn_at, TRUE, m.withdrawn_by, m.withdrawal_reason, m.id"));
    }

    public function down(): void
    {
        if (DB::table('moderation_events')->where('imported', false)->exists()) {
            throw new RuntimeException('Retour bloqué pour préserver les événements de modération.');
        }
        Schema::dropIfExists('moderation_events');
        if (DB::getDriverName() === 'pgsql') {
            DB::statement('DROP FUNCTION IF EXISTS prevent_moderation_edit()');
        }
    }
};
