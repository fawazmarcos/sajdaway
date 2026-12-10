<?php

namespace App\Models;

use Illuminate\Support\Str;

final class MosqueIdentity
{
    // Retain non-Latin scripts: an ASCII-only transliteration can erase a name.
    private static function normalize(string $text): string
    {
        $lower = mb_strtolower(preg_replace('/(\p{Latin})\p{M}+/u', '$1', $text));
        $folded = preg_replace_callback('/\p{Latin}+/u', static fn (array $match) => Str::ascii($match[0]) ?: $match[0], $lower);

        return trim(preg_replace('/[^\pL\pM\pN]+/u', ' ', $folded));
    }

    public static function territory(string $country, string $city): string
    {
        return hash('sha256', self::normalize($country).'|'.self::normalize($city));
    }

    public static function key(string $country, string $city, ?string $value): ?string
    {
        $label = self::normalize($value ?? '');

        return $label === '' ? null : hash('sha256', self::normalize($country).'|'.self::normalize($city).'|'.$label);
    }
}
