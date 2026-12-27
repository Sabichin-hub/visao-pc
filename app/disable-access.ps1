Write-Host '=== VISAO PC v1.2.0 - DISABLE ACCESS ===' -ForegroundColor Cyan
try {
    Stop-Service sshd -ErrorAction Stop
    Write-Host 'SSH: parado'
} catch {
    Write-Host 'SSH: a parar com administrador...'
    Start-Process powershell -Verb RunAs -ArgumentList '-NoProfile','-Command','Stop-Service sshd'
}
$ts = 'C:\Program Files\Tailscale\tailscale.exe'
if (Test-Path $ts) {
    & $ts down
    Write-Host 'Tailscale: desligado'
}
Write-Host 'Acesso do Visao DESLIGADO.' -ForegroundColor Green
try { Stop-Service uvnc_service -ErrorAction Stop; Write-Host 'UltraVNC: parado' } catch { Write-Host 'UltraVNC: ja estava parado' }
