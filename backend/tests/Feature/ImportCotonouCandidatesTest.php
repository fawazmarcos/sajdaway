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

    public function test_import_preserves_existing_namesakes_and_does_not_reactivate_a_withdrawn_place(): void
    {
        $original = Mosque::factory()->create(['name' => 'Centrale', 'latitude' => 6.38, 'longitude' => 2.4, 'address' => 'Nord']);
        $path = tempnam(base_path(), 'cotonou-');
        try {
            file_put_contents($path, implode("\n", [
                'name,city,country,latitude,longitude,source_reference,verification_status',
                'Centrale,Cotonou,Bénin,6.36,2.4,ref1,verified',
                'Alias,Cotonou,Bénin,6.36,2.4,ref2,verified',
                'Autre,Cotonou,Bénin,6.37,2.4,ref1,verified',
            ]));
            $options = ['file' => basename($path), '--publish-verified' => true];
            $this->artisan('pilot:import-candidates', $options)->assertSuccessful();
            $second = Mosque::whereNotNull('source_key')->sole();
            $second->update(['publication_status' => 'archived']);
            $this->artisan('pilot:import-candidates', $options)->assertSuccessful();
            $this->assertDatabaseCount('mosques', 2);
            $this->assertSame('archived', $second->fresh()->publication_status);
            $this->assertSame(6.36, $second->fresh()->latitude);
            $this->assertSame('Nord', $original->fresh()->address);
        } finally {
            unlink($path);
        }
    }
}
