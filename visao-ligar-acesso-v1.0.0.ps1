Write-Host '=== VISAO - LIGAR ACESSO ===' -ForegroundColor Cyan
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
    Start-Process python -ArgumentList 'C:\Users\allse\proxy-gemini-unsloth.py' -WindowStyle Hidden
    Write-Host 'Proxy Gemini local: arrancado na porta 4000'
} else {
    Write-Host 'Proxy Gemini local: ja estava a correr'
}
$uitars = Get-Process UI-TARS -ErrorAction SilentlyContinue
if (-not $uitars) {
    Start-Process 'C:\Users\allse\AppData\Local\UiTars\UI-TARS.exe'
    Write-Host 'UI-TARS: aberto'
} else {
    Write-Host 'UI-TARS: ja estava aberto'
}
Write-Host ''
Write-Host 'Acesso do Visao LIGADO. Diz-me no chat o que queres fazer.' -ForegroundColor Green
Write-Host 'Para desligar, corre VISAO-DESLIGAR-ACESSO.bat'
try { Start-Service uvnc_service -ErrorAction Stop; Write-Host 'UltraVNC: a correr' } catch { Write-Host 'UltraVNC: ja estava a correr ou precisa de administrador' }
