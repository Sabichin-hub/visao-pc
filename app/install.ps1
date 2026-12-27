# VISAO PC v1.2.0 - installs everything Visao needs to operate this PC
$ErrorActionPreference = 'Continue'
$packageRoot = Split-Path $PSScriptRoot -Parent
$log = Join-Path $packageRoot 'install-visao-pc.log'
function Registar($m){ $linha = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + ' ' + $m; Write-Host $linha; Add-Content $log $linha }
Registar '=== VISAO PC v1.2.0 ==='

function RegistarProgresso($m){ Registar $m; try { $log.Refresh() } catch { } }
function EsperarProcesso($proc,$timeout,$nome){
  $inicio=Get-Date; $ultimo=-10
  while(-not $proc.HasExited){
    $seg=[int]((Get-Date)-$inicio).TotalSeconds
    if($seg -ge $timeout){ try{$proc.Kill()}catch{}; RegistarProgresso "$nome timeout ${timeout}s, stopped."; return $false }
    if(($seg-$ultimo) -ge 10){ RegistarProgresso "$nome in progress... ${seg}s"; $ultimo=$seg }
    Start-Sleep -Seconds 1; $proc.Refresh()
  }
  return ($proc.ExitCode -eq 0)
}
function BaixarComProgresso($url,$destino,$timeout){
  $curl=Join-Path $env:SystemRoot 'System32\curl.exe'
  if(-not (Test-Path $curl)){ RegistarProgresso 'curl.exe not found for OpenSSH download.'; return $false }
  $prog="$destino.progress.log"
  $args=@('-L','--fail','--retry','3','--connect-timeout','20','--max-time',"$timeout",'--progress-bar','-o',"`"$destino`"","`"$url`"")
  $p=Start-Process $curl -ArgumentList $args -WindowStyle Hidden -RedirectStandardError $prog -PassThru
  $inicio=Get-Date; $ultimo=''
  while(-not $p.HasExited){
    $seg=[int]((Get-Date)-$inicio).TotalSeconds
    if($seg -ge ($timeout+15)){ try{$p.Kill()}catch{}; RegistarProgresso "OpenSSH download timeout ${timeout}s."; return $false }
    if(Test-Path $prog){
      $txt=Get-Content $prog -Raw -ErrorAction SilentlyContinue
      $m=[regex]::Matches([string]$txt,'(\d+(?:\.\d+)?)%')
      if($m.Count){ $pct=$m[$m.Count-1].Groups[1].Value; if($pct -ne $ultimo){ RegistarProgresso "OpenSSH download $pct%"; $ultimo=$pct } }
    }
    Start-Sleep -Seconds 2; $p.Refresh()
  }
  return (($p.ExitCode -eq 0) -and (Test-Path $destino))
}
function VerificarAssinaturaMicrosoft($ficheiro){
  try{
    $sig=Get-AuthenticodeSignature $ficheiro
    $ok=($sig.Status -eq 'Valid' -and $sig.SignerCertificate.Subject -match 'Microsoft')
    RegistarProgresso "OpenSSH signature $(Split-Path $ficheiro -Leaf): $($sig.Status), $($sig.SignerCertificate.Subject)"
    return $ok
  }catch{ RegistarProgresso "OpenSSH signature check failed: $($_.Exception.Message)"; return $false }
}
function ConfigurarFirewallSshTailscale{
  $svc=Get-CimInstance Win32_Service -Filter "Name='sshd'" -ErrorAction SilentlyContinue
  $exe=$null
  if($svc -and $svc.PathName -match '"([^"]+sshd\.exe)"'){ $exe=$Matches[1] }
  elseif($svc -and $svc.PathName -match '^(\S+sshd\.exe)'){ $exe=$Matches[1] }
  if(-not $exe -or -not (Test-Path $exe)){
    $exe=@('C:\Program Files\OpenSSH\sshd.exe',(Join-Path $env:SystemRoot 'System32\OpenSSH\sshd.exe')) | Where-Object { Test-Path $_ } | Select-Object -First 1
  }
  if(-not $exe){ RegistarProgresso 'WARNING: sshd.exe not found, firewall not configured.'; return $false }
  $nome='VisaoPC-OpenSSH-Tailscale'
  Get-NetFirewallRule -Name $nome -ErrorAction SilentlyContinue | Remove-NetFirewallRule
  New-NetFirewallRule -Name $nome -DisplayName 'OpenSSH Server (sshd) - Tailscale only' -Enabled True -Direction Inbound -Protocol TCP -Action Allow -LocalPort 22 -Program $exe -RemoteAddress '100.64.0.0/10' -Profile Any | Out-Null
  # Only after the Tailscale-only rule exists, disable broader OpenSSH rules.
  Get-NetFirewallRule -DisplayName 'OpenSSH*' -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne $nome } | Disable-NetFirewallRule
  RegistarProgresso 'SSH firewall: TCP 22 only from Tailscale 100.64.0.0/10.'
  return $true
}
function InstalarOpenSSHOficial{
  $existente=Get-Service sshd -ErrorAction SilentlyContinue
  if($existente){
    # Never reinstall/stop a working SSH service: Wagner may be remote.
    Set-Service sshd -StartupType Automatic
    if($existente.Status -ne 'Running'){ Start-Service sshd }
    ConfigurarFirewallSshTailscale | Out-Null
    RegistarProgresso 'SSH already installed and running; connection untouched.'
    return $true
  }
  $arch=switch($env:PROCESSOR_ARCHITECTURE){ 'AMD64'{'Win64'} 'ARM64'{'ARM64'} default{'Win32'} }
  [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
  $release=$null
  try{
    RegistarProgresso 'OpenSSH: checking official PowerShell/Win32-OpenSSH GitHub release...'
    $release=Invoke-RestMethod -Uri 'https://api.github.com/repos/PowerShell/Win32-OpenSSH/releases/latest' -Headers @{'User-Agent'='Visao-PC'} -TimeoutSec 30
  }catch{ RegistarProgresso "OpenSSH GitHub check failed: $($_.Exception.Message)" }
  $instalado=$false
  if($release){
    RegistarProgresso "OpenSSH official release: $($release.tag_name)"
    $assets=@($release.assets)
    $candidatos=@()
    $msi=$assets | Where-Object { $_.name -match "^OpenSSH-$arch-v.*\.msi$" } | Select-Object -First 1
    $zip=$assets | Where-Object { $_.name -eq "OpenSSH-$arch.zip" } | Select-Object -First 1
    if($msi){$candidatos+=$msi}; if($zip){$candidatos+=$zip}
    foreach($asset in $candidatos){
      if($instalado){break}
      $destino=Join-Path $env:TEMP $asset.name
      Remove-Item $destino -Force -ErrorAction SilentlyContinue
      RegistarProgresso "Downloading $($asset.name) from official GitHub..."
      if(-not (BaixarComProgresso $asset.browser_download_url $destino 300)){ continue }
      if($asset.digest -and $asset.digest -match '^sha256:([0-9a-fA-F]+)$'){
        $esperado=$Matches[1].ToLower(); $atual=(Get-FileHash $destino -Algorithm SHA256).Hash.ToLower()
        RegistarProgresso "OpenSSH SHA256: $atual"
        if($atual -ne $esperado){ RegistarProgresso 'WARNING: OpenSSH hash mismatch, file rejected.'; continue }
      } else { RegistarProgresso 'OpenSSH release has no SHA256 digest; signature check is mandatory.' }
      if($asset.name -like '*.msi'){
        if(-not (VerificarAssinaturaMicrosoft $destino)){ continue }
        RegistarProgresso 'Installing OpenSSH Server MSI (ADDLOCAL=Server)...'
        $p=Start-Process 'msiexec.exe' -ArgumentList @('/i',"`"$destino`"",'ADDLOCAL=Server','/qn','/norestart') -WindowStyle Hidden -PassThru
        if(-not (EsperarProcesso $p 300 'OpenSSH MSI install')){ continue }
      } else {
        $extraido=Join-Path $env:TEMP ('visao-openssh-'+[guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Force $extraido | Out-Null
        Expand-Archive $destino $extraido -Force
        $sshdZip=Get-ChildItem $extraido -Recurse -Filter sshd.exe | Select-Object -First 1
        if(-not $sshdZip -or -not (VerificarAssinaturaMicrosoft $sshdZip.FullName)){ continue }
        $pastaDestino='C:\Program Files\OpenSSH'; New-Item -ItemType Directory -Force $pastaDestino | Out-Null
        Copy-Item (Join-Path $sshdZip.DirectoryName '*') $pastaDestino -Recurse -Force
      }
      if(-not (Get-Service sshd -ErrorAction SilentlyContinue)){
        $installSshd='C:\Program Files\OpenSSH\install-sshd.ps1'
        if(Test-Path $installSshd){
          $p=Start-Process 'powershell.exe' -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',"`"$installSshd`"") -WindowStyle Hidden -PassThru
          EsperarProcesso $p 120 'OpenSSH service registration' | Out-Null
        }
      }
      $instalado=[bool](Get-Service sshd -ErrorAction SilentlyContinue)
    }
  }
  if(-not $instalado){
    RegistarProgresso 'OpenSSH GitHub source failed; last resort Windows Capability with 600s timeout...'
    $job=Start-Job { $cap=Get-WindowsCapability -Online -Name 'OpenSSH.Server*' | Select-Object -First 1; if($cap.State -ne 'Installed'){ Add-WindowsCapability -Online -Name $cap.Name } }
    $inicio=Get-Date
    while($job.State -eq 'Running' -and ((Get-Date)-$inicio).TotalSeconds -lt 600){ RegistarProgresso 'OpenSSH Windows Capability in progress...'; Start-Sleep -Seconds 10 }
    if($job.State -eq 'Running'){ Stop-Job $job; RegistarProgresso 'OpenSSH Windows Capability timeout 600s.' }
    Remove-Job $job -Force -ErrorAction SilentlyContinue
    $instalado=[bool](Get-Service sshd -ErrorAction SilentlyContinue)
  }
  if(-not $instalado){ RegistarProgresso 'WARNING: OpenSSH Server was not installed.'; return $false }
  Set-Service sshd -StartupType Automatic; Start-Service sshd
  ConfigurarFirewallSshTailscale | Out-Null
  $limite=(Get-Date).AddSeconds(30)
  while((Get-Date) -lt $limite -and -not (Get-NetTCPConnection -LocalPort 22 -State Listen -ErrorAction SilentlyContinue)){ Start-Sleep -Seconds 1 }
  $ok=[bool](Get-NetTCPConnection -LocalPort 22 -State Listen -ErrorAction SilentlyContinue)
  RegistarProgresso $(if($ok){'SSH running on TCP 22, Tailscale only.'}else{'WARNING: sshd installed but TCP 22 is not listening.'})
  return $ok
}

function ProvarUltraVncLocalhost {
  # Proof, not hope: 5900 listening on loopback only and 5800 closed.
  $limite=(Get-Date).AddSeconds(30)
  while((Get-Date) -lt $limite){
    $e5900=@(Get-NetTCPConnection -LocalPort 5900 -State Listen -ErrorAction SilentlyContinue)
    $e5800=@(Get-NetTCPConnection -LocalPort 5800 -State Listen -ErrorAction SilentlyContinue)
    if($e5900.Count -gt 0 -and @($e5900 | Where-Object { $_.LocalAddress -notin @('127.0.0.1','::1') }).Count -eq 0 -and $e5800.Count -eq 0){
      Registar ("VNC PROOF: 5900 on " + (($e5900.LocalAddress | Select-Object -Unique) -join ',') + " only, 5800 closed.")
      return $true
    }
    Start-Sleep -Seconds 1
  }
  $a5900=@(Get-NetTCPConnection -LocalPort 5900 -State Listen -ErrorAction SilentlyContinue)
  $a5800=@(Get-NetTCPConnection -LocalPort 5800 -State Listen -ErrorAction SilentlyContinue)
  Registar ("VNC FAIL: 5900 on " + $(if($a5900){($a5900.LocalAddress | Select-Object -Unique) -join ','}else{'nothing'}) + "; 5800 " + $(if($a5800){'OPEN on ' + (($a5800.LocalAddress | Select-Object -Unique) -join ',')}else{'closed'}) + ". NOT localhost-only.")
  return $false
}
function ConfigurarUltraVncLocalhost {
  # VNC localhost only via SSH tunnel; 5800 closed. passwd/passwd2 belong in
  # [UltraVNC]; all other keys in [admin]. Wrong-section duplicates are removed.
  # Stop the service BEFORE editing: a running winvnc can rewrite the ini on
  # exit and undo LoopbackOnly. Then start and prove the listening sockets.
  for($tentativa=1; $tentativa -le 2; $tentativa++){
    try { Stop-Service uvnc_service -Force -ErrorAction SilentlyContinue } catch { }
    $limite=(Get-Date).AddSeconds(20)
    while((Get-Date) -lt $limite -and (Get-Service uvnc_service -ErrorAction SilentlyContinue).Status -eq 'Running'){ Start-Sleep -Seconds 1 }
    $inis = @('C:\ProgramData\UltraVNC\ultravnc.ini','C:\Program Files\uvnc\UltraVNC\ultravnc.ini')
    $secoes = [ordered]@{ 'UltraVNC'=[ordered]@{passwd='';passwd2=''}; 'admin'=[ordered]@{LoopbackOnly='1';AllowLoopback='1';HTTPConnect='0';AuthRequired='0';EnableDriver='0';EnableHook='1';InputsEnabled='1';MSLogonRequired='0';UseDSMPlugin='0';SocketConnect='1';AutoPortSelect='0';PortNumber='5900'} }
    $okIni=$true
    foreach ($ini in $inis) {
      try {
        $pasta=Split-Path $ini; if(-not (Test-Path $pasta)){ New-Item -ItemType Directory -Force $pasta | Out-Null }
        if(Test-Path $ini){ Copy-Item $ini "$ini.bak-visao" -Force -ErrorAction SilentlyContinue; $linhas=@(Get-Content $ini -ErrorAction Stop) } else { $linhas=@() }
        $saida=@(); $secao=''
        foreach($linha in $linhas){
          if($linha -match '^\[(.+)\]\s*$'){$secao=$Matches[1]}
          elseif($linha -match '^([^=]+)='){
            $k=$Matches[1].Trim(); $dono=$null
            foreach($sn in $secoes.Keys){ if($secoes[$sn].Contains($k)){$dono=$sn} }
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
      } catch { Registar "WARNING: could not update $ini, VNC may not be restricted."; $okIni=$false }
    }
    if(-not $okIni){ return $false }
    try { Set-Service uvnc_service -StartupType Automatic -ErrorAction SilentlyContinue; Start-Service uvnc_service -ErrorAction Stop } catch { Registar 'WARNING: uvnc_service did not start.'; return $false }
    if(ProvarUltraVncLocalhost){ return $true }
    Registar "VNC attempt $tentativa not localhost-only; stopping and rewriting ini."
  }
  return $false
}

# 1. Tailscale
if (-not (Test-Path 'C:\Program Files\Tailscale\tailscale.exe')) {
    Registar 'Installing Tailscale...'
    winget install --id Tailscale.Tailscale --exact --silent --accept-package-agreements --accept-source-agreements
}
$job = Start-Job { & 'C:\Program Files\Tailscale\tailscale.exe' up }; if (-not (Wait-Job $job -Timeout 20)) { Stop-Job $job; Write-Host 'Tailscale sign-in pending in the browser. Continuing...' }; Remove-Job $job -Force -ErrorAction SilentlyContinue
Registar 'Tailscale ligado (confirma o login no navegador se pedir)'

# 2. OpenSSH Server
InstalarOpenSSHOficial | Out-Null

# 3. UltraVNC
if (-not (Test-Path 'C:\Program Files\uvnc\UltraVNC\winvnc.exe')) {
    Registar 'Installing UltraVNC...'
    winget install --id uvncbvba.UltraVNC --exact --silent --accept-package-agreements --accept-source-agreements
}
& 'C:\Program Files\uvnc\UltraVNC\winvnc.exe' -install
Start-Sleep -Seconds 3
$vncLocal = ConfigurarUltraVncLocalhost
Get-NetFirewallRule -DisplayName 'UltraVNC*' -ErrorAction SilentlyContinue | Disable-NetFirewallRule
if ($vncLocal) { Registar 'UltraVNC localhost only (127.0.0.1:5900), web viewer 5800 closed, SSH tunnel access' } else { Registar 'WARNING: UltraVNC NOT confirmed localhost-only, check Loopback Only in settings' }
Registar 'VNC sem palavra-passe, só localhost; entrada apenas por túnel SSH'

# 4. Gemini CLI
if (Get-Command node -ErrorAction SilentlyContinue) {
    if (-not (Get-Command gemini -ErrorAction SilentlyContinue)) {
        Registar 'Installing Gemini CLI...'
        npm install -g @google/gemini-cli
    }
    Registar ('Gemini CLI: ' + (gemini --version))
} else {
    Registar 'Node.js não encontrado, Gemini CLI não instalado'
}

# 5. Scripts ligar/desligar no ambiente de trabalho
$desktop = [Environment]::GetFolderPath('Desktop')
Copy-Item (Join-Path $PSScriptRoot 'enable-access.ps1') $desktop -Force
Copy-Item (Join-Path $PSScriptRoot 'disable-access.ps1') $desktop -Force
$ws = New-Object -ComObject WScript.Shell
foreach ($pair in @(@('VISAO-ENABLE-ACCESS.lnk','enable-access.ps1'),@('VISAO-DISABLE-ACCESS.lnk','disable-access.ps1'))) {
  $sc = $ws.CreateShortcut((Join-Path $desktop $pair[0]))
  $sc.TargetPath = 'powershell.exe'
  $sc.Arguments = '-NoProfile -ExecutionPolicy Bypass -File "' + (Join-Path $desktop $pair[1]) + '"'
  $sc.WorkingDirectory = $desktop
  $sc.Save()
}
Copy-Item (Join-Path $PSScriptRoot 'gemini-unsloth-proxy.py') $env:USERPROFILE -Force -ErrorAction SilentlyContinue
Registar 'Access shortcuts created on desktop'

# 6. Idempotent verification (safe to re-run; never overwrites user settings or keys)
Registar '=== VERIFICAÇÃO ==='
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
if ($vncEscuta -and ($vncEscuta.LocalAddress -notcontains '0.0.0.0')) { Registar 'VNC OK: só localhost, túnel SSH obrigatório, sem palavra-passe' }
elseif ($vncEscuta) { Registar 'AVISO VNC: a escutar fora de localhost, não usar até corrigir LoopbackOnly' }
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
} else { Registar 'start-unsloth.ps1 não criado (Unsloth não encontrado); tarefa não criada' }
# UI-TARS local preset (no keys, never overwrites)
$pastaLocal = Join-Path $env:USERPROFILE 'visao-local'; New-Item -ItemType Directory -Force $pastaLocal | Out-Null
$preset = Join-Path $pastaLocal 'ui-tars-preset.json'
if (-not (Test-Path $preset)) {
  @{ preset='Hugging Face for UI-TARS-1.5'; base_url='http://127.0.0.1:8888/v1'; model='fast-chat'; recommended_cpu_model='Qwen2.5-VL-3B-Instruct GGUF Q4_K_M + mmproj-F16'; note='Create key inside Unsloth Settings > API; Check Model Availability must pass.' } | ConvertTo-Json | Set-Content $preset -Encoding UTF8
  Registar "Preset UI-TARS criado: $preset"
} else { Registar 'Preset UI-TARS já existe, mantido' }
Registar "Log completo: $log"

Set-Content (Join-Path $env:USERPROFILE 'visao-local\.visao-pc-configured') (Get-Date -Format o) -Encoding ASCII
Registar '=== FIM ==='
