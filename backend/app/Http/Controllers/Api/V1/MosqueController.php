<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\ListCitiesRequest;
use App\Http\Requests\ListMosquesRequest;
use App\Http\Resources\MosqueResource;
use App\Models\Mosque;
use App\Models\MosqueSearch;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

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

    public function show(Mosque $mosque): MosqueResource
    {
        abort_unless($mosque->publication_status === 'published', 404);

        return MosqueResource::make($mosque->load('source.contributor'));
    }
}
