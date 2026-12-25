# VISAO PC - instala tudo o que o Visao precisa para operar este PC
$ErrorActionPreference = 'Continue'
$log = Join-Path $PSScriptRoot 'install-visao-pc.log'
function Registar($m){ $linha = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + ' ' + $m; Write-Host $linha; Add-Content $log $linha }
Registar '=== VISAO PC ==='

function ConfigurarUltraVncLocalhost {
  # VNC listens on localhost only; the assistant reaches 127.0.0.1:5900
  # through an SSH tunnel. Web viewer port 5800 stays closed.
  # Empty VNC password by design: loopback only, SSH key + tunnel is the authentication. Never expose 5900 beyond localhost.
  $inis = @('C:\ProgramData\UltraVNC\ultravnc.ini','C:\Program Files\uvnc\UltraVNC\ultravnc.ini') | Where-Object { Test-Path $_ }
  if (-not $inis) {
    Registar 'WARNING: ultravnc.ini not found, VNC NOT restricted to localhost. Enable Loopback Only in UltraVNC Server settings.'
    return $false
  }
  $valores = [ordered]@{ LoopbackOnly='1'; AllowLoopback='1'; HTTPConnect='0'; AuthRequired='0'; EnableDriver='0'; passwd=''; passwd2=''; SocketConnect='1'; AutoPortSelect='0'; PortNumber='5900' }
  foreach ($ini in $inis) {
    try {
      Copy-Item $ini "$ini.bak-visao" -Force -ErrorAction SilentlyContinue
      $linhas = @(Get-Content $ini -ErrorAction Stop)
      foreach ($chave in $valores.Keys) {
        $nova = "$chave=$($valores[$chave])"
        if ($linhas -match "^$chave=") {
          $linhas = @($linhas -replace "^$chave=.*", $nova)
        } else {
          $idx = [Array]::IndexOf($linhas, '[admin]')
          if ($idx -lt 0) { $linhas += '[admin]'; $linhas += $nova }
          elseif ($idx -eq ($linhas.Count - 1)) { $linhas += $nova }
          else { $linhas = @($linhas[0..$idx]) + $nova + @($linhas[($idx+1)..($linhas.Count-1)]) }
        }
      }
      Set-Content -Path $ini -Value $linhas -Encoding ASCII
    } catch {
      Registar "WARNING: could not update $ini, VNC may not be restricted to localhost."
      return $false
    }
  }
  return $true
}

# 1. Tailscale
if (-not (Test-Path 'C:\Program Files\Tailscale\tailscale.exe')) {
    Registar 'A instalar Tailscale...'
    winget install --id Tailscale.Tailscale --exact --silent --accept-package-agreements --accept-source-agreements
}
$job = Start-Job { & 'C:\Program Files\Tailscale\tailscale.exe' up }; if (-not (Wait-Job $job -Timeout 20)) { Stop-Job $job; Write-Host 'Tailscale sign-in pending in the browser. Continuing...' }; Remove-Job $job -Force -ErrorAction SilentlyContinue
Registar 'Tailscale ligado (confirma o login no navegador se pedir)'

# 2. OpenSSH Server
$cap = Get-WindowsCapability -Online -Name 'OpenSSH.Server*' | Select-Object -First 1
if ($cap.State -ne 'Installed') {
    Registar 'A instalar OpenSSH Server (pode demorar minutos)...'
    Add-WindowsCapability -Online -Name $cap.Name
}
Set-Service sshd -StartupType Automatic
Start-Service sshd
Registar 'SSH a correr'

# 3. UltraVNC
if (-not (Test-Path 'C:\Program Files\uvnc\UltraVNC\winvnc.exe')) {
    Registar 'A instalar UltraVNC...'
    winget install --id uvncbvba.UltraVNC --exact --silent --accept-package-agreements --accept-source-agreements
}
& 'C:\Program Files\uvnc\UltraVNC\winvnc.exe' -install
Start-Sleep -Seconds 3
$vncLocal = ConfigurarUltraVncLocalhost
Get-NetFirewallRule -DisplayName 'UltraVNC*' -ErrorAction SilentlyContinue | Disable-NetFirewallRule
try { Restart-Service uvnc_service -Force -ErrorAction Stop } catch { try { Start-Service uvnc_service -ErrorAction SilentlyContinue } catch { } }
if ($vncLocal) { Registar 'UltraVNC localhost only (127.0.0.1:5900), web viewer 5800 closed, SSH tunnel access' } else { Registar 'WARNING: UltraVNC NOT confirmed localhost-only, check Loopback Only in settings' }
Registar 'VNC sem palavra-passe, so localhost; entrada apenas por tunel SSH'

