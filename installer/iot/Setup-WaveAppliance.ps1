<#
.SYNOPSIS
    Makes this Windows IoT Enterprise computer a Rekordbox Wave appliance: it starts straight into Wave.

.DESCRIPTION
    Run from an administrator account, after the DJ account has signed in once and installed Wave
    (see docs/windows-iot.md). It sets, for the DJ account:
      - Shell Launcher: Wave instead of Windows' desktop (restarted if it ever crashes)
      - Keyboard Filter: the Windows key and its shortcuts do nothing (administrators are not filtered)
      - Unbranded boot and sign-in: no Windows logo, spinner or sign-in animation
      - Power: the lid and the power button put the computer to sleep; fast startup on
      - No notifications over Wave
      - Windows Update: only when an administrator chooses (nothing downloads, installs or restarts by itself)
    Other accounts (the administrator) keep Windows' desktop. Undo-WaveAppliance.ps1 reverses every part.
    Safe to run again; if Windows asks for a restart after turning features on, restart and run it again.

.PARAMETER User
    The DJ account Wave runs as (a local, standard account), for example DJ.

.PARAMETER WavePath
    Rekordbox Wave.exe, if not where the Setup download installs it for that account.

.PARAMETER KeepWindowsKeys
    Leave the Windows key and its shortcuts working (no Keyboard Filter).

.PARAMETER KeepBootScreen
    Leave Windows' logo and spinner at boot.

.PARAMETER NoFastStartup
    Leave fast startup off: for a computer that also boots another system (another Windows, Linux, Bliss OS), which
    would otherwise find this Windows' drive half-asleep.

.PARAMETER AtBoot
    Used by the one-line installer: run at startup (as SYSTEM) until everything is applied, restarting as Windows needs,
    then remove its own startup task and restart into Wave.

.PARAMETER DryRun
    Only say what would be done.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\Setup-WaveAppliance.ps1 -User DJ
#>
#Requires -RunAsAdministrator
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$User,
    [string]$WavePath,
    [switch]$KeepWindowsKeys,
    [switch]$KeepBootScreen,
    [switch]$NoFastStartup,
    [switch]$AtBoot,
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
$Embedded = 'root\standardcimv2\embedded'
$script:RestartNeeded = $false

function Say([string]$text) { Write-Host $text }
function Step([string]$what, [scriptblock]$do) {
    if ($DryRun) { Write-Host "  would: $what"; return }
    Write-Host "  $what"
    & $do
}
function Set-Value([string]$path, [string]$name, $value, [string]$type = 'DWord') {
    if (-not (Test-Path $path)) { New-Item -Path $path -Force | Out-Null }
    New-ItemProperty -Path $path -Name $name -Value $value -PropertyType $type -Force | Out-Null
}
function Enable-Feature([string]$name) {
    $feature = Get-WindowsOptionalFeature -Online -FeatureName $name -ErrorAction SilentlyContinue
    if (-not $feature) { throw "This Windows has no $name feature: it needs Windows IoT Enterprise (or Enterprise / Education)." }
    if ($feature.State -ne 'Enabled') {
        $result = Enable-WindowsOptionalFeature -Online -FeatureName $name -All -NoRestart
        if ($result.RestartNeeded) { $script:RestartNeeded = $true }
    }
}
function Embedded-Ready([string]$class) {
    return [bool](Get-CimClass -Namespace $Embedded -ClassName $class -ErrorAction SilentlyContinue)
}

Say ''
Say 'Rekordbox Wave appliance setup'
if ($DryRun) { Say '(dry run: nothing is changed)' }
Say ''

# --- This Windows ------------------------------------------------------------------------------------------------
$edition = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').EditionID
Say "Windows edition: $edition"
if ($edition -notmatch 'IoTEnterprise|Enterprise|Education') {
    $message = "Shell Launcher, Keyboard Filter and unbranded boot need Windows IoT Enterprise (this is $edition)."
    if ($DryRun) { Write-Warning $message } else { throw $message }
}

# --- The DJ account ----------------------------------------------------------------------------------------------
$account = Get-LocalUser -Name $User -ErrorAction SilentlyContinue
if (-not $account) { throw "There is no local account named '$User'. Create it first (see the guide)." }
$sid = $account.SID.Value
$admins = $null
try { $admins = Get-LocalGroupMember -SID 'S-1-5-32-544' | Where-Object { $_.SID.Value -eq $sid } } catch { }  # it can fail on orphaned members
if ($admins) {
    Write-Warning "'$User' is an administrator: the Keyboard Filter doesn't apply to administrators, and an administrator account as the appliance leaves you no desktop account to fix things from. A standard account is recommended."
}
$profileItem = Get-CimInstance Win32_UserProfile | Where-Object { $_.SID -eq $sid }
if (-not $profileItem) { throw "'$User' hasn't signed in yet. Sign in as $User once, install Rekordbox Wave there, then run this again." }
$profilePath = $profileItem.LocalPath
Say "DJ account: $User ($profilePath)"

