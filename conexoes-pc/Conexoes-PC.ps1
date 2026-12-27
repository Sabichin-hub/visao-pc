param(
    [switch]$Once,
    [switch]$InstallStartup
)

# Conexões-PC - monitor read-only de ligações de entrada ao PC.
# Mostra quem esta ligado (SSH, VNC, RDP e serviços locais de IA).
# Alerta (balão + som) SO para um aparelho/serviço realmente novo:
# - ligações ja existentes no arranque nunca alertam;
# - varias sessoes TCP do mesmo aparelho (ex.: comandos SSH seguidos,
#   cada um com porta remota diferente) contam como a mesma ligação;
# - se o mesmo aparelho sair e voltar dentro da janela de silêncio,
#   nao volta a alertar. Um alerta por verificacao, no maximo.
# Nao bloqueia nem corta nada.

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
# Esconder SO a propria consola (26 dez 2026, Wagner): a ferramenta de tray
# nunca deixa prompt visivel aberto, e nunca esconde nem fecha prompts ou
# aplicacoes do utilizador. So esta janela, a deste processo.
try {
  Add-Type @"
using System; using System.Runtime.InteropServices;
public class ConsolaPropria { [DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow(); [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h,int c); }
"@
  $hConsola = [ConsolaPropria]::GetConsoleWindow()
  if ($hConsola -ne [IntPtr]::Zero) { [void][ConsolaPropria]::ShowWindow($hConsola,0) }
} catch {}


$script:AlertPorts = @(22, 5900, 5800, 3389)
$script:Watched = @{
    22    = 'SSH'
    5900  = 'VNC'
    5800  = 'VNC Web'
    3389  = 'RDP'
    11434 = 'Ollama'
    8188  = 'ComfyUI'
    8888  = 'Unsloth'
    8501  = 'MoneyPrinter'
    8880  = 'Kokoro'
}
$script:LogDir = Join-Path $env:USERPROFILE 'visao-local'
$script:LogFile = Join-Path $script:LogDir 'conexões-pc.log'
# Janela de silêncio: o mesmo aparelho a sair e voltar dentro deste
# tempo nao gera novo alerta. So depois disto ausente e que uma volta
# conta como ligação nova.
$script:AlertCooldownMinutes = 10
$script:KnownPeers = @{}
$script:FirstScan = $true
$script:Exiting = $false

function Write-Log {
    param([string]$Message)
    try {
        if (-not (Test-Path $script:LogDir)) {
            New-Item -ItemType Directory -Path $script:LogDir -Force | Out-Null
        }
        $line = '{0}  {1}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Message
        Add-Content -Path $script:LogFile -Value $line -Encoding UTF8
    } catch { }
}

function Get-TailscalePeers {
    $map = @{}
    $exe = $null
    foreach ($candidate in @(
        (Join-Path $env:ProgramFiles 'Tailscale\tailscale.exe'),
        (Join-Path ${env:ProgramFiles(x86)} 'Tailscale\tailscale.exe')
    )) {
        if ($candidate -and (Test-Path $candidate)) { $exe = $candidate; break }
    }
    if (-not $exe) {
        $cmd = Get-Command tailscale.exe -ErrorAction SilentlyContinue
        if ($cmd) { $exe = $cmd.Source }
    }
    if (-not $exe) { return $map }
    try {
        $json = & $exe status --json 2>$null | Out-String
        if (-not $json) { return $map }
        $status = $json | ConvertFrom-Json
        if ($status.Peer) {
            foreach ($peer in $status.Peer.PSObject.Properties.Value) {
                foreach ($ip in @($peer.TailscaleIPs)) {
                    if ($ip) { $map[[string]$ip] = [string]$peer.HostName }
                }
            }
        }
    } catch { }
    return $map
}

function Get-CurrentConnections {
    $peers = Get-TailscalePeers
    $rows = @()
    $conns = Get-NetTCPConnection -State Established -ErrorAction SilentlyContinue |
        Where-Object { $script:Watched.ContainsKey([int]$_.LocalPort) }
    foreach ($c in $conns) {
        $remote = [string]$c.RemoteAddress
        $name = ''
        if ($peers.ContainsKey($remote)) { $name = $peers[$remote] }
        elseif ($remote -eq '127.0.0.1' -or $remote -eq '::1') { $name = 'este PC (túnel local)' }
        $rows += [pscustomobject]@{
            Service     = $script:Watched[[int]$c.LocalPort]
            LocalPort   = [int]$c.LocalPort
            Remote      = $remote
            RemotePort  = [int]$c.RemotePort
            Name        = $name
            # Identidade da ligação = serviço + aparelho. A porta remota
            # fica de fora de proposito: cada sessao SSH nova usa uma
            # porta remota diferente e isso nao e uma ligação nova.
            Key         = '{0}|{1}' -f $c.LocalPort, $remote
        }
    }
    return $rows
}

function Get-StatusLine {
    $parts = @()
    foreach ($svc in @('Tailscale', 'sshd', 'uvnc_service')) {
        $s = Get-Service -Name $svc -ErrorAction SilentlyContinue
        if ($s) { $parts += ('{0}: {1}' -f $svc, $s.Status) }
        else { $parts += ('{0}: não instalado' -f $svc) }
    }
    $uitars = @(Get-Process -Name 'UI-TARS' -ErrorAction SilentlyContinue).Count
    $parts += ('UI-TARS: {0} processo(s)' -f $uitars)
    return ($parts -join '   |   ')
}

if ($InstallStartup) {
    $shell = New-Object -ComObject WScript.Shell
    $startup = [Environment]::GetFolderPath('Startup')
    $link = $shell.CreateShortcut((Join-Path $startup 'Conexões-PC.lnk'))
    $link.TargetPath = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $link.Arguments = '-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + $PSCommandPath + '"'
    $link.WorkingDirectory = Split-Path $PSCommandPath
    $link.Description = 'Monitor de conexões do PC (Visão PC)'
    $link.Save()
    $desktop = [Environment]::GetFolderPath('Desktop')
    $link2 = $shell.CreateShortcut((Join-Path $desktop 'Conexões do PC.lnk'))
    $link2.TargetPath = $link.TargetPath
    $link2.Arguments = $link.Arguments
    $link2.WorkingDirectory = $link.WorkingDirectory
    $link2.Description = $link.Description
    $link2.Save()
    Write-Log 'Atalhos criados: arranque com Windows + ambiente de trabalho.'
    Write-Host 'Atalhos criados: arranque com Windows e ambiente de trabalho.'
    return
}

if ($Once) {
    Write-Host (Get-StatusLine)
    $rows = Get-CurrentConnections
    if ($rows.Count -eq 0) {
        Write-Host 'Sem ligações estabelecidas nas portas vigiadas.'
    } else {
        $rows | Format-Table Service, LocalPort, Remote, RemotePort, Name -AutoSize
    }
    return
}

# Uma so instancia junto ao relógio.
$mutex = New-Object System.Threading.Mutex($false, 'VisaoPC_Conexões_PC')
if (-not $mutex.WaitOne(0)) { return }

$form = New-Object System.Windows.Forms.Form
$form.Text = 'Conexões do PC - Visão PC'
$form.Size = New-Object System.Drawing.Size(760, 480)
$form.StartPosition = 'CenterScreen'
$form.MinimumSize = New-Object System.Drawing.Size(560, 360)

$statusLabel = New-Object System.Windows.Forms.Label
$statusLabel.Dock = 'Top'
$statusLabel.Height = 28
$statusLabel.Padding = New-Object System.Windows.Forms.Padding(10, 7, 10, 0)
$statusLabel.Font = New-Object System.Drawing.Font('Segoe UI', 9)
$form.Controls.Add($statusLabel)

$list = New-Object System.Windows.Forms.ListView
$list.Dock = 'Fill'
$list.View = 'Details'
$list.FullRowSelect = $true
$list.GridLines = $true
$list.Font = New-Object System.Drawing.Font('Segoe UI', 10)
[void]$list.Columns.Add('Serviço', 130)
[void]$list.Columns.Add('Quem ligou (IP)', 190)
[void]$list.Columns.Add('Nome', 220)
[void]$list.Columns.Add('Porta', 80)
$form.Controls.Add($list)

$buttons = New-Object System.Windows.Forms.FlowLayoutPanel
$buttons.Dock = 'Bottom'
$buttons.Height = 44
$buttons.Padding = New-Object System.Windows.Forms.Padding(8, 6, 8, 6)

$btnRefresh = New-Object System.Windows.Forms.Button
$btnRefresh.Text = 'Atualizar agora'
$btnRefresh.Width = 140
$btnRefresh.Height = 30

$btnLog = New-Object System.Windows.Forms.Button
$btnLog.Text = 'Abrir registo'
$btnLog.Width = 120
$btnLog.Height = 30

$btnHide = New-Object System.Windows.Forms.Button
$btnHide.Text = 'Esconder'
$btnHide.Width = 100
$btnHide.Height = 30

$buttons.Controls.Add($btnRefresh)
$buttons.Controls.Add($btnLog)
$buttons.Controls.Add($btnHide)
$form.Controls.Add($buttons)

$notify = New-Object System.Windows.Forms.NotifyIcon
$notify.Icon = [System.Drawing.SystemIcons]::Information
$notify.Text = 'Conexões do PC'
$notify.Visible = $true

$menu = New-Object System.Windows.Forms.ContextMenuStrip
$itemOpen = $menu.Items.Add('Abrir conexões')
$itemRefresh = $menu.Items.Add('Atualizar agora')
[void]$menu.Items.Add('-')
$itemExit = $menu.Items.Add('Sair')
$notify.ContextMenuStrip = $menu

function Show-Alert {
    param([string]$Title, [string]$Text)
    $notify.BalloonTipTitle = $Title
    $notify.BalloonTipText = $Text
    $notify.BalloonTipIcon = [System.Windows.Forms.ToolTipIcon]::Warning
    $notify.ShowBalloonTip(10000)
    try { [System.Media.SystemSounds]::Exclamation.Play() } catch { }
}

function Refresh-Connections {
    $rows = Get-CurrentConnections
    $statusLabel.Text = Get-StatusLine

    $list.BeginUpdate()
    $list.Items.Clear()
    foreach ($row in ($rows | Sort-Object Service, Remote)) {
        $item = New-Object System.Windows.Forms.ListViewItem($row.Service)
        [void]$item.SubItems.Add($row.Remote)
        [void]$item.SubItems.Add($row.Name)
        [void]$item.SubItems.Add([string]$row.LocalPort)
        [void]$list.Items.Add($item)
    }
    if ($rows.Count -eq 0) {
        $item = New-Object System.Windows.Forms.ListViewItem('Sem ligações')
        [void]$item.SubItems.Add('-')
        [void]$item.SubItems.Add('ninguém ligado agora')
        [void]$item.SubItems.Add('-')
        [void]$list.Items.Add($item)
    }
    $list.EndUpdate()

    # Agrupar por aparelho/serviço: varias sessoes do mesmo aparelho
    # sao uma so ligação para efeitos de alerta.
    $current = @{}
    foreach ($row in $rows) {
        if (-not $current.ContainsKey($row.Key)) { $current[$row.Key] = $row }
    }
    $now = Get-Date
    $cooldown = [TimeSpan]::FromMinutes($script:AlertCooldownMinutes)

    if ($script:FirstScan) {
        # Linha de base: quem ja estava ligado no arranque fica registado
        # sem balão e sem som, e nao volta a alertar enquanto ca estiver
        # (nem em sessoes novas do mesmo aparelho).
        foreach ($key in $current.Keys) {
            $row = $current[$key]
            Write-Log ('JA LIGADO (sem alerta)  {0} porta {1} de {2} {3}' -f $row.Service, $row.LocalPort, $row.Remote, $row.Name)
            $script:KnownPeers[$key] = @{ Row = $row; Present = $true; LastSeen = $now; DepartureLogged = $false }
        }
        $script:FirstScan = $false
    } else {
        $newPeers = @()
        foreach ($key in $current.Keys) {
            $row = $current[$key]
            if (-not $script:KnownPeers.ContainsKey($key)) {
                Write-Log ('ENTROU  {0} porta {1} de {2} {3}' -f $row.Service, $row.LocalPort, $row.Remote, $row.Name)
                $script:KnownPeers[$key] = @{ Row = $row; Present = $true; LastSeen = $now; DepartureLogged = $false }
                $newPeers += $row
            } else {
                $known = $script:KnownPeers[$key]
                if (-not $known.Present -and ($now - $known.LastSeen) -gt $cooldown) {
                    # Ausente ha mais que a janela de silêncio: volta a
                    # contar como ligação nova.
                    Write-Log ('ENTROU  {0} porta {1} de {2} {3}' -f $row.Service, $row.LocalPort, $row.Remote, $row.Name)
                    $newPeers += $row
                }
                # Dentro da janela de silêncio: mesmo aparelho a voltar,
                # sem alerta e sem ruido no registo.
                $known.Row = $row
                $known.Present = $true
                $known.LastSeen = $now
                $known.DepartureLogged = $false
            }
        }
        foreach ($key in @($script:KnownPeers.Keys)) {
            $known = $script:KnownPeers[$key]
            if (-not $current.ContainsKey($key)) {
                if ($known.Present) { $known.Present = $false }
                if (-not $known.DepartureLogged -and ($now - $known.LastSeen) -gt $cooldown) {
                    $row = $known.Row
                    Write-Log ('SAIU  {0} porta {1} de {2} {3}' -f $row.Service, $row.LocalPort, $row.Remote, $row.Name)
                    $known.DepartureLogged = $true
                }
            }
        }

        # Um so balão e um so som por verificacao, mesmo que entrem
        # varios aparelhos ao mesmo tempo. Ligacoes locais (tunel SSH
        # para o VNC) nao alertam: quem entrou ja alertou na linha SSH.
        $alertRows = @($newPeers | Where-Object {
            ($script:AlertPorts -contains $_.LocalPort) -and
            $_.Remote -ne '127.0.0.1' -and $_.Remote -ne '::1'
        })
        if ($alertRows.Count -eq 1) {
            $row = $alertRows[0]
            $who = $row.Remote
            if ($row.Name) { $who = '{0} ({1})' -f $row.Name, $row.Remote }
            Show-Alert -Title ('Nova ligação: ' + $row.Service) -Text ('Entrou ' + $who + ' na porta ' + $row.LocalPort + '.')
        } elseif ($alertRows.Count -gt 1) {
            $names = ($alertRows | ForEach-Object {
                if ($_.Name) { '{0} ({1})' -f $_.Name, $_.Service } else { '{0} ({1})' -f $_.Remote, $_.Service }
            }) -join ', '
            Show-Alert -Title 'Novas ligações' -Text ('Entraram: ' + $names + '.')
        }
    }
    $notify.Text = 'Conexões do PC: ' + $rows.Count + ' ligada(s)'
}

$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 5000
$timer.Add_Tick({ Refresh-Connections })

$btnRefresh.Add_Click({ Refresh-Connections })
$itemRefresh.Add_Click({ Refresh-Connections })
$btnLog.Add_Click({
    if (Test-Path $script:LogFile) { Start-Process notepad.exe $script:LogFile }
})
$btnHide.Add_Click({ $form.Hide() })
$itemOpen.Add_Click({ $form.Show(); $form.WindowState = 'Normal'; $form.Activate() })
$notify.Add_DoubleClick({ $form.Show(); $form.WindowState = 'Normal'; $form.Activate() })
$itemExit.Add_Click({
    $script:Exiting = $true
    $timer.Stop()
    $notify.Visible = $false
    $form.Close()
})
$form.Add_FormClosing({
    param($sender, $e)
    if (-not $script:Exiting) {
        $e.Cancel = $true
        $form.Hide()
    }
})

Write-Log 'Monitor de conexões iniciado.'
Refresh-Connections
$timer.Start()
$form.Show()
[System.Windows.Forms.Application]::Run($form)
$notify.Dispose()
$mutex.ReleaseMutex()
