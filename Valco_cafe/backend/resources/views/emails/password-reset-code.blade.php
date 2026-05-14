<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Valco Cafe Password Reset</title>
</head>
<body style="margin:0; padding:24px; background:#120907; color:#f8efe4; font-family:Arial, Helvetica, sans-serif;">
    <div style="max-width:560px; margin:0 auto; background:#1b100c; border:1px solid #3c2a20; border-radius:20px; padding:32px;">
        <p style="margin:0 0 12px; font-size:14px; letter-spacing:0.08em; text-transform:uppercase; color:#d8a251;">
            Valco Cafe
        </p>
        <h1 style="margin:0 0 16px; font-size:28px; line-height:1.2; color:#fff7ec;">
            Reset your password
        </h1>
        <p style="margin:0 0 18px; font-size:16px; line-height:1.6; color:#eadfce;">
            Use the code below to continue resetting your password in the app.
        </p>
        <div style="margin:0 0 18px; padding:18px 20px; background:#2a1811; border:1px solid #5a3c29; border-radius:16px; text-align:center;">
            <span style="font-size:32px; font-weight:700; letter-spacing:0.35em; color:#ffd48c;">
                {{ $resetCode }}
            </span>
        </div>
        <p style="margin:0 0 10px; font-size:15px; line-height:1.6; color:#eadfce;">
            This code expires in {{ $expiresInMinutes }} minutes.
        </p>
        <p style="margin:0; font-size:14px; line-height:1.6; color:#bcae9a;">
            If you did not request a password reset, you can ignore this email.
        </p>
    </div>
</body>
</html>
