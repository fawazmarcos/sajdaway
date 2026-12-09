@if($items->hasPages())
    <div class="pager">
        @if($items->previousPageUrl())<a href="{{ $items->previousPageUrl() }}">← Précédente</a>@endif
        Page {{ $items->currentPage() }} sur {{ $items->lastPage() }}
        @if($items->nextPageUrl())<a href="{{ $items->nextPageUrl() }}">Suivante →</a>@endif
    </div>
@endif
