$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$backend = Join-Path $root "backend"
$frontend = Join-Path $root "frontend"
$mobile = Join-Path $root "mobile"
$php = "C:\xampp\php\php.exe"
$npm = "C:\Program Files\nodejs\npm.cmd"

function Get-LocalIPv4 {
    $address = Get-NetIPAddress -AddressFamily IPv4 |
        Where-Object {
            $_.IPAddress -notlike '127.*' -and
            $_.IPAddress -notlike '169.254.*' -and
            $_.ValidLifetime -ne ([TimeSpan]::Zero)
        } |
        Sort-Object InterfaceMetric |
        Select-Object -First 1 -ExpandProperty IPAddress

    if ([string]::IsNullOrWhiteSpace($address)) {
        return '127.0.0.1'
    }

    return $address
}

function Get-AdbPath {
    $command = Get-Command adb.exe -ErrorAction SilentlyContinue
    if ($null -ne $command) {
        return $command.Source
    }

    $candidate = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'
    if (Test-Path $candidate) {
        return $candidate
    }

    return $null
}

function Ensure-AdbReverse {
    $adb = Get-AdbPath
    if ($null -eq $adb) {
        Write-Warning "adb.exe was not found. USB debugging reverse forwarding was not set up automatically."
        Write-Warning "Use: adb reverse tcp:8000 tcp:8000"
        return
    }

    try {
        $output = & $adb reverse tcp:8000 tcp:8000 2>&1
        if ($LASTEXITCODE -ne 0) {
            Write-Warning "adb reverse failed. The phone may not be connected or authorized."
            Write-Warning $output
            return
        }

        Write-Host "adb reverse tcp:8000 tcp:8000 configured."
    } catch {
        Write-Warning "adb reverse could not be configured automatically."
        Write-Warning $_.Exception.Message
    }
}

function Start-ServiceWindow {
    param(
        [string]$Title,
        [string]$WorkingDirectory,
        [string]$Command
    )

    Start-Process powershell.exe -ArgumentList @(
        "-NoExit",
        "-Command",
        "`$Host.UI.RawUI.WindowTitle = '$Title'; Set-Location '$WorkingDirectory'; $Command"
    ) | Out-Null
}

Start-ServiceWindow `
    -Title "ValcoCafe Backend" `
    -WorkingDirectory $backend `
    -Command "& '$php' artisan serve --host=0.0.0.0 --port=8000"

Start-ServiceWindow `
    -Title "ValcoCafe Frontend" `
    -WorkingDirectory $frontend `
    -Command "& '$npm' run dev -- --host 127.0.0.1 --port 5173"

Start-ServiceWindow `
    -Title "ValcoCafe Mobile" `
    -WorkingDirectory $mobile `
    -Command "& '$npm' run start -- --lan --port 8082"

Ensure-AdbReverse

Write-Host "Started ValcoCafe services in separate windows."
Write-Host "Backend:  http://127.0.0.1:8000 (LAN: http://$(Get-LocalIPv4):8000)"
Write-Host "Frontend: http://127.0.0.1:5173"
Write-Host "Mobile:   Expo LAN on port 8082"
Write-Host "USB:      adb reverse tcp:8000 tcp:8000"
