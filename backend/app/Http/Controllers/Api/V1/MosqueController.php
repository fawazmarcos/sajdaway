<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\ListCitiesRequest;
use App\Http\Requests\ListMosquesRequest;
use App\Http\Resources\MosqueResource;
use App\Models\Mosque;
use App\Models\MosqueSearch;
use App\Models\PublishedPhoto;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Http\Response;

class MosqueController extends Controller
{
    public function cities(ListCitiesRequest $request): JsonResponse
    {
        $query = Mosque::query()->published()->select(['city', 'country'])->distinct();
        if ($prefix = $request->validated('search')) {
            $query->whereLike('city', $prefix.'%');
        }

        return response()->json(['data' => $query->orderBy('city')->orderBy('country')->limit(30)->get()]);
    }

    public function index(ListMosquesRequest $request, MosqueSearch $search): AnonymousResourceCollection
    {
        $page = $search->page($request->validated());

        return MosqueResource::collection($page->getCollection())->additional([
            'meta' => ['next_cursor' => $page->nextCursor()?->encode()],
        ]);
    }

    public function show(Mosque $mosque): JsonResponse
    {
        abort_unless($mosque->publication_status === 'published', 404);

        $mosque->load([
            'source.contributor',
            'source.photos' => fn ($query) => $query->where('status', 'published')->orderBy('id'),
        ]);

        return MosqueResource::make($mosque)->response()->header('Cache-Control', 'private, no-store');
    }

    public function photo(Mosque $mosque, string $photo, PublishedPhoto $renderer): Response
    {
        abort_unless($mosque->publication_status === 'published', 404);
        $source = $mosque->source()->where('status', 'published')->firstOrFail();
        $image = $source->photos()->where('status', 'published')->findOrFail($photo);

        return response($renderer->jpeg($image), 200, [
            'Content-Type' => 'image/jpeg',
            'X-Content-Type-Options' => 'nosniff',
            'Cache-Control' => 'private, no-store',
        ]);
    }
}
