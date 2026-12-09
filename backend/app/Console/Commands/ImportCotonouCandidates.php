<?php

namespace App\Console\Commands;

use App\Models\Mosque;
use Illuminate\Console\Command;
use RuntimeException;

class ImportCotonouCandidates extends Command
{
    protected $signature = 'pilot:import-candidates
        {file=../docs/data/cotonou_candidates.csv : Chemin du registre CSV}
        {--publish-verified : Importer uniquement les lignes dont le statut est verified}';

    protected $description = 'Analyse ou importe les candidates Cotonou explicitement vérifiées';

    public function handle(): int
    {
        $path = base_path($this->argument('file'));

        if (! is_file($path)) {
            $this->error('Registre introuvable : '.$path);

            return self::FAILURE;
        }

        $handle = fopen($path, 'rb');
        if ($handle === false) {
            throw new RuntimeException('Impossible de lire le registre.');
        }

        $headers = fgetcsv($handle);
        if ($headers === false || ! in_array('verification_status', $headers, true)) {
            fclose($handle);
            $this->error('Le registre ne contient pas la colonne verification_status.');

            return self::FAILURE;
        }

        $rows = [];
        while (($row = fgetcsv($handle)) !== false) {
            if (count($row) !== count($headers)) {
                $this->warn('Ligne ignorée : nombre de colonnes invalide.');

                continue;
            }

            $candidate = array_combine($headers, $row);
            if (($candidate['verification_status'] ?? '') !== 'verified') {
                continue;
            }

            $rows[] = $candidate;
        }
        fclose($handle);

        if (! $this->option('publish-verified')) {
            $this->info(sprintf('%d candidate(s) vérifiée(s) prête(s) à importer.', count($rows)));
            $this->comment('Simulation terminée : aucune donnée publique n’a été modifiée.');

            return self::SUCCESS;
        }

        foreach ($rows as $candidate) {
            Mosque::updateOrCreate(
                [
                    'name' => $candidate['name'],
                    'city' => $candidate['city'],
                    'country' => $candidate['country'],
                ],
                [
                    'address' => null,
                    'description' => 'Source : '.$candidate['source_reference'].PHP_EOL.($candidate['notes'] ?? ''),
                    'latitude' => (float) $candidate['latitude'],
                    'longitude' => (float) $candidate['longitude'],
                    'publication_status' => 'published',
                    'last_verified_at' => now(),
                ],
            );
        }

        $this->info(sprintf('%d candidate(s) vérifiée(s) importée(s).', count($rows)));

        return self::SUCCESS;
    }
}
