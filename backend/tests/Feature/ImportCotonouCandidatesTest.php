<?php

namespace Tests\Feature;

use App\Models\Mosque;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ImportCotonouCandidatesTest extends TestCase
{
    use RefreshDatabase;

    public function test_unverified_candidates_are_not_imported_by_default(): void
    {
        $this->artisan('pilot:import-candidates')
            ->expectsOutputToContain('0 candidate(s) vérifiée(s) prête(s) à importer.')
            ->assertExitCode(0);

        $this->assertDatabaseCount('mosques', 0);
        $this->assertSame(0, Mosque::query()->count());
    }
}