# 4. Gemini CLI
if (Get-Command node -ErrorAction SilentlyContinue) {
    if (-not (Get-Command gemini -ErrorAction SilentlyContinue)) {
        Registar 'A instalar Gemini CLI...'
        npm install -g @google/gemini-cli
    }
    Registar ('Gemini CLI: ' + (gemini --version))
} else {
    Registar 'Node.js nao encontrado, Gemini CLI nao instalado'
}

# 5. Scripts ligar/desligar no ambiente de trabalho
$desktop = [Environment]::GetFolderPath('Desktop')
Copy-Item (Join-Path $PSScriptRoot 'VISAO-ENABLE-ACCESS-v1.0.0.bat') $desktop -Force
Copy-Item (Join-Path $PSScriptRoot 'VISAO-DISABLE-ACCESS-v1.0.0.bat') $desktop -Force
Copy-Item (Join-Path $PSScriptRoot 'visao-enable-access-v1.0.0.ps1') $desktop -Force
Copy-Item (Join-Path $PSScriptRoot 'visao-disable-access-v1.0.0.ps1') $desktop -Force
Copy-Item (Join-Path $PSScriptRoot 'proxy-gemini-unsloth.py') $env:USERPROFILE -Force -ErrorAction SilentlyContinue
Registar 'Scripts de acesso copiados para o ambiente de trabalho'

# 6. Idempotent verification (safe to re-run; never overwrites user settings or keys)
Registar '=== VERIFICACAO ==='
foreach ($s in 'Tailscale','sshd','uvnc_service') {
  $svc = Get-Service $s -ErrorAction SilentlyContinue
  if ($svc) { Registar "$s : $($svc.Status), startup $($svc.StartType)" } else { Registar "$s : NAO INSTALADO" }
}
foreach ($porta in 22,5900,5800,8188,8888,11434) {
  $escuta = Get-NetTCPConnection -LocalPort $porta -State Listen -ErrorAction SilentlyContinue
  if ($escuta) { Registar "porta $porta : a escutar em $(($escuta.LocalAddress | Select-Object -Unique) -join ',')" }
  else { Registar "porta $porta : fechada" }
}
$vncEscuta = Get-NetTCPConnection -LocalPort 5900 -State Listen -ErrorAction SilentlyContinue
if ($vncEscuta -and ($vncEscuta.LocalAddress -notcontains '0.0.0.0')) { Registar 'VNC OK: so localhost, tunel SSH obrigatorio, sem palavra-passe' }
elseif ($vncEscuta) { Registar 'AVISO VNC: a escutar fora de localhost, nao usar ate corrigir LoopbackOnly' }
# Unsloth start task (created once, replaced on re-run)
$unslothBat = Join-Path $env:USERPROFILE 'visao-local\Unsloth.bat'
if (Test-Path $unslothBat) {
  try {
    $a = New-ScheduledTaskAction -Execute 'cmd.exe' -Argument "/c `"$unslothBat`""
    $t = New-ScheduledTaskTrigger -AtLogOn
    Register-ScheduledTask -TaskName 'VisaoUnslothStart' -Action $a -Trigger $t -Force | Out-Null
    Registar 'Tarefa VisaoUnslothStart registada (arranque com o Windows)'
  } catch { Registar "Tarefa Unsloth falhou: $($_.Exception.Message)" }
} else { Registar 'Unsloth.bat nao encontrado; tarefa nao criada (instala o Unsloth no menu)' }
# UI-TARS local preset (no keys, never overwrites)
$pastaLocal = Join-Path $env:USERPROFILE 'visao-local'; New-Item -ItemType Directory -Force $pastaLocal | Out-Null
$preset = Join-Path $pastaLocal 'ui-tars-preset.json'
if (-not (Test-Path $preset)) {
  @{ base_url='http://127.0.0.1:8888/v1'; model='fast-chat'; note='Local preset, no keys.' } | ConvertTo-Json | Set-Content $preset -Encoding UTF8
  Registar "Preset UI-TARS criado: $preset"
} else { Registar 'Preset UI-TARS ja existe, mantido' }
Registar 'Atalho de captura mantido no padrao do sistema, sem alteracao; nenhum atalho personalizado Ctrl+Alt+S configurado'
Registar "Log completo: $log"

Registar '=== FIM ==='
