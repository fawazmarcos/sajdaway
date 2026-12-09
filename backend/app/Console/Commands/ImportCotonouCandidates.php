<?php

namespace App\Console\Commands;

use App\Models\Mosque;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\Validator;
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

        $imported = 0;
        foreach ($rows as $candidate) {
            if (Validator::make($candidate, [
                'name' => ['required', 'string', 'max:160'],
                'city' => ['required', 'string', 'max:100'],
                'country' => ['required', 'string', 'max:100'],
                'source_reference' => ['required', 'string', 'max:2048'],
                'latitude' => ['required', 'numeric', 'between:-90,90'],
                'longitude' => ['required', 'numeric', 'between:-180,180'],
            ])->fails()) {
                $this->warn('Identification ou position invalide. Ligne ignorée.');

                continue;
            }
            $reference = trim($candidate['source_reference']);
            $key = hash('sha256', 'pilot:'.$reference);
            // An import must never edit or reactivate an existing listing, including legacy imports.
            $prefix = 'Source : '.$reference.PHP_EOL;
            if (Mosque::query()->where('source_key', $key)
                ->orWhere('description', 'Source : '.$reference)
                ->orWhereRaw('substr(description, 1, ?) = ?', [mb_strlen($prefix), $prefix])
                ->exists()) {
                continue;
            }
            if (Mosque::query()->where('latitude', $candidate['latitude'])->where('longitude', $candidate['longitude'])->exists()) {
                $this->warn('Position déjà enregistrée. Vérification manuelle requise.');

                continue;
            }
            $place = new Mosque([
                'name' => $candidate['name'], 'city' => $candidate['city'], 'country' => $candidate['country'],
                'description' => 'Source : '.$reference.PHP_EOL.($candidate['notes'] ?? ''),
                'latitude' => (float) $candidate['latitude'], 'longitude' => (float) $candidate['longitude'],
                'publication_status' => 'published', 'last_verified_at' => now(),
            ]);
            $place->source_key = $key;
            $place->save();
            $imported++;
        }

        $this->info(sprintf('%d candidate(s) vérifiée(s) importée(s).', $imported));

        return self::SUCCESS;
    }
}
