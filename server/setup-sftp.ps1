# setup-sftp.ps1  (run once, in PowerShell AS ADMINISTRATOR)
# Turns on the Windows OpenSSH server so the phone can reach the PC's files over SFTP.
# Access is limited to Tailscale addresses (100.64.0.0/10). Nothing is opened to the internet.
# Undo: Stop-Service sshd; Set-Service sshd -StartupType Manual; Remove-NetFirewallRule -DisplayName "PULSE SFTP (Tailscale only)"

$ErrorActionPreference = 'Stop'
$tailnet = '100.64.0.0/10'

# 1. Install the OpenSSH server (built into Windows 10/11)
$cap = Get-WindowsCapability -Online -Name 'OpenSSH.Server*'
if ($cap.State -ne 'Installed') {
    Add-WindowsCapability -Online -Name $cap.Name | Out-Null
    Write-Host "OpenSSH server installed."
} else {
    Write-Host "OpenSSH server already installed."
}

# 2. Start it now and at boot
Set-Service -Name sshd -StartupType Automatic
Start-Service sshd
Write-Host "sshd is running."

# 3. Firewall: port 22, Tailscale addresses only
Get-NetFirewallRule -DisplayName 'PULSE SFTP (Tailscale only)' -ErrorAction SilentlyContinue | Remove-NetFirewallRule
New-NetFirewallRule -DisplayName 'PULSE SFTP (Tailscale only)' -Direction Inbound -Action Allow `
    -Protocol TCP -LocalPort 22 -RemoteAddress $tailnet -Profile Any | Out-Null
Write-Host "Firewall rule added: port 22 from $tailnet only."

Write-Host ""
Write-Host "Done. Connect from the phone with:"
Write-Host "  Host: 100.93.198.40   Port: 22"
Write-Host "  User: your Windows account name (haika)  Password: your Windows login password"
Write-Host "Note: the login has access to the whole user profile. Tell me if you want a separate, limited account."
