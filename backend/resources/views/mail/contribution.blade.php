<!doctype html>
<html lang="fr">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width,initial-scale=1">
    <title>{{ $subject }}</title>
</head>
<body style="margin:0;background:#f6f4ed;color:#193731;font:16px/1.6 Arial,sans-serif">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0">
<tr><td align="center" style="padding:24px 12px">
    <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:560px;table-layout:fixed;text-align:left;background:#fffdfa;border-radius:20px">
        <tr><td bgcolor="#064f45" style="padding:24px 26px;border-radius:20px 20px 0 0;color:white">
            <div style="font:bold 23px Arial,sans-serif">SajdaWay</div>
            <div style="margin-top:24px;font:bold 12px Arial,sans-serif;color:#ffcf84;letter-spacing:2px;text-transform:uppercase">{{ $section }}</div>
            <h1 style="margin:8px 0 0;font:bold 28px/1.2 Georgia,serif">{{ $headline }}</h1>
        </td></tr>
        <tr><td style="padding:24px 26px;overflow-wrap:anywhere;word-break:break-word">
            <strong>{{ $greeting }}</strong>
            @foreach ($introLines as $line)
                <p style="margin:14px 0 0">{{ $line }}</p>
                @if ($loop->first && $code !== null)
                    <div dir="ltr" style="margin-top:16px;padding:16px;border-radius:12px;background:#e6f2ed;color:#064f45;word-break:break-all;font:bold {{ strlen($code) === 6 ? 30 : 16 }}px/1.6 monospace;letter-spacing:{{ strlen($code) === 6 ? 5 : 0 }}px">{{ $code }}</div>
                @endif
            @endforeach
        </td></tr>
        <tr><td style="border-top:1px solid #e6e3d9;padding:18px 26px;color:#064f45;font-weight:bold">L’équipe SajdaWay<br><span style="font-size:12px;color:#526961">© {{ date('Y') }} MacoTech</span></td></tr>
    </table>
</td></tr>
</table>
</body>
</html>
