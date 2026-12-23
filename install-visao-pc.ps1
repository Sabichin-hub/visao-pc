# VISAO PC - instala tudo o que o Visao precisa para operar este PC
$ErrorActionPreference = 'Continue'
$log = Join-Path $PSScriptRoot 'install-visao-pc.log'
function Registar($m){ $linha = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + ' ' + $m; Write-Host $linha; Add-Content $log $linha }
Registar '=== VISAO PC ==='

# 1. Tailscale
if (-not (Test-Path 'C:\Program Files\Tailscale\tailscale.exe')) {
    Registar 'Installing Tailscale...'
    winget install --id Tailscale.Tailscale --exact --silent --accept-package-agreements --accept-source-agreements
}
& 'C:\Program Files\Tailscale\tailscale.exe' up
Registar 'Tailscale ligado (confirma o login no navegador se pedir)'

# 2. OpenSSH Server
$cap = Get-WindowsCapability -Online -Name 'OpenSSH.Server*' | Select-Object -First 1
if ($cap.State -ne 'Installed') {
    Registar 'Installing OpenSSH Server (may take minutes)...'
    Add-WindowsCapability -Online -Name $cap.Name
}
Set-Service sshd -StartupType Automatic
Start-Service sshd
Registar 'SSH a correr'

# 3. UltraVNC
if (-not (Test-Path 'C:\Program Files\uvnc\UltraVNC\winvnc.exe')) {
    Registar 'Installing UltraVNC...'
    winget install --id uvncbvba.UltraVNC --exact --silent --accept-package-agreements --accept-source-agreements
}
& 'C:\Program Files\uvnc\UltraVNC\winvnc.exe' -install
Start-Sleep -Seconds 3
# firewall: so rede Tailscale
Get-NetFirewallRule -DisplayName 'UltraVNC Server*' -ErrorAction SilentlyContinue | ForEach-Object {
    $_ | Get-NetFirewallAddressFilter | Set-NetFirewallAddressFilter -RemoteAddress '100.64.0.0/10'
}
Get-NetFirewallRule -DisplayName 'UltraVNC Viewer*' -ErrorAction SilentlyContinue | Disable-NetFirewallRule
Registar 'UltraVNC a correr, firewall restrita ao Tailscale'
Registar 'Set the VNC password in UltraVNC Server settings'

# 4. Gemini CLI
if (Get-Command node -ErrorAction SilentlyContinue) {
    if (-not (Get-Command gemini -ErrorAction SilentlyContinue)) {
        Registar 'Installing Gemini CLI...'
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
Copy-Item (Join-Path $PSScriptRoot 'proxy-gemini-unsloth.py') $env:USERPROFILE -Force
Registar 'Access scripts copied to desktop'
Registar '=== FIM ==='
