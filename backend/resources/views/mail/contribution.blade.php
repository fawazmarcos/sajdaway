<!doctype html>
<html lang="fr">
<head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>{{ $subject }}</title></head>
<body style="margin:0;background:#fcfaf5;color:#193731;font:16px/1.55 Arial,sans-serif">
<main style="max-width:560px;margin:0 auto;padding:32px 22px;overflow-wrap:anywhere">
    <div style="color:#064f45;font-size:24px;font-weight:bold">SajdaWay</div>
    <h1 style="font: bold 23px Georgia,serif">{{ $greeting }}</h1>
    @foreach ($introLines as $line)
        <p>{{ $line }}</p>
    @endforeach
    <p style="border-top:1px solid #dedfd7;padding-top:16px;color:#064f45">L’équipe SajdaWay</p>
</main>
</body>
</html>
