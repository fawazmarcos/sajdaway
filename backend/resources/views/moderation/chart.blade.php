@php
    $peak = max(max(array_column($days, 'proposal')), max(array_column($days, 'report')));
@endphp
<section id="week">
    <h2>Nouveaux dépôts</h2>
    <small>7 derniers jours · Hors corrections</small>
    @if ($peak)
        <div class="legend"><span>Propositions</span><span>Signalements</span></div>
        <svg viewBox="0 0 350 160" aria-hidden="true">
            <path d="M0 24H350 M0 80H350 M0 136H350" stroke="#dde6df" stroke-dasharray="4 3"/>
            @foreach ($days as $i => $day)
                <g transform="translate({{ 25 + 50 * $i }} 136)">
                    @foreach(['proposal' => -9, 'report' => 9] as $type => $offset)
                        @php($height = $day[$type] * 112 / $peak)
                        <rect class="{{ $type }}" x="{{ $offset - 7 }}" y="{{ -$height }}" width="14" height="{{ $height }}" rx="4"><title>{{ $day[$type] }}</title></rect>
                        @if ($day[$type] && $peak < 100)
                            <text x="{{ $offset }}" y="{{ -$height - 5 }}">{{ $day[$type] }}</text>
                        @endif
                    @endforeach
                    <text y="19">{{ $day['date']->format('d/m') }}</text>
                </g>
            @endforeach
        </svg>
        <details>
            <summary>Voir les chiffres par jour</summary>
            <table>
                <thead><tr><th>Jour</th><th>Propositions</th><th>Signalements</th></tr></thead>
                <tbody>
                @foreach($days as $day)
                    <tr><th>{{ $day['date']->format('d/m') }}</th><td>{{ $day['proposal'] }}</td><td>{{ $day['report'] }}</td></tr>
                @endforeach
                </tbody>
            </table>
        </details>
    @else
        <p class="empty">Aucun nouveau dépôt ces sept derniers jours.</p>
    @endif
</section>
