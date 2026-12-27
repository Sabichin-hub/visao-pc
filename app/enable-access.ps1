Write-Host '=== VISAO PC v1.2.0 - ENABLE ACCESS ===' -ForegroundColor Cyan
$ts = 'C:\Program Files\Tailscale\tailscale.exe'
if (Test-Path $ts) {
    & $ts up
    Start-Process 'C:\Program Files\Tailscale\tailscale-ipn.exe' -ErrorAction SilentlyContinue
    Write-Host 'Tailscale: ligado'
} else {
    Write-Host 'Tailscale nao encontrado' -ForegroundColor Yellow
}
try {
    Start-Service sshd -ErrorAction Stop
    Write-Host 'SSH: a correr'
} catch {
    Write-Host 'SSH: precisa de administrador para arrancar, a tentar elevado...'
    Start-Process powershell -Verb RunAs -ArgumentList '-NoProfile','-Command','Start-Service sshd'
}
$proxy = Get-NetTCPConnection -State Listen -LocalPort 4000 -ErrorAction SilentlyContinue
if (-not $proxy) {
    Start-Process python -ArgumentList (Join-Path $env:USERPROFILE 'gemini-unsloth-proxy.py') -WindowStyle Hidden
    Write-Host 'Proxy Gemini local: arrancado na porta 4000'
} else {
    Write-Host 'Proxy Gemini local: ja estava a correr'
}
$uitars = Get-Process UI-TARS -ErrorAction SilentlyContinue
if (-not $uitars) {
    $uitars = Join-Path $env:LOCALAPPDATA 'UiTars\UI-TARS.exe'; if (Test-Path $uitars) { Start-Process $uitars } else { Write-Host 'UI-TARS not installed yet, skipping.' }
    Write-Host 'UI-TARS: open'
} else {
    Write-Host 'UI-TARS: ja estava open'
}
Write-Host ''
Write-Host 'Acesso do Visao LIGADO. Diz-me no chat o que queres fazer.' -ForegroundColor Green
Write-Host 'To disable, run the VISAO-DISABLE-ACCESS shortcut on the desktop'
try { Start-Service uvnc_service -ErrorAction Stop; Write-Host 'UltraVNC: a correr' } catch { Write-Host 'UltraVNC: ja estava a correr ou precisa de administrador' }
