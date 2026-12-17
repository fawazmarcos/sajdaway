SajdaWay · {!! $section !!}
{!! $headline !!}

{!! $greeting !!}

@foreach ($introLines as $line)
{!! $line !!}

@if ($loop->first && $code !== null)
{!! $code !!}

@endif
@endforeach
L’équipe SajdaWay
© {{ date('Y') }} MacoTech