if (-not $WavePath) {
    $candidates = @((Join-Path $profilePath 'AppData\Local\Programs\Rekordbox Wave\Rekordbox Wave.exe'),
                    (Join-Path $env:ProgramFiles 'Rekordbox Wave\Rekordbox Wave.exe'))
    $WavePath = $candidates | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $WavePath) { throw "Rekordbox Wave isn't installed for '$User'. Sign in as $User and install it with the Setup download (or pass -WavePath)." }
}
if (-not (Test-Path $WavePath)) { throw "No Rekordbox Wave at $WavePath" }
Say "Rekordbox Wave: $WavePath"
Say ''

# --- 1. Wave instead of the desktop --------------------------------------------------------------------------------
Say '1. Wave as the DJ account''s only screen (Shell Launcher)'
Step 'turn on Shell Launcher' { Enable-Feature 'Client-EmbeddedShellLauncher' }
$shell = "`"$WavePath`" --appliance"
Step "start $shell for $User" {
    if (-not (Embedded-Ready 'WESL_UserSetting')) { $script:RestartNeeded = $true; Write-Warning 'Shell Launcher is ready after a restart: restart, then run this again.'; return }
    # Exit code 0 (Wave stepping aside for another Wave, or replaced by an update): nothing. Anything else (a crash): Wave again.
    Invoke-CimMethod -Namespace $Embedded -ClassName WESL_UserSetting -MethodName SetDefaultShell -Arguments @{ Shell = 'explorer.exe'; DefaultAction = [int]0 } | Out-Null
    Invoke-CimMethod -Namespace $Embedded -ClassName WESL_UserSetting -MethodName RemoveCustomShell -Arguments @{ Sid = $sid } -ErrorAction SilentlyContinue | Out-Null
    Invoke-CimMethod -Namespace $Embedded -ClassName WESL_UserSetting -MethodName SetCustomShell -Arguments @{
        Sid = $sid; Shell = $shell; CustomReturnCodes = [int[]]@(0); CustomReturnCodesAction = [int[]]@(3); DefaultAction = [int]0 } | Out-Null
    Invoke-CimMethod -Namespace $Embedded -ClassName WESL_UserSetting -MethodName SetEnabled -Arguments @{ Enabled = $true } | Out-Null
}

# --- 2. The Windows key ----------------------------------------------------------------------------------------------
Say '2. The Windows key and its shortcuts (Keyboard Filter)'
if ($KeepWindowsKeys) { Say '  left as they are (-KeepWindowsKeys)' }
else {
    Step 'turn on Keyboard Filter' { Enable-Feature 'Client-KeyboardFilter' }
    Step 'block the Windows key, Win+ shortcuts and Ctrl+Esc (administrators are not filtered)' {
        if (-not (Embedded-Ready 'WEKF_PredefinedKey')) { $script:RestartNeeded = $true; Write-Warning 'Keyboard Filter is ready after a restart: restart, then run this again.'; return }
        $keys = Get-CimInstance -Namespace $Embedded -ClassName WEKF_PredefinedKey |
            Where-Object { $_.Id -match '^(Win|Windows|LWin|RWin)' -or $_.Id -eq 'Ctrl+Esc' }
        foreach ($key in $keys) { if (-not $key.Enabled) { Set-CimInstance -InputObject $key -Property @{ Enabled = $true } } }
        $settings = Get-CimInstance -Namespace $Embedded -ClassName WEKF_Settings | Where-Object { $_.Name -eq 'DisableKeyboardFilterForAdministrators' }
        if ($settings) { Set-CimInstance -InputObject $settings -Property @{ Value = 'true' } }
    }
}

# --- 3. Boot and sign-in -------------------------------------------------------------------------------------------
Say '3. Boot and sign-in without Windows'' logo, spinner or animation'
if ($KeepBootScreen) { Say '  left as they are (-KeepBootScreen)' }
else {
    Step 'turn on unbranded boot and custom sign-in' { Enable-Feature 'Client-EmbeddedBootExp'; Enable-Feature 'Client-EmbeddedLogon' }
    Step 'no boot logo or spinner' {
        & bcdedit.exe /set '{globalsettings}' bootuxdisabled on | Out-Null
        & bcdedit.exe /set '{current}' quietboot yes | Out-Null
    }
    Step 'no sign-in screen or first sign-in animation' {
        Set-Value 'HKLM:\SOFTWARE\Microsoft\Windows Embedded\EmbeddedLogon' 'HideAutoLogonUI' 1
        Set-Value 'HKLM:\SOFTWARE\Microsoft\Windows Embedded\EmbeddedLogon' 'HideFirstLogonAnimation' 1
        Set-Value 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon' 'EnableFirstLogonAnimation' 0
    }
}

# --- 4. Power ------------------------------------------------------------------------------------------------------
Say '4. Sleep from the lid and the power button, waking without a password; fast startup'
Step 'lid and power button: sleep' {
    foreach ($setting in 'LIDACTION', 'PBUTTONACTION') {
        & powercfg.exe /setacvalueindex SCHEME_CURRENT SUB_BUTTONS $setting 1 | Out-Null
        & powercfg.exe /setdcvalueindex SCHEME_CURRENT SUB_BUTTONS $setting 1 | Out-Null
    }
    & powercfg.exe /setactive SCHEME_CURRENT | Out-Null
}
Step 'no password when it wakes from sleep (straight back into Wave)' {
    & powercfg.exe /setacvalueindex SCHEME_CURRENT SUB_NONE CONSOLELOCK 0 | Out-Null
    & powercfg.exe /setdcvalueindex SCHEME_CURRENT SUB_NONE CONSOLELOCK 0 | Out-Null
    & powercfg.exe /setactive SCHEME_CURRENT | Out-Null
    # As a policy too, so a change of power plan doesn't bring the password back ("Require a password when a computer wakes").
    $wake = 'HKLM:\SOFTWARE\Policies\Microsoft\Power\PowerSettings\0e796bdb-100d-47d6-a2d5-f7d2daa51f51'
    Set-Value $wake 'ACSettingIndex' 0
    Set-Value $wake 'DCSettingIndex' 0
}
if ($NoFastStartup) {
    Step 'fast startup off (another system boots from this computer)' {
        Set-Value 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' 'HiberbootEnabled' 0
    }
} else {
    Step 'fast startup on' {
        & powercfg.exe /hibernate on | Out-Null
        Set-Value 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' 'HiberbootEnabled' 1
    }
}

# --- Touch keyboard ---------------------------------------------------------------------------------------------
Say 'Touch keyboard services on (Windows'' touch keyboard without its desktop)'
Step 'the touch keyboard''s services start with Windows' {
    foreach ($name in 'TabletInputService', 'TextInputManagementService') {
        $service = Get-Service -Name $name -ErrorAction SilentlyContinue
        if (-not $service) { continue }
        Set-Service -Name $name -StartupType Automatic
        if ($service.Status -ne 'Running') { Start-Service -Name $name -ErrorAction SilentlyContinue }
    }
}

# --- 5. Notifications ----------------------------------------------------------------------------------------------
Say '5. No notifications over Wave'
Step "notifications off for $User" {
    $loaded = Test-Path "Registry::HKEY_USERS\$sid"
    $hive = if ($loaded) { "Registry::HKEY_USERS\$sid" } else { 'Registry::HKEY_USERS\WaveAppliance' }
    if (-not $loaded) { & reg.exe load 'HKU\WaveAppliance' (Join-Path $profilePath 'NTUSER.DAT') | Out-Null }
    try {
        Set-Value "$hive\Software\Microsoft\Windows\CurrentVersion\PushNotifications" 'ToastEnabled' 0
        Set-Value "$hive\Software\Policies\Microsoft\Windows\CurrentVersion\PushNotifications" 'NoToastApplicationNotification' 1
        Set-Value "$hive\Software\Policies\Microsoft\Windows\Explorer" 'DisableNotificationCenter' 1
    } finally {
        if (-not $loaded) { [gc]::Collect(); Start-Sleep -Milliseconds 500; & reg.exe unload 'HKU\WaveAppliance' | Out-Null }
    }
}

# --- 6. Windows Update ---------------------------------------------------------------------------------------------
Say '6. Windows Update only when an administrator chooses'
Step 'nothing downloads, installs or restarts by itself' {
    $au = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'
    Set-Value $au 'NoAutoUpdate' 0
    Set-Value $au 'AUOptions' 2                       # notify before downloading
    Set-Value $au 'NoAutoRebootWithLoggedOnUsers' 1
}

# --- Done ----------------------------------------------------------------------------------------------------------
Say ''
$autologon = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon' -ErrorAction SilentlyContinue)
if ($autologon.AutoAdminLogon -ne '1' -or $autologon.DefaultUserName -ne $User) {
    Write-Warning "Automatic sign-in as $User isn't set up yet: run Microsoft's Autologon (Sysinternals) for $User (see the guide), or Windows stops at its sign-in screen."
}
if ($DryRun) { Say 'Dry run finished: nothing was changed.' }
elseif ($AtBoot) {
    # The one-line installer's startup task: again after each restart Windows needs (three at most), then off, and
    # one last restart into Wave.
    $state = Join-Path $env:ProgramData 'RekordboxWave\appliance-boots.txt'
    $boots = 0
    if (Test-Path $state) { $boots = [int](Get-Content $state -ErrorAction SilentlyContinue | Select-Object -First 1) }
    if ($script:RestartNeeded -and $boots -lt 3) {
        Set-Content -Path $state -Value ($boots + 1)
        Say 'Restarting to finish turning features on.'
    } else {
        Unregister-ScheduledTask -TaskName 'Rekordbox Wave appliance' -Confirm:$false -ErrorAction SilentlyContinue
        Remove-Item $state -ErrorAction SilentlyContinue
        Say 'Appliance set up: restarting into Rekordbox Wave.'
    }
    Restart-Computer -Force
}
elseif ($script:RestartNeeded) { Say 'Windows needs a restart to finish turning features on: restart, then run this again.'; exit 3010 }
else { Say "Done. Restart: the computer starts straight into Rekordbox Wave as $User. Undo-WaveAppliance.ps1 puts everything back." }
