<?php

namespace App\Models;

use Illuminate\Support\Facades\Storage;

final class PublishedPhoto
{
    // Decode pixels only. Never forward EXIF coordinates or the original file.
    public function jpeg(MosqueContributionPhoto $photo): string
    {
        $disk = Storage::disk('local');
        $bytes = $disk->get($photo->path);
        abort_unless(is_string($bytes) && strlen($bytes) === (int) $photo->size, 404);
        $info = @getimagesizefromstring($bytes);
        abort_unless($info && max($info[0], $info[1]) <= 4096
            && in_array($info[2], [IMAGETYPE_JPEG, IMAGETYPE_PNG, IMAGETYPE_WEBP], true), 404);

        $key = 'previews/v1/'.hash('sha256', $bytes).'.jpg';
        if ($cached = $disk->get($key)) {
            return $cached;
        }

        $source = @imagecreatefromstring($bytes);
        abort_unless($source, 404);
        $scale = min(1, 1600 / max($info[0], $info[1]));
        $width = max(1, (int) round($info[0] * $scale));
        $height = max(1, (int) round($info[1] * $scale));
        $canvas = imagecreatetruecolor($width, $height);
        imagefill($canvas, 0, 0, imagecolorallocate($canvas, 255, 255, 255));
        imagecopyresampled($canvas, $source, 0, 0, 0, 0, $width, $height, $info[0], $info[1]);

        ob_start();
        try {
            $ok = imagejpeg($canvas, null, 85);
            $jpeg = ob_get_contents();
        } finally {
            ob_end_clean();
        }
        abort_unless($ok && $jpeg, 503);
        $disk->put($key, $jpeg, 'private');

        return $jpeg;
    }
}
