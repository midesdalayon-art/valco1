$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$backend = Join-Path $root "backend"
$mobile = Join-Path $root "mobile"
$php = "C:\xampp\php\php.exe"
$npm = "C:\Program Files\nodejs\npm.cmd"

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
        Write-Warning "adb.exe was not found. Run adb reverse manually if you want USB localhost forwarding."
        Write-Warning "Example: adb reverse tcp:8000 tcp:8000"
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

Start-ServiceWindow `
    -Title "ValcoCafe Backend" `
    -WorkingDirectory $backend `
    -Command "& '$php' artisan serve --host=0.0.0.0 --port=8000"

Start-ServiceWindow `
    -Title "ValcoCafe Mobile" `
    -WorkingDirectory $mobile `
    -Command "& '$npm' run start -- --lan --port 8082"

Ensure-AdbReverse

Write-Host "Started ValcoCafe backend and mobile app windows."
Write-Host "Backend: http://127.0.0.1:8000"
Write-Host "USB:     adb reverse tcp:8000 tcp:8000"
Write-Host "Mobile:  Expo dev server on port 8082"
