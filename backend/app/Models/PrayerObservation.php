<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class PrayerObservation extends Model
{
    public const LABELS = ['jumuah' => 'Prière du vendredi (Joumou’a)', 'women_space' => 'Espace de prière pour les femmes', 'ablutions' => 'Ablutions sur place'];

    protected $guarded = ['id'];

    protected function casts(): array
    {
        return ['available' => 'boolean', 'reviewed_at' => 'datetime', 'previous_id' => 'integer'];
    }

    public function mosque(): BelongsTo
    {
        return $this->belongsTo(Mosque::class);
    }

    public static function rules(bool $required): array
    {
        return [
            'prayer' => [$required ? 'required' : 'sometimes', 'array:jumuah,women_space,ablutions,women_entrance', ...($required ? ['min:1'] : [])],
            ...array_fill_keys(array_map(fn ($key) => 'prayer.'.$key, array_keys(self::LABELS)), ['sometimes', 'required', 'string', 'in:yes,no']),
            'prayer.women_entrance' => ['sometimes', 'required', 'prohibited_unless:prayer.women_space,yes', 'string', 'max:200'],
        ];
    }

    public static function record(Mosque $place, array $answers, int $author, ?int $reviewer = null): void
    {
        foreach (self::LABELS as $feature => $label) {
            if (! isset($answers[$feature])) {
                continue;
            }
            $rows = self::where('mosque_id', $place->id)->where('feature', $feature);
            abort_if((clone $rows)->where('status', 'pending')->where('user_id', $author)->exists(), 409, 'Vous avez déjà proposé une réponse pour ce renseignement.');
            self::create([
                'mosque_id' => $place->id, 'feature' => $feature, 'user_id' => $author,
                'available' => $answers[$feature] === 'yes',
                'entrance' => $feature === 'women_space' && $answers[$feature] === 'yes' ? ($answers['women_entrance'] ?? null) : null,
                'status' => $reviewer ? 'verified' : 'pending', 'reviewed_by' => $reviewer,
                'reviewed_at' => $reviewer ? now() : null,
                'previous_id' => $rows->where('status', 'verified')->value('id'),
            ]);
        }
    }
}
