<#
.SYNOPSIS
    Puts Windows back as it was before Setup-WaveAppliance.ps1: the DJ account gets Windows' desktop again.

.DESCRIPTION
    Run from an administrator account. Reverses each part of the appliance setup: Shell Launcher for the DJ account,
    the Keyboard Filter's blocked keys, the unbranded boot and sign-in, notifications and the Windows Update policy.
    Sleep on the lid and power button and fast startup are left on (Windows' own defaults on most laptops).
    Rekordbox Wave, Rekordbox and the DJ account are not touched; automatic sign-in is turned off.

.PARAMETER User
    The DJ account the appliance was set up for.

.PARAMETER DryRun
    Only say what would be done.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\Undo-WaveAppliance.ps1 -User DJ
#>
#Requires -RunAsAdministrator
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$User,
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
$Embedded = 'root\standardcimv2\embedded'

function Step([string]$what, [scriptblock]$do) {
    if ($DryRun) { Write-Host "  would: $what"; return }
    Write-Host "  $what"
    try { & $do } catch { Write-Warning "$what - $($_.Exception.Message)" }
}
function Remove-Value([string]$path, [string]$name) {
    if (Test-Path $path) { Remove-ItemProperty -Path $path -Name $name -ErrorAction SilentlyContinue }
}

Write-Host ''
Write-Host 'Rekordbox Wave appliance: undo'
if ($DryRun) { Write-Host '(dry run: nothing is changed)' }
Write-Host ''

$account = Get-LocalUser -Name $User -ErrorAction SilentlyContinue
if (-not $account) { throw "There is no local account named '$User'." }
$sid = $account.SID.Value
$profileItem = Get-CimInstance Win32_UserProfile | Where-Object { $_.SID -eq $sid }

Step "Windows' desktop for $User again (Shell Launcher)" {
    if (Get-CimClass -Namespace $Embedded -ClassName WESL_UserSetting -ErrorAction SilentlyContinue) {
        Invoke-CimMethod -Namespace $Embedded -ClassName WESL_UserSetting -MethodName RemoveCustomShell -Arguments @{ Sid = $sid } -ErrorAction SilentlyContinue | Out-Null
        $custom = @(Get-CimInstance -Namespace $Embedded -ClassName WESL_UserSetting -ErrorAction SilentlyContinue | Where-Object { $_.Sid })
        if ($custom.Count -eq 0) { Invoke-CimMethod -Namespace $Embedded -ClassName WESL_UserSetting -MethodName SetEnabled -Arguments @{ Enabled = $false } | Out-Null }
    }
}
Step 'the Windows key and its shortcuts work again (Keyboard Filter)' {
    if (Get-CimClass -Namespace $Embedded -ClassName WEKF_PredefinedKey -ErrorAction SilentlyContinue) {
        Get-CimInstance -Namespace $Embedded -ClassName WEKF_PredefinedKey |
            Where-Object { ($_.Id -match '^(Win|Windows|LWin|RWin)' -or $_.Id -eq 'Ctrl+Esc') -and $_.Enabled } |
            ForEach-Object { Set-CimInstance -InputObject $_ -Property @{ Enabled = $false } }
    }
}
Step "Windows' logo and spinner at boot again" {
    & bcdedit.exe /set '{globalsettings}' bootuxdisabled off | Out-Null
    & bcdedit.exe /deletevalue '{current}' quietboot | Out-Null
}
Step 'the sign-in screen and its animation again' {
    Remove-Value 'HKLM:\SOFTWARE\Microsoft\Windows Embedded\EmbeddedLogon' 'HideAutoLogonUI'
    Remove-Value 'HKLM:\SOFTWARE\Microsoft\Windows Embedded\EmbeddedLogon' 'HideFirstLogonAnimation'
    Remove-Value 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon' 'EnableFirstLogonAnimation'
}
Step "notifications for $User again" {
    if (-not $profileItem) { return }
    $loaded = Test-Path "Registry::HKEY_USERS\$sid"
    $hive = if ($loaded) { "Registry::HKEY_USERS\$sid" } else { 'Registry::HKEY_USERS\WaveAppliance' }
    if (-not $loaded) { & reg.exe load 'HKU\WaveAppliance' (Join-Path $profileItem.LocalPath 'NTUSER.DAT') | Out-Null }
    try {
        Remove-Value "$hive\Software\Microsoft\Windows\CurrentVersion\PushNotifications" 'ToastEnabled'
        Remove-Value "$hive\Software\Policies\Microsoft\Windows\CurrentVersion\PushNotifications" 'NoToastApplicationNotification'
        Remove-Value "$hive\Software\Policies\Microsoft\Windows\Explorer" 'DisableNotificationCenter'
    } finally {
        if (-not $loaded) { [gc]::Collect(); Start-Sleep -Milliseconds 500; & reg.exe unload 'HKU\WaveAppliance' | Out-Null }
    }
}
Step 'automatic sign-in off, and the installer''s startup task removed' {
    $winlogon = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon'
    Set-ItemProperty -Path $winlogon -Name 'AutoAdminLogon' -Value '0'
    Remove-Value $winlogon 'DefaultPassword'
    Unregister-ScheduledTask -TaskName 'Rekordbox Wave appliance' -Confirm:$false -ErrorAction SilentlyContinue
}
Step 'a password when it wakes from sleep again' {
    Remove-Item 'HKLM:\SOFTWARE\Policies\Microsoft\Power\PowerSettings\0e796bdb-100d-47d6-a2d5-f7d2daa51f51' -ErrorAction SilentlyContinue
    & powercfg.exe /setacvalueindex SCHEME_CURRENT SUB_NONE CONSOLELOCK 1 | Out-Null
    & powercfg.exe /setdcvalueindex SCHEME_CURRENT SUB_NONE CONSOLELOCK 1 | Out-Null
    & powercfg.exe /setactive SCHEME_CURRENT | Out-Null
}
Step "Windows Update as Windows' default again" {
    $au = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'
    foreach ($name in 'NoAutoUpdate', 'AUOptions', 'NoAutoRebootWithLoggedOnUsers') { Remove-Value $au $name }
}

Write-Host ''
if ($DryRun) { Write-Host 'Dry run finished: nothing was changed.' }
else { Write-Host "Done. Restart: Windows asks who signs in, and $User gets Windows' desktop." }
