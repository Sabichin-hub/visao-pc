# Visao PC - Menu configuravel de instalacao v1.1.0
# Copyright (c) 2026 Wagner Guimaraes Cilento Junior (GitHub: Sabichin-hub)
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$form = New-Object System.Windows.Forms.Form
$form.Text = 'Visao PC v1.1.0 - Installation Menu'
$form.Size = New-Object System.Drawing.Size(660,1040)
$form.StartPosition = 'CenterScreen'
$form.Font = New-Object System.Drawing.Font('Segoe UI',10)

$titulo = New-Object System.Windows.Forms.Label
$titulo.Text = 'Visao PC - give the assistant access'
$titulo.Font = New-Object System.Drawing.Font('Segoe UI',14,[System.Drawing.FontStyle]::Bold)
$titulo.Location = New-Object System.Drawing.Point(20,15)
$titulo.AutoSize = $true
$form.Controls.Add($titulo)

$sub = New-Object System.Windows.Forms.Label
$sub.Text = 'Choose what to install. Everything inside the private Tailscale network.'
$sub.Location = New-Object System.Drawing.Point(20,50)
$sub.AutoSize = $true
$form.Controls.Add($sub)

$lang = New-Object System.Windows.Forms.ComboBox
$lang.Items.AddRange(@('English','Portugues'))
$lang.SelectedIndex = 0
$lang.Location = New-Object System.Drawing.Point(430,10)
$lang.Size = New-Object System.Drawing.Size(100,25)
$form.Controls.Add($lang)
$opcoes = @(
  @('Tailscale (private network)',$true),
  @('OpenSSH Server (remote commands)',$true),
  @('UltraVNC (screen, mouse and keyboard)',$true),
  @('Gemini CLI (local agent, needs Node.js)',$true),
  @('Local Gemini proxy (Unsloth local model)',$true),
  @('Enable/disable scripts on desktop',$true),
  @('UI-TARS Desktop (local graphical agent)',$true),
  @('Unsloth Studio (local models)',$true)
)
$checks = @()
$y = 90
foreach ($o in $opcoes) {
  $c = New-Object System.Windows.Forms.CheckBox
  $c.Text = $o[0]; $c.Checked = $o[1]
  $c.Location = New-Object System.Drawing.Point(30,$y)
  $c.AutoSize = $true
  $form.Controls.Add($c); $checks += $c; $y += 32
}

$log = New-Object System.Windows.Forms.TextBox
$log.Multiline = $true; $log.ReadOnly = $true
$log.ScrollBars = 'Vertical'
$log.Location = New-Object System.Drawing.Point(20,650)
$log.Size = New-Object System.Drawing.Size(500,130)
$form.Controls.Add($log)
function Registar($m){ $log.AppendText($m + "`r`n") }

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

