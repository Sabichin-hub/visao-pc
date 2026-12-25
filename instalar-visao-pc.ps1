# VISAO PC - instala tudo o que o Visao precisa para operar este PC
$ErrorActionPreference = 'Continue'
$log = Join-Path $PSScriptRoot 'install-visao-pc.log'
function Registar($m){ $linha = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + ' ' + $m; Write-Host $linha; Add-Content $log $linha }
Registar '=== VISAO PC ==='

function ConfigurarUltraVncLocalhost {
  # VNC localhost only via SSH tunnel; 5800 closed. passwd/passwd2 belong in
  # [UltraVNC]; all other keys in [admin]. Wrong-section duplicates are removed.
  $inis = @('C:\ProgramData\UltraVNC\ultravnc.ini','C:\Program Files\uvnc\UltraVNC\ultravnc.ini') | Where-Object { Test-Path $_ }
  if (-not $inis) { Registar 'WARNING: ultravnc.ini not found, VNC NOT restricted to localhost.'; return $false }
  $secoes = [ordered]@{ 'UltraVNC'=[ordered]@{passwd='';passwd2=''}; 'admin'=[ordered]@{LoopbackOnly='1';AllowLoopback='1';HTTPConnect='0';AuthRequired='0';EnableDriver='0';EnableHook='1';InputsEnabled='1';MSLogonRequired='0';UseDSMPlugin='0';SocketConnect='1';AutoPortSelect='0';PortNumber='5900'} }
  foreach ($ini in $inis) {
    try {
      Copy-Item $ini "$ini.bak-visao" -Force -ErrorAction SilentlyContinue
      $linhas=@(Get-Content $ini -ErrorAction Stop); $saida=@(); $secao=''
      foreach($linha in $linhas){
        if($linha -match '^\[(.+)\]\s*$'){$secao=$Matches[1]}
        elseif($linha -match '^([^=]+)='){
          $k=$Matches[1].Trim(); $dono=$null
          foreach($sn in $secoes.Keys){ if($secoes[$sn].Contains($k)){$dono=$sn} }
          if($dono -and $secao -ne $dono){ continue }
          if($dono){ continue } # rewritten below once, in right section
        }
        $saida+=$linha
      }
      foreach($sn in $secoes.Keys){
        $idx=[Array]::IndexOf($saida,"[$sn]")
        $novas=@($secoes[$sn].Keys | ForEach-Object { "$_=$($secoes[$sn][$_])" })
        if($idx -lt 0){ $saida+=("[$sn]")+$novas }
        elseif($idx -eq $saida.Count-1){ $saida+=$novas }
        else { $saida=@($saida[0..$idx])+$novas+@($saida[($idx+1)..($saida.Count-1)]) }
      }
      Set-Content -Path $ini -Value $saida -Encoding ASCII
    } catch { Registar "WARNING: could not update $ini, VNC may not be restricted."; return $false }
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
$pastaLocal0 = Join-Path $env:USERPROFILE 'visao-local'; New-Item -ItemType Directory -Force $pastaLocal0 | Out-Null
$unslothExe = Join-Path $env:USERPROFILE '.unsloth\studio\bin\unsloth.exe'
$unslothLauncher = Join-Path $pastaLocal0 'start-unsloth.ps1'
if ((Test-Path $unslothExe) -and -not (Test-Path $unslothLauncher)) { "Set-Location `$env:USERPROFILE`r`n& '$unslothExe' studio -p 8888 *>> (Join-Path `$env:USERPROFILE 'visao-local\unsloth-start.log')`r`n" | Set-Content $unslothLauncher -Encoding ASCII }
$jarvis = @((Join-Path $env:LOCALAPPDATA 'OpenJarvis\bin\jarvis.cmd'),(Join-Path $env:LOCALAPPDATA 'OpenJarvis\src\.venv\Scripts\jarvis.exe')) | Where-Object { Test-Path $_ } | Select-Object -First 1
if ($jarvis -and -not (Test-Path (Join-Path $pastaLocal0 'OpenJarvis.bat'))) { "@echo off`r`nset JARVIS_SKIP_MODEL_PICK=1`r`n`"$jarvis`" chat --skip-runtime-panel %*`r`n" | Set-Content (Join-Path $pastaLocal0 'OpenJarvis.bat') -Encoding ASCII; Registar 'OpenJarvis.bat launcher created' }
$unslothBat = $unslothLauncher
if (Test-Path $unslothBat) {
  try {
    $a = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$unslothBat`""
    $t = New-ScheduledTaskTrigger -AtLogOn
    Register-ScheduledTask -TaskName 'VisaoUnslothStart' -Action $a -Trigger $t -Force | Out-Null
    Registar 'Tarefa VisaoUnslothStart registada (arranque com o Windows)'
  } catch { Registar "Tarefa Unsloth falhou: $($_.Exception.Message)" }
} else { Registar 'start-unsloth.ps1 nao criado (Unsloth nao encontrado); tarefa nao criada' }
# UI-TARS local preset (no keys, never overwrites)
$pastaLocal = Join-Path $env:USERPROFILE 'visao-local'; New-Item -ItemType Directory -Force $pastaLocal | Out-Null
$preset = Join-Path $pastaLocal 'ui-tars-preset.json'
if (-not (Test-Path $preset)) {
  @{ preset='Hugging Face for UI-TARS-1.5'; base_url='http://127.0.0.1:8888/v1'; model='fast-chat'; recommended_cpu_model='Qwen2.5-VL-3B-Instruct GGUF Q4_K_M + mmproj-F16'; note='Create key inside Unsloth Settings > API; Check Model Availability must pass.' } | ConvertTo-Json | Set-Content $preset -Encoding UTF8
  Registar "Preset UI-TARS criado: $preset"
} else { Registar 'Preset UI-TARS ja existe, mantido' }
Registar "Log completo: $log"

Set-Content (Join-Path $env:USERPROFILE 'visao-local\.visao-pc-configured') (Get-Date -Format o) -Encoding ASCII
Registar '=== FIM ==='
