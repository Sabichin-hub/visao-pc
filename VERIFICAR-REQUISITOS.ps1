# Visão PC v1.2.0 - verificar requisitos (só leitura)
Write-Host '=== REQUISITOS VISÃO PC v1.2.0 ===' -ForegroundColor Cyan
Write-Host ('Windows: ' + (Get-CimInstance Win32_OperatingSystem).Caption)
foreach ($s in 'Tailscale','sshd','uvnc_service') {
  $svc = Get-Service $s -ErrorAction SilentlyContinue
  if ($svc) { Write-Host "$s : $($svc.Status)" } else { Write-Host "$s : NAO INSTALADO" -ForegroundColor Yellow }
}
foreach ($p in 'C:\Program Files\Tailscale\tailscale.exe','C:\Program Files\Tailscale\tailscale-ipn.exe','C:\Program Files\uvnc\UltraVNC\winvnc.exe',(Join-Path $env:LOCALAPPDATA 'UiTars\UI-TARS.exe')) {
  if (Test-Path $p) { Write-Host "OK  $p" } else { Write-Host "FALTA  $p" -ForegroundColor Yellow }
}
foreach ($c in 'node','npm','gemini','python','git') {
  $cmd = Get-Command $c -ErrorAction SilentlyContinue
  if ($cmd) { Write-Host "$c : $($cmd.Source)" } else { Write-Host "$c : nao encontrado" -ForegroundColor Yellow }
}
Write-Host 'Processos:'
Get-Process tailscale-ipn,UI-TARS,winvnc -ErrorAction SilentlyContinue | Select-Object ProcessName,Id
Read-Host 'Enter para fechar'