function Instalar {
  Registar 'Installing selected...'
  if ($checks[0].Checked) {
    if (-not (Test-Path 'C:\Program Files\Tailscale\tailscale.exe')) {
      winget install --id Tailscale.Tailscale --exact --silent --accept-package-agreements --accept-source-agreements
    }
    Registar 'Tailscale installed. Opening sign-in in the browser...'
    $log.Refresh()
    Start-Process 'C:\Program Files\Tailscale\tailscale-ipn.exe' -ErrorAction SilentlyContinue
    $job = Start-Job { & 'C:\Program Files\Tailscale\tailscale.exe' up }
    if (Wait-Job $job -Timeout 20) { Receive-Job $job | Out-Null; Registar 'Tailscale connected.' }
    else { Stop-Job $job; Registar 'Tailscale sign-in pending in the browser. Finish sign-in, then press Check everything is OK. Continuing install...' }
    Remove-Job $job -Force -ErrorAction SilentlyContinue
  }
  if ($checks[1].Checked) {
    InstalarOpenSSHOficial | Out-Null
  }
  if ($checks[2].Checked) {
    if (-not (Test-Path 'C:\Program Files\uvnc\UltraVNC\winvnc.exe')) {
      winget install --id uvncbvba.UltraVNC --exact --silent --accept-package-agreements --accept-source-agreements
    }
    & 'C:\Program Files\uvnc\UltraVNC\winvnc.exe' -install
    Start-Sleep -Seconds 3
    $vncLocal = ConfigurarUltraVncLocalhost
    # Defence in depth: loopback + SSH tunnel needs no inbound VNC rule.
    Get-NetFirewallRule -DisplayName 'UltraVNC*' -ErrorAction SilentlyContinue | Disable-NetFirewallRule
    if ($vncLocal) { Registar 'UltraVNC localhost only (127.0.0.1:5900), web viewer 5800 closed. Assistant connects through an SSH tunnel. No VNC password: loopback only, SSH tunnel required.' }
    else { Registar 'WARNING: UltraVNC is running but NOT confirmed localhost-only. Check Loopback Only in UltraVNC Server settings before use.' }
  }
  if ($checks[3].Checked) {
    if (Get-Command node -ErrorAction SilentlyContinue) {
      if (-not (Get-Command gemini -ErrorAction SilentlyContinue)) { npm install -g @google/gemini-cli }
      Registar ('Gemini CLI: ' + (gemini --version))
    } else { Registar 'Node.js not found. Install Node 20+ and run again.' }
  }
  if ($checks[4].Checked) {
    Copy-Item (Join-Path $PSScriptRoot 'proxy-gemini-unsloth.py') $env:USERPROFILE -Force -ErrorAction SilentlyContinue
    Registar 'Local Gemini proxy copied to your folder.'
  }
  if ($checks[5].Checked) {
    $desktop = [Environment]::GetFolderPath('Desktop')
    foreach ($f in 'VISAO-ENABLE-ACCESS-v1.0.0.bat','VISAO-DISABLE-ACCESS-v1.0.0.bat','visao-enable-access-v1.0.0.ps1','visao-disable-access-v1.0.0.ps1') {
      Copy-Item (Join-Path $PSScriptRoot $f) $desktop -Force -ErrorAction SilentlyContinue
    }
    Registar 'Enable/disable scripts on desktop.'
  }
  if ($checks[6].Checked) {
    $uitars = Join-Path $env:LOCALAPPDATA 'UiTars\UI-TARS.exe'
    if (-not (Test-Path $uitars)) {
      Registar 'Installing UI-TARS Desktop...'
      $log.Refresh()
      winget install --id ByteDance.UI-TARS --exact --silent --accept-package-agreements --accept-source-agreements
    }
    if (Test-Path $uitars) { Registar 'UI-TARS installed.'; PresetUiTars } else { Registar 'UI-TARS install did not finish. Check winget and try again.' }
  }
  if ($checks[7].Checked) {
    if (PortaAberta 8888) { Registar 'Unsloth already running on port 8888.' }
    else {
      $unslothLog = Join-Path $PSScriptRoot 'unsloth-install.log'
      Registar 'Installing Unsloth Studio in a separate visible window (official installer, this can take a while)...'
      Registar "Unsloth install log: $unslothLog"
      $log.Refresh()
      $runUnsloth = Join-Path $PSScriptRoot 'unsloth-install-run.ps1'
      @"
Start-Transcript -Path '$unslothLog' -Force
try { irm https://unsloth.ai/install.ps1 | iex } catch { Write-Host ('ERROR: ' + `$_.Exception.Message) }
Write-Host ''
Write-Host 'Unsloth installer finished. You can close this window.'
Stop-Transcript
pause
"@ | Set-Content $runUnsloth -Encoding UTF8
      $procUnsloth = Start-Process powershell.exe -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File',$runUnsloth -PassThru
      while (-not $procUnsloth.HasExited) {
        Start-Sleep -Seconds 5
        [System.Windows.Forms.Application]::DoEvents()
        if (PortaAberta 8888) { break }
      }
      Start-Sleep -Seconds 3
      $unslothExe = Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Programs') -Recurse -Filter '*unsloth*.exe' -ErrorAction SilentlyContinue | Select-Object -First 1
      if (PortaAberta 8888) { Registar 'Unsloth Studio installed and running on port 8888. Open it and load a model.' }
      elseif ($unslothExe) { Registar "Unsloth Studio installed ($($unslothExe.FullName)). Open it and load a model." }
      else { Registar "Unsloth Studio did NOT install. Open the log $unslothLog and send the last lines to the assistant." }
      if (Test-Path $unslothLog) { Get-Content $unslothLog -Tail 5 -ErrorAction SilentlyContinue | ForEach-Object { Registar "  log: $_" } }
    }
  }
  Registar '=== DONE === Now read CONNECT-TO-AI.md.'
}

$btnInstalar = New-Object System.Windows.Forms.Button
$btnInstalar.Text = 'Install selected'
$btnInstalar.Location = New-Object System.Drawing.Point(20,795)
$btnInstalar.Size = New-Object System.Drawing.Size(200,40)
$btnInstalar.Add_Click({ Instalar })
$form.Controls.Add($btnInstalar)

$btnLigar = New-Object System.Windows.Forms.Button
$btnLigar.Text = 'Enable access'
$btnLigar.Location = New-Object System.Drawing.Point(235,795)
$btnLigar.Size = New-Object System.Drawing.Size(130,40)
$btnLigar.Add_Click({ Start-Process (Join-Path $PSScriptRoot 'VISAO-ENABLE-ACCESS-v1.0.0.bat') })
$form.Controls.Add($btnLigar)

$btnDesligar = New-Object System.Windows.Forms.Button
$btnDesligar.Text = 'Disable access'
$btnDesligar.Location = New-Object System.Drawing.Point(380,795)
$btnDesligar.Size = New-Object System.Drawing.Size(140,40)
$btnDesligar.Add_Click({ Start-Process (Join-Path $PSScriptRoot 'VISAO-DISABLE-ACCESS-v1.0.0.bat') })
$form.Controls.Add($btnDesligar)

function IniciarTudo {
  Registar '=== INICIAR TUDO ==='
  $job = Start-Job { & 'C:\Program Files\Tailscale\tailscale.exe' up }; if (-not (Wait-Job $job -Timeout 20)) { Stop-Job $job; Registar 'Tailscale sign-in pending in the browser.' }; Remove-Job $job -Force -ErrorAction SilentlyContinue
  Start-Process 'C:\Program Files\Tailscale\tailscale-ipn.exe' -ErrorAction SilentlyContinue
  Registar 'Tailscale open.'
  foreach ($s in 'sshd','uvnc_service') { try { Start-Service $s -ErrorAction Stop; Registar "$s a correr." } catch { Registar "$s ja estava a correr ou precisa de administrador." } }
  if (-not (Get-Process 'UI-TARS' -ErrorAction SilentlyContinue)) { Start-Process (Join-Path $env:LOCALAPPDATA 'UiTars\UI-TARS.exe') -ErrorAction SilentlyContinue }
  Registar 'UI-TARS open.'
  Start-Process 'powershell.exe' -WindowStyle Hidden -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File',(Join-Path $PSScriptRoot 'VISAO-PC-TRAY-v1.0.0.ps1')
  Registar 'Tray icon started.'
  IniciarServicosIA
  Registar 'Everything enabled.'
}
function PararPorPadrao($nome, $padroes) {
  $achou = $false
  Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
    Where-Object { $proc = $_; $proc.ProcessId -ne $PID -and $proc.CommandLine -notlike '*MENU-VISAO-PC*' -and (@($padroes | Where-Object { $proc.CommandLine -like $_ -or $proc.ExecutablePath -like $_ }).Count -gt 0) } |
    ForEach-Object { $achou = $true; Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue; Registar "$nome stopped (PID $($_.ProcessId))." }
  if (-not $achou) { Registar "$nome was not running." }
}
function PararPorPorta($nome, $porta) {
  $achou = $false
  Get-NetTCPConnection -LocalPort $porta -State Listen -ErrorAction SilentlyContinue |
    Select-Object -ExpandProperty OwningProcess -Unique |
    Where-Object { $_ -ne $PID } |
    ForEach-Object { $achou = $true; Stop-Process -Id $_ -Force -ErrorAction SilentlyContinue; Registar "$nome stopped (port $porta, PID $_)." }
  if (-not $achou) { Registar "$nome was not listening on port $porta." }
}
function PararTudo {
  $pt = ($lang.SelectedIndex -eq 1)
  if ($pt) { $msg = 'Parar tudo descarrega/para o Unsloth, ComfyUI, Ollama/OpenJarvis e OpenCode, fecha o UI-TARS e o icone do relogio e para UltraVNC, SSH e Tailscale. Liberta RAM e VRAM para jogar. O assistente perde o acesso a este PC ate carregares em Iniciar tudo. Continuar?' ; $tit = 'Parar tudo' }
  else { $msg = 'Stop everything unloads/stops Unsloth, ComfyUI, Ollama/OpenJarvis and OpenCode, closes UI-TARS and the tray icon and stops UltraVNC, SSH and Tailscale. It frees RAM and VRAM for gaming. The assistant loses access to this PC until you press Start everything. Continue?' ; $tit = 'Stop everything' }
  $r = [System.Windows.Forms.MessageBox]::Show($msg, $tit, 'YesNo', 'Warning')
  if ($r -ne 'Yes') { Registar 'Stop everything cancelled.'; return }
  Registar '=== STOP EVERYTHING ==='
  # 1. Unsloth (only if selected): try to unload the model via API, then stop the server (frees VRAM)
  if ($checksIA[3].Checked) {
  $unloaded = $false
  foreach ($u in 'http://127.0.0.1:8888/models/unload','http://127.0.0.1:8888/v1/models/unload','http://127.0.0.1:8888/unload') {
    try {
      $h = @{}; if ($env:UNSLOTH_API_KEY) { $h['Authorization'] = 'Bearer ' + $env:UNSLOTH_API_KEY }
      Invoke-WebRequest $u -Method Post -Headers $h -TimeoutSec 5 -UseBasicParsing | Out-Null
      Registar "Unsloth model unloaded via $u"; $unloaded = $true; break
    } catch { }
  }
  if (-not $unloaded) { Registar 'Unsloth unload endpoint not available; stopping the server instead.' }
  PararPorPorta 'Unsloth' 8888
  PararPorPadrao 'Unsloth' @('*unsloth*','*llama-server*')
  } else { Registar 'Unsloth not selected; left running.' }
  # 2. ComfyUI (only if selected, frees VRAM)
  if ($checksIA[1].Checked) {
    PararPorPorta 'ComfyUI' 8188
    PararPorPadrao 'ComfyUI' @('*ComfyUI*main.py*','*ComfyUI_windows_portable*')
  } else { Registar 'ComfyUI not selected; left running.' }
  # 3. Ollama and OpenJarvis (only if selected)
  if ($checksIA[2].Checked) { PararPorPadrao 'OpenJarvis' @('*openjarvis*','*jarvis.cmd*','*jarvis chat*') }
  else { Registar 'OpenJarvis not selected; left running.' }
  if ($checksIA[0].Checked) {
    Stop-Process -Name 'ollama','ollama app' -Force -ErrorAction SilentlyContinue
    PararPorPorta 'Ollama' 11434
    Registar 'Ollama stopped.'
  } else { Registar 'Ollama not selected; left running.' }
  # 4. OpenCode local
  Stop-Process -Name 'opencode' -Force -ErrorAction SilentlyContinue
  PararPorPadrao 'OpenCode' @('*opencode*')
  # 5. UI-TARS and tray icon
  Stop-Process -Name 'UI-TARS' -Force -ErrorAction SilentlyContinue
  Registar 'UI-TARS closed.'
  Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue |
    Where-Object { $_.CommandLine -like '*VISAO-PC-TRAY*' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
  Registar 'Tray icon closed.'
  # 6. Access services last, so the log above completes before access is cut
  foreach ($s in 'uvnc_service','sshd') { try { Stop-Service $s -Force -ErrorAction Stop; Registar "$s stopped." } catch { Registar "$s already stopped or needs administrator." } }
  & 'C:\Program Files\Tailscale\tailscale.exe' down 2>$null
  Registar 'Tailscale disconnected. Everything stopped. RAM and VRAM freed for gaming.'
}
function Verificar {
  Registar '=== VERIFICAR ==='
  foreach ($s in 'Tailscale','sshd','uvnc_service') {
    $svc = Get-Service $s -ErrorAction SilentlyContinue
    if ($svc) { Registar "$s : $($svc.Status)" } else { Registar "$s : NAO INSTALADO" }
  }
  foreach ($proc in 'tailscale-ipn','UI-TARS','winvnc') {
    if (Get-Process $proc -ErrorAction SilentlyContinue) { Registar "$proc : open" } else { Registar "$proc : closed" }
  }
  $portasIA = @(11434,8188,0,8888)
  for ($i = 0; $i -lt 4; $i++) {
    if (-not $checksIA[$i].Checked) { Registar "$($servicosIA[$i]) : not selected"; continue }
    if ($portasIA[$i] -gt 0) {
      if (PortaAberta $portasIA[$i]) { Registar "$($servicosIA[$i]) : running (port $($portasIA[$i]))" }
      else { Registar "$($servicosIA[$i]) : NOT running (port $($portasIA[$i]))" }
    } else {
      $pJarvis = Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like '*openjarvis*' -or $_.CommandLine -like '*jarvis chat*' }
      if ($pJarvis) { Registar 'OpenJarvis : open' } else { Registar 'OpenJarvis : closed' }
    }
  }
  Registar 'Check finished.'
}
$btnIniciar = New-Object System.Windows.Forms.Button
$btnIniciar.Text = 'Start everything'
$btnIniciar.Location = New-Object System.Drawing.Point(20,845)
$btnIniciar.Size = New-Object System.Drawing.Size(150,40)
$btnIniciar.Add_Click({ IniciarTudo })
$form.Controls.Add($btnIniciar)
$btnVerificar = New-Object System.Windows.Forms.Button
$btnVerificar.Text = 'Check everything is OK'
$btnVerificar.Location = New-Object System.Drawing.Point(185,845)
$btnVerificar.Size = New-Object System.Drawing.Size(195,40)
$btnVerificar.Add_Click({ Verificar })
$form.Controls.Add($btnVerificar)
$btnParar = New-Object System.Windows.Forms.Button
$btnParar.Text = 'Stop everything'
$btnParar.Location = New-Object System.Drawing.Point(395,845)
$btnParar.Size = New-Object System.Drawing.Size(125,40)
$btnParar.Add_Click({ PararTudo })
$form.Controls.Add($btnParar)

# Local model settings
$lblDef = New-Object System.Windows.Forms.Label
$lblDef.Text = 'Local model settings'
$lblDef.Font = New-Object System.Drawing.Font('Segoe UI',11,[System.Drawing.FontStyle]::Bold)
$lblDef.Location = New-Object System.Drawing.Point(20,320); $lblDef.AutoSize = $true
$form.Controls.Add($lblDef)
$camposDef = @(
  @('Unsloth URL','http://127.0.0.1:8888/v1'),
  @('Ollama URL','http://127.0.0.1:11434/v1'),
  @('Local model (fast-chat = loaded)','fast-chat'),
  @('Gemini model','gemini-3.5-flash-lite')
)
$txtDef = @(); $yd = 350
foreach ($cd in $camposDef) {
  $l = New-Object System.Windows.Forms.Label
  $l.Text = $cd[0]; $l.Location = New-Object System.Drawing.Point(20,$yd); $l.AutoSize = $true
  $form.Controls.Add($l)
  $t = New-Object System.Windows.Forms.TextBox
  $t.Text = $cd[1]; $t.Location = New-Object System.Drawing.Point(250,$yd); $t.Size = New-Object System.Drawing.Size(270,25)
  $form.Controls.Add($t); $txtDef += $t; $yd += 32
}
# Local AI services: choose which ones Start/Stop/Check include
$lblIA = New-Object System.Windows.Forms.Label
$lblIA.Text = 'Local AI services (Start/Stop/Check)'
$lblIA.Font = New-Object System.Drawing.Font('Segoe UI',11,[System.Drawing.FontStyle]::Bold)
$lblIA.Location = New-Object System.Drawing.Point(20,490); $lblIA.AutoSize = $true
$form.Controls.Add($lblIA)
$servicosIA = @('Ollama','ComfyUI','OpenJarvis','Unsloth')
$checksIA = @(); $xIA = 30
foreach ($sIA in $servicosIA) {
  $cIA = New-Object System.Windows.Forms.CheckBox
  $cIA.Text = $sIA; $cIA.Checked = $true
  $cIA.Location = New-Object System.Drawing.Point($xIA,520); $cIA.AutoSize = $true
  $form.Controls.Add($cIA)
  $checksIA += $cIA; $xIA += 125
}
# Restore saved choices if present
try {
  $cfgPath = Join-Path $PSScriptRoot 'visao-pc-config.json'
  if (Test-Path $cfgPath) {
    $cfgSaved = Get-Content $cfgPath -Raw | ConvertFrom-Json
    if ($null -ne $cfgSaved.ollama) { $checksIA[0].Checked = [bool]$cfgSaved.ollama }
    if ($null -ne $cfgSaved.comfyui) { $checksIA[1].Checked = [bool]$cfgSaved.comfyui }
    if ($null -ne $cfgSaved.openjarvis) { $checksIA[2].Checked = [bool]$cfgSaved.openjarvis }
    if ($null -ne $cfgSaved.unsloth) { $checksIA[3].Checked = [bool]$cfgSaved.unsloth }
  }
} catch { }

function PortaAberta($porta) {
  return [bool](Get-NetTCPConnection -LocalPort $porta -State Listen -ErrorAction SilentlyContinue)
}
function IniciarServicosIA {
  if ($checksIA[0].Checked) {
    if (PortaAberta 11434) { Registar 'Ollama already running.' }
    else {
      $ollamaExe = (Get-Command ollama -ErrorAction SilentlyContinue).Source
      if (-not $ollamaExe) { $ollamaExe = Join-Path $env:LOCALAPPDATA 'Programs\Ollama\ollama.exe' }
      if (Test-Path $ollamaExe) { Start-Process $ollamaExe -ArgumentList 'serve' -WindowStyle Hidden; Registar 'Ollama started.' }
      else { Registar 'Ollama not found.' }
    }
  }
  if ($checksIA[1].Checked) {
    if (PortaAberta 8188) { Registar 'ComfyUI already running.' }
    elseif (Test-Path (Join-Path $env:USERPROFILE 'visao-local\ComfyUI.bat')) { Start-Process (Join-Path $env:USERPROFILE 'visao-local\ComfyUI.bat') -WindowStyle Hidden; Registar 'ComfyUI started.' }
    else { Registar 'ComfyUI.bat not found.' }
  }
  if ($checksIA[2].Checked) {
    CriarLaunchersPadrao; if (Test-Path (Join-Path $env:USERPROFILE 'visao-local\OpenJarvis.bat')) { Start-Process (Join-Path $env:USERPROFILE 'visao-local\OpenJarvis.bat'); Registar 'OpenJarvis started.' }
    else { Registar 'OpenJarvis.bat not found.' }
  }
  if ($checksIA[3].Checked) {
    if (PortaAberta 8888) { Registar 'Unsloth already running.' }
    else {
      $task = Get-ScheduledTask -TaskName 'VisaoUnslothStart' -ErrorAction SilentlyContinue
      if ($task) { Start-ScheduledTask -TaskName 'VisaoUnslothStart'; Registar 'Unsloth started (scheduled task).' }
      else { $checksStartup[3].Checked = $true; AplicarStartup; $task2 = Get-ScheduledTask -TaskName 'VisaoUnslothStart' -ErrorAction SilentlyContinue; if ($task2) { Start-ScheduledTask -TaskName 'VisaoUnslothStart'; Registar 'Unsloth task created and started.' } else { Registar 'Unsloth not found; install it first.' } }
    }
  }
}

# Start with Windows + Start all services with Windows: the two options, side by side.
$chkStartWindows = New-Object System.Windows.Forms.CheckBox
$chkStartWindows.Text = 'Start with Windows'; $chkStartWindows.Checked = $true
$chkStartWindows.Location = New-Object System.Drawing.Point(30,550); $chkStartWindows.AutoSize = $true
$form.Controls.Add($chkStartWindows)
$startupNames = @('Ollama','ComfyUI','OpenJarvis','Unsloth','UI-TARS')
$checksStartup = @(); $xS = 30
foreach ($nS in $startupNames) {
  $cS = New-Object System.Windows.Forms.CheckBox
  $cS.Text = $nS; $cS.Checked = $false
  $cS.Location = New-Object System.Drawing.Point($xS,580); $cS.AutoSize = $true
  $checksStartup += $cS; $xS += 100  # internal only, not shown
}
$chkComfyCpu = New-Object System.Windows.Forms.CheckBox
$chkComfyCpu.Text = 'ComfyUI CPU mode (no GPU)'; $chkComfyCpu.Checked = $false
$chkComfyCpu.Location = New-Object System.Drawing.Point(30,612); $chkComfyCpu.AutoSize = $true
# ComfyUI CPU hidden: not a separate loose option
$chkStartAll = New-Object System.Windows.Forms.CheckBox
$chkStartAll.Text = 'Start all services with Windows'; $chkStartAll.Checked = $false
$chkStartAll.Location = New-Object System.Drawing.Point(240,550); $chkStartAll.AutoSize = $true
$form.Controls.Add($chkStartAll)
$chkStartAll.Add_CheckedChanged({ foreach ($c in $checksStartup) { $c.Checked = $chkStartAll.Checked } })
# Reflect existing tasks; Save must never delete a pre-existing task the user did not uncheck.
$script:startupInicial = @{}
for ($i = 0; $i -lt $startupNames.Count; $i++) {
  $existe = [bool](Get-ScheduledTask -TaskName ('Visao' + $startupNames[$i] + 'Start') -ErrorAction SilentlyContinue)
  if ($existe) { $checksStartup[$i].Checked = $true }
  $script:startupInicial[$startupNames[$i]] = $checksStartup[$i].Checked
}
if (@($checksStartup | Where-Object { -not $_.Checked }).Count -eq 0) { $chkStartAll.Checked = $true }
try { $c3 = Get-Content (Join-Path $PSScriptRoot 'visao-pc-config.json') -Raw | ConvertFrom-Json; if ($c3.startup_all) { $chkStartAll.Checked = $true }; if ($null -ne $c3.startup_windows) { $chkStartWindows.Checked = [bool]$c3.startup_windows } } catch { }
foreach ($c in $checksStartup) { $c.Checked = $chkStartAll.Checked }  # all or nothing
function CriarLaunchersPadrao {
  $pasta = Join-Path $env:USERPROFILE 'visao-local'; New-Item -ItemType Directory -Force $pasta | Out-Null
  $unslothExe = Join-Path $env:USERPROFILE '.unsloth\studio\bin\unsloth.exe'
  if (Test-Path $unslothExe) {
    $launcher = Join-Path $pasta 'start-unsloth.ps1'
    if (-not (Test-Path $launcher)) { "Set-Location `$env:USERPROFILE`r`n& '$unslothExe' studio -p 8888 *>> (Join-Path `$env:USERPROFILE 'visao-local\unsloth-start.log')`r`n" | Set-Content $launcher -Encoding ASCII }
  }
  $jarvis = @((Join-Path $env:LOCALAPPDATA 'OpenJarvis\bin\jarvis.cmd'),(Join-Path $env:LOCALAPPDATA 'OpenJarvis\src\.venv\Scripts\jarvis.exe')) | Where-Object { Test-Path $_ } | Select-Object -First 1
  if ($jarvis -and -not (Test-Path (Join-Path $pasta 'OpenJarvis.bat'))) {
    "@echo off`r`nset JARVIS_SKIP_MODEL_PICK=1`r`n`"$jarvis`" chat --skip-runtime-panel %*`r`n" | Set-Content (Join-Path $pasta 'OpenJarvis.bat') -Encoding ASCII
    Registar 'OpenJarvis.bat launcher created.'
  }
}
function ComandoServico($nome) {
  CriarLaunchersPadrao
  switch ($nome) {
    'Ollama' { $e = Join-Path $env:LOCALAPPDATA 'Programs\Ollama\ollama.exe'; if (Test-Path $e) { return @($e,'serve') } }
    'ComfyUI' { $b = Join-Path $env:USERPROFILE 'visao-local\ComfyUI.bat'; if (Test-Path $b) { return @('cmd.exe',"/c `"$b`"") } }
    'OpenJarvis' { $b = Join-Path $env:USERPROFILE 'visao-local\OpenJarvis.bat'; if (Test-Path $b) { return @('cmd.exe',"/c `"$b`"") } }
    'Unsloth' { $b = Join-Path $env:USERPROFILE 'visao-local\start-unsloth.ps1'; if (Test-Path $b) { return @('powershell.exe',"-NoProfile -ExecutionPolicy Bypass -File `"$b`"") } }
    'UI-TARS' { $e = Join-Path $env:LOCALAPPDATA 'UiTars\UI-TARS.exe'; if (Test-Path $e) { return @($e,'') } }
  }
  return $null
}
function AplicarStartup {
  # Idempotent: Register-ScheduledTask -Force replaces, unchecked removes only our tasks.
  for ($i = 0; $i -lt $startupNames.Count; $i++) {
    $nome = $startupNames[$i]; $taskName = 'Visao' + $nome + 'Start'
    if ($checksStartup[$i].Checked) {
      $cmd = ComandoServico $nome
      if (-not $cmd) { Registar "$nome startup: program not found, task not created."; continue }
      try {
        $action = New-ScheduledTaskAction -Execute $cmd[0] -Argument $cmd[1]
        $trigger = New-ScheduledTaskTrigger -AtLogOn
        Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Force | Out-Null
        Registar "$nome will start with Windows (task $taskName)."
      } catch { Registar "$nome startup task failed: $($_.Exception.Message)" }
    } else {
      if ($script:startupInicial[$nome] -and (Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue)) {
        Unregister-ScheduledTask -TaskName $taskName -Confirm:$false; Registar "$nome startup task removed (explicitly unchecked)."
      } elseif (Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue) {
        Registar "$nome startup task already existed and was kept."
      }
    }
  }
  if ($chkComfyCpu.Checked) { CriarComfyCpuBat }
}
function CriarComfyCpuBat {
  # CPU launcher for PCs without a usable GPU; searches the usual portable locations.
  $pasta = Join-Path $env:USERPROFILE 'visao-local'; New-Item -ItemType Directory -Force $pasta | Out-Null
  $candidatos = @((Join-Path $env:USERPROFILE 'visao-local'), 'F:\ComfyUI\ComfyUI_windows_portable','C:\ComfyUI\ComfyUI_windows_portable',(Join-Path $env:USERPROFILE 'ComfyUI_windows_portable'),(Join-Path $env:USERPROFILE 'ComfyUI'))
  $base = $candidatos | Where-Object { Test-Path (Join-Path $_ 'ComfyUI\main.py') } | Select-Object -First 1
  if (-not $base) { Registar 'ComfyUI CPU: portable install not found, launcher not created.'; return }
  $py = Join-Path $base 'python_embeded\python.exe'; if (-not (Test-Path $py)) { $py = 'python' }
  $bat = Join-Path $pasta 'ComfyUI.bat'
  "@echo off`r`ncd /d `"$base\ComfyUI`"`r`n`"$py`" main.py --cpu --listen 127.0.0.1 --port 8188`r`n" | Set-Content $bat -Encoding ASCII
  Registar "ComfyUI CPU launcher created: $bat (slow, no GPU)."
}
function PresetUiTars {
  # Preset only: local endpoint defaults, no keys, never overwrites user settings.
  $pasta = Join-Path $env:USERPROFILE 'visao-local'; New-Item -ItemType Directory -Force $pasta | Out-Null
  $preset = Join-Path $pasta 'ui-tars-preset.json'
  if (-not (Test-Path $preset)) {
    @{ preset='Hugging Face for UI-TARS-1.5'; base_url='http://127.0.0.1:8888/v1'; model='fast-chat'; recommended_cpu_model='Qwen2.5-VL-3B-Instruct GGUF Q4_K_M + mmproj-F16'; note='Create the API key inside Unsloth Settings > API and paste it in UI-TARS; Check Model Availability must pass. Never share keys.' } |
      ConvertTo-Json | Set-Content $preset -Encoding UTF8
    Registar "UI-TARS local preset created: $preset"
  } else { Registar 'UI-TARS preset already exists, kept.' }
}

function GuardarDefinicoes {
  $cfg = @{ unsloth_url=$txtDef[0].Text; ollama_url=$txtDef[1].Text; modelo_local=$txtDef[2].Text; modelo_gemini=$txtDef[3].Text; ollama=$checksIA[0].Checked; comfyui=$checksIA[1].Checked; openjarvis=$checksIA[2].Checked; unsloth=$checksIA[3].Checked; startup_ollama=$checksStartup[0].Checked; startup_comfyui=$checksStartup[1].Checked; startup_openjarvis=$checksStartup[2].Checked; startup_unsloth=$checksStartup[3].Checked; startup_uitars=$checksStartup[4].Checked; comfyui_cpu=$chkComfyCpu.Checked; startup_all=$chkStartAll.Checked; startup_windows=$chkStartWindows.Checked }
  $cfg | ConvertTo-Json | Set-Content (Join-Path $PSScriptRoot 'visao-pc-config.json') -Encoding UTF8
  Registar 'Definicoes guardadas em visao-pc-config.json'; AplicarStartup
}
function TestarModelos {
  foreach ($u in $txtDef[0].Text,$txtDef[1].Text) {
    try { $r = Invoke-WebRequest ($u.TrimEnd('/') + '/models') -TimeoutSec 5 -UseBasicParsing; Registar "$u : OK ($($r.StatusCode))" }
    catch { Registar "$u : sem resposta" }
  }
}
$btnGuardar = New-Object System.Windows.Forms.Button
$btnGuardar.Text = 'Save settings'; $btnGuardar.Location = New-Object System.Drawing.Point(20,905); $btnGuardar.Size = New-Object System.Drawing.Size(200,40)
$btnGuardar.Add_Click({ GuardarDefinicoes }); $form.Controls.Add($btnGuardar)
$btnTestar = New-Object System.Windows.Forms.Button
$btnTestar.Text = 'Test models'; $btnTestar.Location = New-Object System.Drawing.Point(235,905); $btnTestar.Size = New-Object System.Drawing.Size(180,40)
$btnTestar.Add_Click({ TestarModelos }); $form.Controls.Add($btnTestar)


# Assistant connection module: autonomous check + summary to send the assistant
$script:resumoAssistente = ''
function EhAdmin {
  $id = [Security.Principal.WindowsIdentity]::GetCurrent()
  return (New-Object Security.Principal.WindowsPrincipal($id)).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}
function CaminhoChave {
  if (EhAdmin) { return 'C:\ProgramData\ssh\administrators_authorized_keys' }
  return (Join-Path $env:USERPROFILE '.ssh\authorized_keys')
}
function MostrarLigacaoAssistente {
  $pt = ($lang.SelectedIndex -eq 1)
  $f2 = New-Object System.Windows.Forms.Form
  $f2.Text = if ($pt) { 'Ligacao do assistente' } else { 'Assistant connection' }
  $f2.Size = New-Object System.Drawing.Size(860,720)
  $f2.StartPosition = 'CenterScreen'
  $f2.Font = New-Object System.Drawing.Font('Segoe UI',10)
  $info = New-Object System.Windows.Forms.TextBox
  $info.Multiline = $true; $info.ReadOnly = $true; $info.ScrollBars = 'Vertical'
  $info.Location = New-Object System.Drawing.Point(20,20); $info.Size = New-Object System.Drawing.Size(520,300)
  $f2.Controls.Add($info)
  function Dizer($m){ $info.AppendText($m + "`r`n"); $info.Refresh() }
  $lblChave = New-Object System.Windows.Forms.Label
  $lblChave.Text = if ($pt) { 'Chave publica do assistente (cola aqui):' } else { 'Assistant public key (paste here):' }
  $lblChave.Location = New-Object System.Drawing.Point(20,335); $lblChave.AutoSize = $true
  $f2.Controls.Add($lblChave)
  $txtChave = New-Object System.Windows.Forms.TextBox
  $txtChave.Multiline = $true; $txtChave.ScrollBars = 'Vertical'
  $txtChave.Location = New-Object System.Drawing.Point(20,360); $txtChave.Size = New-Object System.Drawing.Size(520,70)
  $f2.Controls.Add($txtChave)
  $resumo = New-Object System.Windows.Forms.TextBox
  $resumo.Multiline = $true; $resumo.ReadOnly = $true; $resumo.ScrollBars = 'Vertical'
  $resumo.Location = New-Object System.Drawing.Point(20,510); $resumo.Size = New-Object System.Drawing.Size(520,110)
  $f2.Controls.Add($resumo)
  $lblQr = New-Object System.Windows.Forms.Label
  $lblQr.Text = if ($pt) { 'QR para o assistente (sem palavras-passe):' } else { 'QR for the assistant (no passwords):' }
  $lblQr.Location = New-Object System.Drawing.Point(560,20); $lblQr.AutoSize = $true
  $f2.Controls.Add($lblQr)
  $picQr = New-Object System.Windows.Forms.PictureBox
  $picQr.Location = New-Object System.Drawing.Point(560,45); $picQr.Size = New-Object System.Drawing.Size(260,260)
  $picQr.SizeMode = 'Zoom'; $picQr.BorderStyle = 'FixedSingle'; $picQr.BackColor = [System.Drawing.Color]::White
  $f2.Controls.Add($picQr)
  $btnQr = New-Object System.Windows.Forms.Button
  $btnQr.Text = if ($pt) { 'Atualizar QR' } else { 'Refresh QR' }
  $btnQr.Location = New-Object System.Drawing.Point(560,315); $btnQr.Size = New-Object System.Drawing.Size(170,40)
  $f2.Controls.Add($btnQr)
  $btnTailscale = New-Object System.Windows.Forms.Button
  $btnTailscale.Text = if ($pt) { 'Aprovar no Tailscale' } else { 'Approve in Tailscale' }
  $btnTailscale.Location = New-Object System.Drawing.Point(560,365); $btnTailscale.Size = New-Object System.Drawing.Size(260,40)
  $btnTailscale.Add_Click({ Start-Process 'https://login.tailscale.com/admin/machines' })
  $f2.Controls.Add($btnTailscale)
  $script:qrBusy = $false
  function TestarPythonReal($exe, $argsExtra) {
    # The Microsoft Store alias (WindowsApps\python.exe) is only a stub: running it
    # prints "Python was not found" and opens the Store. Never run it.
    if (-not $exe) { return $null }
    if ($exe -like '*\Microsoft\WindowsApps\*') { return $null }
    if (-not (Test-Path $exe)) { return $null }
    try {
      $v = & $exe @argsExtra --version 2>$null
      if ($LASTEXITCODE -eq 0 -and "$v" -match 'Python 3') {
        return @{ Exe = $exe; Args = @($argsExtra); Versao = "$v".Trim() }
      }
    } catch { }
    return $null
  }
  function ObterPythonReal {
    $candidatos = @()
    # Registry (official python.org installs, user and machine)
    foreach ($raiz in 'HKCU:\Software\Python\PythonCore','HKLM:\Software\Python\PythonCore','HKLM:\Software\WOW6432Node\Python\PythonCore') {
      try {
        foreach ($k in (Get-ChildItem $raiz -ErrorAction SilentlyContinue)) {
          $ip = (Get-ItemProperty (Join-Path $k.PSPath 'InstallPath') -ErrorAction SilentlyContinue).'(default)'
          if ($ip) { $candidatos += @{ Exe = (Join-Path $ip 'python.exe'); Args = @() } }
        }
      } catch { }
    }
    # Known install folders
    foreach ($v in '313','312','311','310','39') {
      $candidatos += @{ Exe = "$env:LOCALAPPDATA\Programs\Python\Python$v\python.exe"; Args = @() }
      $candidatos += @{ Exe = "C:\Program Files\Python$v\python.exe"; Args = @() }
    }
    # PATH (Store stubs are filtered out in TestarPythonReal)
    foreach ($nome in 'python','python3') {
      foreach ($c in @(Get-Command $nome -All -ErrorAction SilentlyContinue)) {
        $candidatos += @{ Exe = $c.Source; Args = @() }
      }
    }
    # py launcher
    foreach ($c in @(Get-Command py -All -ErrorAction SilentlyContinue)) {
      $candidatos += @{ Exe = $c.Source; Args = @('-3') }
    }
    $vistos = @{}
    foreach ($cand in $candidatos) {
      $chave = "$($cand.Exe)|$($cand.Args -join ' ')"
      if ($vistos.ContainsKey($chave)) { continue }
      $vistos[$chave] = $true
      $ok = TestarPythonReal $cand.Exe $cand.Args
      if ($ok) { return $ok }
    }
    return $null
  }
  function InstalarPythonQr($dirQr) {
    $winget = Get-Command winget -ErrorAction SilentlyContinue
    if (-not $winget) {
      Dizer $(if ($pt) { 'QR: este PC nao tem Python real nem winget para o instalar sozinho. Usa Copiar resumo e envia ao assistente.' } else { 'QR: this PC has no real Python and no winget to install it automatically. Use Copy summary and send it to the assistant.' })
      return $null
    }
    Dizer $(if ($pt) { 'QR: Python real nao encontrado neste PC (so o atalho da Microsoft Store). A instalar o Python 3.12 oficial pelo winget, numa janela visivel. Pode demorar alguns minutos, nao feches essa janela.' } else { 'QR: no real Python found on this PC (only the Microsoft Store shortcut). Installing official Python 3.12 with winget, in a visible window. It can take a few minutes, do not close that window.' })
    $info.Refresh(); [System.Windows.Forms.Application]::DoEvents()
    $logPy = Join-Path $dirQr 'python-install.log'
    $scriptPy = Join-Path $dirQr 'install-python.ps1'
    $msgPy = if ($pt) { 'A instalar Python 3.12 oficial (winget). Nao feches esta janela.' } else { 'Installing official Python 3.12 (winget). Do not close this window.' }
    $conteudoPy = @"
`$Host.UI.RawUI.WindowTitle = 'Visao PC - Python'
Start-Transcript -Path '$logPy' -Force | Out-Null
Write-Host '$msgPy'
winget install --id Python.Python.3.12 --exact --silent --scope user --accept-package-agreements --accept-source-agreements
Write-Host "winget exit code: `$LASTEXITCODE"
Stop-Transcript | Out-Null
"@
    Set-Content -Path $scriptPy -Value $conteudoPy -Encoding ASCII
    try {
      Start-Process powershell.exe -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File',"`"$scriptPy`"" -Wait
    } catch {
      Dizer $(if ($pt) { 'QR: nao consegui abrir a janela de instalacao do Python. Usa Copiar resumo e envia ao assistente.' } else { 'QR: could not open the Python install window. Use Copy summary and send it to the assistant.' })
      return $null
    }
    # Refresh PATH from the registry so the new install is visible
    try { $env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User') } catch { }
    $py = ObterPythonReal
    if ($py) {
      Dizer "$(if ($pt) { 'Python instalado e verificado' } else { 'Python installed and verified' }): $($py.Versao)"
      return $py
    }
    Dizer "$(if ($pt) { 'QR: a instalacao do Python nao terminou bem. Usa Copiar resumo e envia ao assistente. Detalhe guardado em' } else { 'QR: Python installation did not finish well. Use Copy summary and send it to the assistant. Details saved in' }) $logPy"
    return $null
  }
  function AtualizarQr {
    if (-not $script:resumoAssistente) { return }
    if ($script:qrBusy) { return }
    $script:qrBusy = $true
    $btnQr.Enabled = $false
    try {
      $instrucoes = if ($pt) { 'Assistente: liga por SSH via Tailscale ao utilizador e endereco acima. VNC so por tunel SSH para 127.0.0.1:5900 (5800 fechada); VNC sem palavra-passe e so em localhost; chave SSH e tunel sao obrigatorios. Envia a tua chave publica ao dono para colar em Guardar chave. Nunca pecas chaves privadas.' } else { 'Assistant: connect by SSH over Tailscale to the user and address above. VNC only through an SSH tunnel to 127.0.0.1:5900 (5800 closed); VNC has an empty password and listens on loopback only; SSH key authentication and the tunnel are mandatory. Send your public key to the owner to paste in Save key. Never ask for private keys.' }
      $conteudo = $script:resumoAssistente + "`n" + $instrucoes
      $dirQr = Join-Path $env:TEMP 'visao-qr'
      if (-not (Test-Path $dirQr)) { New-Item -ItemType Directory -Path $dirQr -Force | Out-Null }
      $txtQr = Join-Path $dirQr 'qr.txt'; $pngQr = Join-Path $dirQr 'qr.png'; $pyQr = Join-Path $dirQr 'qr_gen.py'; $logQr = Join-Path $dirQr 'qr.log'
      Set-Content -Path $txtQr -Value $conteudo -Encoding UTF8
      $codigo = @'
import sys, subprocess
try:
    import segno
except ImportError:
    subprocess.check_call([sys.executable, "-m", "pip", "install", "--quiet", "segno"])
    import segno
texto = open(sys.argv[1], encoding="utf-8-sig").read()
segno.make(texto, error="m").save(sys.argv[2], scale=8, border=2)
'@
      Set-Content -Path $pyQr -Value $codigo -Encoding ASCII
      if (Test-Path $pngQr) { Remove-Item $pngQr -Force -ErrorAction SilentlyContinue }
      $python = ObterPythonReal
      if (-not $python) { $python = InstalarPythonQr $dirQr }
      if (-not $python) { return }
      Dizer $(if ($pt) { 'A gerar QR localmente...' } else { 'Generating QR locally...' })
      $info.Refresh(); [System.Windows.Forms.Application]::DoEvents()
      $saida = & $python.Exe @($python.Args) $pyQr $txtQr $pngQr 2>&1
      $codigoSaida = $LASTEXITCODE
      Set-Content -Path $logQr -Value ($saida | Out-String) -Encoding UTF8
      if ($codigoSaida -eq 0 -and (Test-Path $pngQr) -and ((Get-Item $pngQr).Length -gt 0)) {
        $bytes = [System.IO.File]::ReadAllBytes($pngQr)
        $ms = New-Object System.IO.MemoryStream(,$bytes)
        $picQr.Image = [System.Drawing.Image]::FromStream($ms)
        Dizer $(if ($pt) { 'QR pronto. Mostra ao assistente ou fotografa com o telemovel.' } else { 'QR ready. Show it to the assistant or photograph it with the phone.' })
      } else {
        Dizer "$(if ($pt) { 'QR nao foi gerado desta vez. Carrega Atualizar QR outra vez, ou usa Copiar resumo. Detalhe guardado em' } else { 'QR was not generated this time. Press Refresh QR again, or use Copy summary. Details saved in' }) $logQr"
      }
    } catch {
      Dizer $(if ($pt) { 'QR nao foi gerado desta vez. Carrega Atualizar QR outra vez, ou usa Copiar resumo e envia ao assistente.' } else { 'QR was not generated this time. Press Refresh QR again, or use Copy summary and send it to the assistant.' })
    } finally {
      $script:qrBusy = $false
      $btnQr.Enabled = $true
    }
  }
  $btnQr.Add_Click({ AtualizarQr })
  function VerificarLigacao {
    $info.Clear(); $resumo.Clear()
    $admin = EhAdmin
    $tipoUser = if ($admin) { if ($pt) {'administrador'} else {'administrator'} } else { if ($pt) {'normal'} else {'standard'} }
    Dizer "$(if ($pt) {'PC'} else {'PC name'}): $env:COMPUTERNAME"
    Dizer "$(if ($pt) {'Utilizador Windows'} else {'Windows user'}): $env:USERNAME ($tipoUser)"
    $tsExe = 'C:\Program Files\Tailscale\tailscale.exe'
    $tsIp = ''; $tsEstado = ''
    if (-not (Test-Path $tsExe)) {
      Dizer $(if ($pt) { 'Tailscale: NAO INSTALADO. Marca a caixa Tailscale e carrega Instalar o escolhido.' } else { 'Tailscale: NOT INSTALLED. Tick the Tailscale box and press Install selected.' })
      $tsEstado = 'not installed'
    } else {
      try {
        $st = (& $tsExe status --json 2>$null | ConvertFrom-Json)
        $tsEstado = $st.BackendState
        if ($st.Self.TailscaleIPs) { $tsIp = $st.Self.TailscaleIPs[0] }
      } catch { $tsEstado = 'unknown' }
      Dizer "Tailscale: $tsEstado"
      if ($tsIp) { Dizer "$(if ($pt) {'Endereco Tailscale'} else {'Tailscale address'}): $tsIp" }
      if ($tsEstado -ne 'Running' -or -not $tsIp) {
        Dizer $(if ($pt) { 'A abrir o login/aprovacao do Tailscale no navegador. Termina o login e aprova este aparelho, depois carrega Verificar outra vez.' } else { 'Opening Tailscale sign-in/approval in the browser. Finish sign-in and approve this device, then press Check again.' })
        Start-Process 'https://login.tailscale.com/admin/machines'
        $job = Start-Job { & 'C:\Program Files\Tailscale\tailscale.exe' up }
        if (-not (Wait-Job $job -Timeout 20)) { Stop-Job $job }
        Remove-Job $job -Force -ErrorAction SilentlyContinue
      }
    }
    $sshd = Get-Service sshd -ErrorAction SilentlyContinue
    if ($sshd) { Dizer "SSH (sshd): $($sshd.Status)" } else { Dizer $(if ($pt) { 'SSH: NAO INSTALADO. Marca OpenSSH Server e carrega Instalar o escolhido.' } else { 'SSH: NOT INSTALLED. Tick OpenSSH Server and press Install selected.' }) }
    $vncSvc = Get-Service uvnc_service -ErrorAction SilentlyContinue
    $vncEstado = 'not installed'
    if (-not $vncSvc) {
      Dizer $(if ($pt) { 'VNC: NAO INSTALADO. Marca UltraVNC e carrega Instalar o escolhido.' } else { 'VNC: NOT INSTALLED. Tick UltraVNC and press Install selected.' })
    } else {
      Dizer "VNC (uvnc_service): $($vncSvc.Status)"
      $ouvintes = @(Get-NetTCPConnection -LocalPort 5900,5800 -State Listen -ErrorAction SilentlyContinue)
      $l5900 = @($ouvintes | Where-Object { $_.LocalPort -eq 5900 })
      $l5800 = @($ouvintes | Where-Object { $_.LocalPort -eq 5800 })
      $externo = @($l5900 | Where-Object { $_.LocalAddress -notin '127.0.0.1','::1' })
      if ($vncSvc.Status -ne 'Running') { $vncEstado = "$($vncSvc.Status)" }
      elseif ($externo.Count -gt 0) {
        $vncEstado = 'Running, NOT restricted to localhost (warning)'
        Dizer $(if ($pt) { 'AVISO VNC: a escutar fora de localhost. Nao esta restrito; ativa Loopback Only nas definicoes do UltraVNC Server e reinicia o servico.' } else { 'VNC WARNING: listening beyond localhost. It is NOT restricted; enable Loopback Only in UltraVNC Server settings and restart the service.' })
      } elseif ($l5900.Count -gt 0) {
        $vncEstado = 'Running, localhost only (SSH tunnel to 127.0.0.1:5900)'
        Dizer $(if ($pt) { 'VNC restrito a localhost (127.0.0.1:5900). O assistente entra por tunel SSH.' } else { 'VNC restricted to localhost (127.0.0.1:5900). The assistant connects through an SSH tunnel.' })
      } else {
        $vncEstado = 'Running, port 5900 not listening (check settings)'
        Dizer $(if ($pt) { 'AVISO VNC: servico a correr mas a porta 5900 nao esta a escutar. Verifica as definicoes do UltraVNC Server.' } else { 'VNC WARNING: service running but port 5900 is not listening. Check UltraVNC Server settings.' })
      }
      if ($l5800.Count -gt 0) {
        Dizer $(if ($pt) { 'AVISO VNC: porta 5800 (viewer web) aberta. Deve estar fechada: desativa HTTPConnect / Enable JavaViewer nas definicoes.' } else { 'VNC WARNING: port 5800 (web viewer) is open. It should be closed: disable HTTPConnect / Enable JavaViewer in settings.' })
        if ($vncEstado -notlike '*warning*') { $vncEstado = "$vncEstado, 5800 open (warning)" }
      } else {
        Dizer $(if ($pt) { 'VNC: porta 5800 fechada, como deve ser.' } else { 'VNC: port 5800 closed, as it should be.' })
      }
    }
    $kp = CaminhoChave
    Dizer "$(if ($pt) {'Ficheiro da chave'} else {'Key file'}): $kp"
    $temChave = $false
    if (Test-Path $kp) {
      $linhas = @(Get-Content $kp -ErrorAction SilentlyContinue | Where-Object { $_ -match '^(ssh-|ecdsa-)' })
      $temChave = ($linhas.Count -gt 0)
      Dizer "$(if ($pt) {'Chaves publicas guardadas'} else {'Public keys saved'}): $($linhas.Count)"
    } else { Dizer $(if ($pt) { 'Chaves publicas guardadas: 0 (ficheiro ainda nao existe)' } else { 'Public keys saved: 0 (file does not exist yet)' }) }
    $script:resumoAssistente = @"
$(if ($pt) {'Ligacao do assistente'} else {'Assistant connection'})
PC: $env:COMPUTERNAME
$(if ($pt) {'Utilizador Windows'} else {'Windows user'}): $env:USERNAME ($tipoUser)
Tailscale: $tsEstado
$(if ($pt) {'Endereco Tailscale'} else {'Tailscale address'}): $(if ($tsIp) {$tsIp} else {'?'})
SSH: $(if ($sshd) {$sshd.Status} else {'not installed'})
VNC: $vncEstado
$(if ($pt) {'Chave do assistente guardada'} else {'Assistant key saved'}): $(if ($temChave) {'yes'} else {'no'})
"@
    $resumo.Text = ($script:resumoAssistente -replace "`n","`r`n")
    Dizer $(if ($pt) { 'Resumo pronto abaixo. Carrega Copiar resumo e envia ao assistente. Nunca envies palavras-passe nem chaves privadas.' } else { 'Summary ready below. Press Copy summary and send it to the assistant. Never send passwords or private keys.' })
    AtualizarQr
  }
  function AdicionarChave {
    $chave = $txtChave.Text.Trim()
    if ($chave -notmatch '^(ssh-ed25519|ssh-rsa|ecdsa-sha2-\S+)\s+\S+') {
      Dizer $(if ($pt) { 'Isso nao parece uma chave publica. Cola a linha completa que comeca por ssh-ed25519.' } else { 'That does not look like a public key. Paste the full line starting with ssh-ed25519.' })
      return
    }
    $kp = CaminhoChave
    $dir = Split-Path $kp
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $existentes = @()
    if (Test-Path $kp) { $existentes = @(Get-Content $kp -ErrorAction SilentlyContinue) }
    $material = ($chave -split '\s+')[1]
    if ($existentes | Where-Object { $_ -like "*$material*" }) {
      Dizer $(if ($pt) { 'Essa chave ja estava guardada, nao dupliquei.' } else { 'That key was already saved, not duplicated.' })
    } else {
      Add-Content -Path $kp -Value $chave -Encoding ASCII
      Dizer $(if ($pt) { 'Chave guardada.' } else { 'Key saved.' })
    }
    if (EhAdmin) { icacls $kp /inheritance:r /grant 'Administrators:F' /grant 'SYSTEM:F' | Out-Null }
    else { icacls $kp /inheritance:r /grant "${env:USERNAME}:F" | Out-Null }
    Dizer $(if ($pt) { 'Permissoes do ficheiro corrigidas. A verificar outra vez...' } else { 'File permissions fixed. Checking again...' })
    VerificarLigacao
  }
  $btnVer = New-Object System.Windows.Forms.Button
  $btnVer.Text = if ($pt) { 'Verificar' } else { 'Check' }
  $btnVer.Location = New-Object System.Drawing.Point(20,445); $btnVer.Size = New-Object System.Drawing.Size(150,40)
  $btnVer.Add_Click({ VerificarLigacao }); $f2.Controls.Add($btnVer)
  $btnChave = New-Object System.Windows.Forms.Button
  $btnChave.Text = if ($pt) { 'Guardar chave' } else { 'Save key' }
  $btnChave.Location = New-Object System.Drawing.Point(185,445); $btnChave.Size = New-Object System.Drawing.Size(170,40)
  $btnChave.Add_Click({ AdicionarChave }); $f2.Controls.Add($btnChave)
  $btnCopiar = New-Object System.Windows.Forms.Button
  $btnCopiar.Text = if ($pt) { 'Copiar resumo' } else { 'Copy summary' }
  $btnCopiar.Location = New-Object System.Drawing.Point(370,445); $btnCopiar.Size = New-Object System.Drawing.Size(170,40)
  $btnCopiar.Add_Click({ if ($script:resumoAssistente) { [System.Windows.Forms.Clipboard]::SetText($script:resumoAssistente); Dizer $(if ($pt) { 'Resumo copiado.' } else { 'Summary copied.' }) } })
  $f2.Controls.Add($btnCopiar)
  $f2.Add_Shown({ VerificarLigacao })
  [void]$f2.ShowDialog()
}
$btnLigacao = New-Object System.Windows.Forms.Button
$btnLigacao.Text = 'Assistant connection'
$btnLigacao.Location = New-Object System.Drawing.Point(430,905)
$btnLigacao.Size = New-Object System.Drawing.Size(170,40)
$btnLigacao.Add_Click({ MostrarLigacaoAssistente })
$form.Controls.Add($btnLigacao)


$lang.Add_SelectedIndexChanged({
  if ($lang.SelectedIndex -eq 1) {
    $form.Text='Visao PC v1.1.0 - Menu de Instalacao'; $titulo.Text='Visao PC - dar acesso ao assistente'; $sub.Text='Escolhe o que queres instalar.'
    $checks[0].Text='Tailscale (rede privada)'; $checks[1].Text='OpenSSH Server (comandos remotos)'; $checks[2].Text='UltraVNC (ecra, rato e teclado)'; $checks[3].Text='Gemini CLI (agente local, precisa Node.js)'; $checks[4].Text='Proxy Gemini local (modelo local Unsloth)'; $checks[5].Text='Scripts ligar/desligar no ambiente de trabalho'; $checks[6].Text='UI-TARS Desktop (agente grafico local)'; $checks[7].Text='Unsloth Studio (modelos locais)'
    $btnInstalar.Text='Instalar o escolhido'; $btnLigar.Text='Ligar acesso'; $btnDesligar.Text='Desligar acesso'; $btnIniciar.Text='Iniciar tudo'; $btnParar.Text='Parar tudo'; $btnVerificar.Text='Verificar se esta tudo OK'; $btnGuardar.Text='Guardar definicoes'; $btnTestar.Text='Testar modelos'; $btnLigacao.Text='Ligacao do assistente'; $lblDef.Text='Definicoes de modelos locais'; $lblIA.Text='Servicos de IA local (Iniciar/Parar/Verificar)'; $chkStartWindows.Text='Iniciar com o Windows'; $chkStartAll.Text='Iniciar todos os servicos com o Windows'
  } else {
    $form.Text='Visao PC v1.1.0 - Installation Menu'; $titulo.Text='Visao PC - give the assistant access'; $sub.Text='Choose what to install.'
    $checks[0].Text='Tailscale (private network)'; $checks[1].Text='OpenSSH Server (remote commands)'; $checks[2].Text='UltraVNC (screen, mouse and keyboard)'; $checks[3].Text='Gemini CLI (local agent, needs Node.js)'; $checks[4].Text='Local Gemini proxy (Unsloth local model)'; $checks[5].Text='Enable/disable scripts on desktop'; $checks[6].Text='UI-TARS Desktop (local graphical agent)'; $checks[7].Text='Unsloth Studio (local models)'
    $btnInstalar.Text='Install selected'; $btnLigar.Text='Enable access'; $btnDesligar.Text='Disable access'; $btnIniciar.Text='Start everything'; $btnParar.Text='Stop everything'; $btnVerificar.Text='Check everything is OK'; $btnGuardar.Text='Save settings'; $btnTestar.Text='Test models'; $btnLigacao.Text='Assistant connection'; $lblDef.Text='Local model settings'; $lblIA.Text='Local AI services (Start/Stop/Check)'; $chkStartWindows.Text='Start with Windows'; $chkStartAll.Text='Start all services with Windows'
  }
})
[void]$form.ShowDialog()
