# Rekordbox Wave: one-line appliance installer for Windows 11 IoT Enterprise.
#
#   irm https://github.com/palermostest25/rkbx_wave_den/releases/latest/download/install-iot.ps1 | iex
#
# Run on a freshly installed Windows 11 IoT Enterprise (LTSC), signed in as its administrator account. A window asks
# for the DJ account and the controller, then it installs and checks, in turn: Microsoft's WebView2 runtime, AlphaTheta's
# Rekordbox 7.2.19 (the installer Wave supports, checked against its SHA-256 and AlphaTheta's signature), the controller's
# driver (from inside that Rekordbox, signature checked), Rekordbox Wave for the DJ account, automatic sign-in, and the
# appliance setup (Setup-WaveAppliance.ps1, finished by itself at the next start). After a restart or two the computer
# starts straight into Wave. docs/windows-iot.md explains every step; Undo-WaveAppliance.ps1 reverses the appliance part.

& {
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

$Repo = 'palermostest25/rkbx_wave_den'
$Tag = '__WAVE_TAG__'                                  # set by the release build; 'latest' when run from the repository
if ($Tag -like '__*') { $Tag = 'latest' }
$Self = if ($Tag -eq 'latest') { "https://github.com/$Repo/releases/latest/download/install-iot.ps1" } else { "https://github.com/$Repo/releases/download/$Tag/install-iot.ps1" }
$RekordboxVersion = '7.2.19'
$RekordboxUrl = "https://github.com/$Repo/releases/download/rekordbox-7.2.19/Install_rekordbox_x64_7_2_19.exe"
$RekordboxSha256 = '290bfaa2bbab6d4b650d9e8982b5a8eeaaa86ad168eb8dc3f3d506c11310f862'
$WebView2Url = 'https://go.microsoft.com/fwlink/p/?LinkId=2124703'
$Work = Join-Path $env:ProgramData 'RekordboxWave'
$LogFile = Join-Path $Work 'install-iot.log'
$Testing = $env:WAVE_IOT_TEST                           # 'plan': checks and the plan only, no window, nothing changed

# Controllers whose Windows driver ships inside Rekordbox 7.2.19 (its drivers folder): name -> driver file.
$Drivers = [ordered]@{
    'No controller driver (class compliant, or install it later)' = ''
    'DDJ-FLX10' = 'DDJ-FLX10_1.100.exe'; 'DDJ-REV7' = 'DDJ-REV7_1.100.exe'; 'DDJ-REV5' = 'DDJ-REV5_1.000.exe'
    'DDJ-1000 / DDJ-1000SRT' = 'DDJ-1000_1.110.exe'; 'DDJ-800' = 'DDJ-800_1.000.exe'; 'OPUS-QUAD' = 'OPUS-QUAD_1.100.exe'
    'OMNIS-DUO' = 'OMNIS-DUO_1.000.exe'; 'XDJ-AZ' = 'XDJ-AZ_1.000.exe'; 'XDJ-XZ' = 'XDJ-XZ_1.010.exe'; 'XDJ-RX3' = 'XDJ-RX3_1.110.exe'
    'XDJ-RX2' = 'XDJ-RX2_1.020.exe'; 'XDJ-RX' = 'XDJ-RX_1.300.exe'; 'XDJ-RR' = 'XDJ-RR_1.000.exe'; 'XDJ-AN' = 'XDJ-AN_1.000.exe'
    'XDJ-R1' = 'Pioneer_XDJ_R1_Driver_1.100.exe'; 'DDJ-RZX' = 'DDJ-RZX_1.021.exe'; 'DDJ-RZ' = 'DDJ-RZ_1.200.exe'; 'DDJ-SZ' = 'DDJ-SZ_1.210.exe'
    'DDJ-RR' = 'DDJ-RR_1.300.exe'; 'DDJ-RB' = 'DDJ-RB_1.300.exe'; 'DDJ-RX' = 'DDJ_RX_Driver_1.100.exe'
    'DDJ-SX' = 'Pioneer_DDJ_SX_Driver_1.100.exe'; 'DDJ-SX2' = 'Pioneer_DDJ_SX2_Driver_1.100.exe'; 'DDJ-SR' = 'Pioneer_DDJ_SR_Driver_1.100.exe'
    'DDJ-SB' = 'Pioneer_DDJ_SB_Driver_1.100.exe'; 'DDJ-SB2' = 'Pioneer_DJ_DDJ_SB2_Driver_1.100.exe'; 'DDJ-ERGO' = 'Pioneer_DDJ_ERGO_Driver_1.200.exe'
    'DDJ-WeGO' = 'Pioneer_DDJ_WeGO_Driver_1.100.exe'; 'DDJ-WeGO2' = 'Pioneer_DDJ_WeGO2_Driver_1.100.exe'
    'DDJ-WeGO3' = 'Pioneer_DDJ_WeGO3_Driver_1.100.exe'; 'DDJ-WeGO4' = 'DDJ_WeGO4_Driver_1.000.exe'
    'CDJ / XDJ players (AlphaTheta CDJ/XDJ driver)' = 'AlphaTheta_CDJXDJ_Driver_1.801.exe'
    'DJM-A9' = 'DJM-A9_1.100.exe'; 'DJM-V10' = 'DJM-V10_1.020.exe'; 'DJM-V5' = 'DJM-V5_1.000.exe'; 'DJM-900NXS2' = 'DJM-900NXS2_1.310.exe'
    'DJM-900SRT' = 'DJM-900SRT_1.310.exe'; 'DJM-900nexus' = 'DJM-900nexus_1.810.exe'; 'DJM-2000' = 'DJM-2000_1.410.exe'
    'DJM-850' = 'DJM-850_1.510.exe'; 'DJM-750MK2' = 'DJM-750MK2_1.110.exe'; 'DJM-750' = 'DJM-750_1.400.exe'; 'DJM-450' = 'DJM-450_1.102.exe'
    'DJM-250MK2' = 'DJM-250MK2_1.001.exe'; 'DJM-S11' = 'DJM-S11_1.010.exe'; 'DJM-S9' = 'DJM-S9_1.110.exe'; 'DJM-S7' = 'DJM-S7_1.100.exe'
    'DJM-TOUR1' = 'DJM-TOUR1_1.110.exe'; 'INTERFACE2' = 'INTERFACE2_1.000.exe'; 'euphonia' = 'euphonia_1.000.exe'
    'Another controller: its driver from AlphaTheta''s site' = '?'
}

# --- Small helpers ----------------------------------------------------------------------------------------------
function Log([string]$text) {
    $line = '{0} {1}' -f (Get-Date -Format 'HH:mm:ss'), $text
    if (Test-Path $Work) { Add-Content -Path $LogFile -Value $line }
    if ($script:LogBox) { $script:LogBox.AppendText($line + "`r`n"); Pump } else { Write-Host $line }
}
function Pump { if ($script:Form) { [System.Windows.Forms.Application]::DoEvents() } }
function Is-Admin {
    $me = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
    return $me.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}
function Sha256([string]$path) { return (Get-FileHash -Path $path -Algorithm SHA256).Hash.ToLowerInvariant() }
function Signed-By([string]$path, [string[]]$names) {
    $sig = Get-AuthenticodeSignature -FilePath $path
    if ($sig.Status -ne 'Valid') { return $false }
    $subject = $sig.SignerCertificate.Subject
    foreach ($n in $names) { if ($subject -like "*$n*") { return $true } }
    return $false
}
function Download([string]$url, [string]$file, [string]$what) {
    # In the background, the window kept alive, with the percentage in the log line.
    $client = New-Object System.Net.WebClient
    $client.Headers.Add('User-Agent', 'RekordboxWave-IoT-Installer')
    $state = @{ Done = $false; Error = $null; Percent = 0 }
    Register-ObjectEvent -InputObject $client -EventName DownloadProgressChanged -SourceIdentifier "dl-progress" -MessageData $state -Action {
        $Event.MessageData.Percent = $EventArgs.ProgressPercentage } | Out-Null
    Register-ObjectEvent -InputObject $client -EventName DownloadFileCompleted -SourceIdentifier "dl-done" -MessageData $state -Action {
        $Event.MessageData.Error = $EventArgs.Error; $Event.MessageData.Done = $true } | Out-Null
    try {
        $client.DownloadFileAsync([Uri]$url, $file)
        $shown = -1
        while (-not $state.Done) {
            Start-Sleep -Milliseconds 100
            Pump
            if ($state.Percent -ne $shown -and $state.Percent % 10 -eq 0) { $shown = $state.Percent; Set-Status "$what $shown%" }
        }
        if ($state.Error) { throw "$what didn't download: $($state.Error.Message)" }
    } finally {
        Unregister-Event -SourceIdentifier "dl-progress" -ErrorAction SilentlyContinue
        Unregister-Event -SourceIdentifier "dl-done" -ErrorAction SilentlyContinue
        $client.Dispose()
    }
}
function Wait-Exit($process) {
    while (-not $process.HasExited) { Start-Sleep -Milliseconds 200; Pump }
    return $process.ExitCode
}
function Set-Status([string]$text) { if ($script:StatusLabel) { $script:StatusLabel.Text = $text; Pump } }
function Release-Digests {
    # GitHub's own SHA-256 of each file of this release, to check what's downloaded from it.
    $api = if ($Tag -eq 'latest') { "https://api.github.com/repos/$Repo/releases/latest" } else { "https://api.github.com/repos/$Repo/releases/tags/$Tag" }
    $release = Invoke-RestMethod -Uri $api -Headers @{ 'User-Agent' = 'RekordboxWave-IoT-Installer' }
    $digests = @{}
    foreach ($a in $release.assets) { if ($a.digest -like 'sha256:*') { $digests[$a.name] = $a.digest.Substring(7).ToLowerInvariant() } }
    return @{ Tag = $release.tag_name; Digests = $digests }
}
function Release-File([string]$name, [string]$to, $release) {
    $url = "https://github.com/$Repo/releases/download/$($release.Tag)/$name"
    Download $url $to $name
    $want = $release.Digests[$name]
    if ($want) {
        if ((Sha256 $to) -ne $want) { throw "$name doesn't match GitHub's checksum: not used" }
    } else { Log "  (GitHub gave no checksum for $name)" }
}

# --- What this computer is ------------------------------------------------------------------------------------------
function Get-Checks {
    $cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $edition = $cv.EditionID
    $free = [math]::Round((Get-PSDrive -Name ($env:SystemDrive.TrimEnd(':'))).Free / 1GB)
    $online = $false
    try { Invoke-WebRequest -Uri 'https://github.com' -UseBasicParsing -Method Head -TimeoutSec 15 | Out-Null; $online = $true } catch { }
    $others = @()
    try {
        $firmware = (& bcdedit.exe /enum firmware) -join "`n"
        foreach ($name in 'grub', 'bliss', 'ubuntu', 'fedora', 'debian', 'linux', 'android', 'refind', 'systemd') {
            if ($firmware -match "description\s+[^\n]*$name") { $others += $name }
        }
        # Windows' own recovery environment is a boot loader too: not another Windows.
        $blocks = ((& bcdedit.exe /enum osloader) -join "`n") -split "`n\s*`n"
        $loaders = @($blocks | Where-Object { $_ -match 'identifier' -and $_ -notmatch 'description\s+[^\n]*Recovery' }).Count
        if ($loaders -gt 1) { $others += 'another Windows' }
    } catch { }
    return [pscustomobject]@{
        Edition = $edition; Product = $cv.ProductName; Build = $cv.CurrentBuild
        Lockdown = ($edition -match 'IoTEnterprise|Enterprise|Education')
        X64 = ($env:PROCESSOR_ARCHITECTURE -eq 'AMD64')
        FreeGB = $free; Online = $online; Others = ($others | Select-Object -Unique)
        Admin = (Is-Admin)
        # Windows Update: a restart it's waiting for (features can't be turned on meanwhile), or still at work.
        RebootPending = ((Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') -or
                         (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending'))
        Updating = [bool](Get-Process -Name 'TiWorker', 'TrustedInstaller' -ErrorAction SilentlyContinue | Where-Object { $_.CPU -gt 0 })
        AdminBlank = [WaveLsa]::BlankPassword($env:USERNAME)
    }
}

# --- The steps ------------------------------------------------------------------------------------------------------
function Install-Everything($o) {
    New-Item -ItemType Directory -Force -Path $Work | Out-Null
    # Readable by the DJ account (Wave's installer runs as it from here).
    & icacls.exe $Work /grant '*S-1-5-32-545:(OI)(CI)RX' | Out-Null
    Log "Rekordbox Wave IoT installer ($Tag) on $($o.Checks.Product) build $($o.Checks.Build) ($($o.Checks.Edition))"

    # 1. The DJ account
    Set-Status 'The DJ account'
    $password = ConvertTo-SecureString $o.Password -AsPlainText -Force
    $account = Get-LocalUser -Name $o.User -ErrorAction SilentlyContinue
    if ($account) {
        Set-LocalUser -Name $o.User -Password $password -PasswordNeverExpires $true
        Log "DJ account '$($o.User)' exists: its password is now the one entered"
    } else {
        New-LocalUser -Name $o.User -Password $password -PasswordNeverExpires -FullName 'DJ' -Description 'Rekordbox Wave appliance' | Out-Null
        Log "DJ account '$($o.User)' created"
    }
    try { Add-LocalGroupMember -SID 'S-1-5-32-545' -Member $o.User -ErrorAction Stop } catch { }   # Users (already, usually)

    # 2. WebView2 (Rekordbox's sign-in and streaming pages)
    Set-Status 'Microsoft WebView2'
    $wv = 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}'
    if ((Test-Path $wv) -and (Get-ItemProperty $wv -ErrorAction SilentlyContinue).pv) { Log 'WebView2 is already installed' }
    else {
        $file = Join-Path $Work 'MicrosoftEdgeWebview2Setup.exe'
        Download $WebView2Url $file 'WebView2'
        if (-not (Signed-By $file @('Microsoft Corporation'))) { throw "WebView2's installer isn't signed by Microsoft: not run" }
        $code = Wait-Exit (Start-Process -FilePath $file -ArgumentList '/silent', '/install' -PassThru)
        Log "WebView2 installed (exit $code)"
    }

    # 3. Rekordbox 7.2.19
    Set-Status "Rekordbox $RekordboxVersion"
    $rbDir = Join-Path $env:ProgramFiles "rekordbox\rekordbox $RekordboxVersion"
    if (Test-Path (Join-Path $rbDir 'rekordbox.exe')) { Log "Rekordbox $RekordboxVersion is already installed" }
    else {
        $file = Join-Path $Work 'Install_rekordbox_x64_7_2_19.exe'
        if (-not ((Test-Path $file) -and (Sha256 $file) -eq $RekordboxSha256)) { Download $RekordboxUrl $file 'Rekordbox (660 MB)' }
        if ((Sha256 $file) -ne $RekordboxSha256) { throw "The Rekordbox installer doesn't match its checksum: not run" }
        if (-not (Signed-By $file @('AlphaTheta', 'Pioneer'))) { throw "The Rekordbox installer isn't signed by AlphaTheta: not run" }
        Log 'Rekordbox installer checked (SHA-256 and AlphaTheta''s signature): installing silently'
        $code = Wait-Exit (Start-Process -FilePath $file -ArgumentList '/S' -PassThru)
        if (-not (Test-Path (Join-Path $rbDir 'rekordbox.exe'))) {
            Log "Rekordbox didn't install silently (exit $code): its own installer opens, follow it"
            Wait-Exit (Start-Process -FilePath $file -PassThru) | Out-Null
        }
        if (-not (Test-Path (Join-Path $rbDir 'rekordbox.exe'))) { throw "Rekordbox $RekordboxVersion isn't installed (looked in $rbDir)" }
        Log "Rekordbox $RekordboxVersion installed"
    }

    # 4. The controller's driver
    Set-Status 'The controller''s driver'
    if ($o.Driver -eq '') { Log 'No controller driver chosen' }
    elseif ($o.Driver -eq '?') {
        Log 'Another controller: its driver from AlphaTheta (your browser opens; download the Windows driver, then come back)'
        Start-Process 'https://support.alphatheta.com/en-US/search?query=driver'
        Add-Type -AssemblyName System.Windows.Forms
        $pick = New-Object System.Windows.Forms.OpenFileDialog
        $pick.Title = 'The controller driver you downloaded (.exe or .zip)'
        $pick.Filter = 'Driver (*.exe;*.zip)|*.exe;*.zip'
        $pick.InitialDirectory = Join-Path $env:USERPROFILE 'Downloads'
        if ($pick.ShowDialog() -eq 'OK') { Install-Driver $pick.FileName } else { Log 'No driver chosen: install it later from AlphaTheta''s site' }
    } else {
        $found = Get-ChildItem -Path (Join-Path $env:ProgramFiles 'rekordbox') -Recurse -Filter $o.Driver -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($found) { Install-Driver $found.FullName }
        else {
            Log "$($o.Driver) isn't in Rekordbox's folder: download your controller's driver from AlphaTheta (your browser opens)"
            Start-Process ('https://support.alphatheta.com/en-US/search?query=' + [Uri]::EscapeDataString($o.Controller + ' driver'))
        }
    }

    # 5. Rekordbox Wave, for the DJ account (it updates itself there, no administrator needed)
    Set-Status 'Rekordbox Wave'
    $release = Release-Digests
    Log "Rekordbox Wave $($release.Tag)"
    $setup = Join-Path $Work 'Rekordbox-Wave-Setup-Windows-x64.exe'
    Release-File 'Rekordbox-Wave-Setup-Windows-x64.exe' $setup $release
    $credential = New-Object System.Management.Automation.PSCredential($o.User, $password)
    $code = Wait-Exit (Start-Process -FilePath $setup -ArgumentList '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/TASKS=""' `
        -Credential $credential -LoadUserProfile -WorkingDirectory $Work -PassThru)
    $djProfile = (Get-CimInstance Win32_UserProfile | Where-Object { $_.SID -eq (Get-LocalUser -Name $o.User).SID.Value }).LocalPath
    $wave = Join-Path $djProfile 'AppData\Local\Programs\Rekordbox Wave\Rekordbox Wave.exe'
    if (-not (Test-Path $wave)) { throw "Rekordbox Wave didn't install for $($o.User) (exit $code)" }
    Log "Rekordbox Wave installed for $($o.User): $wave"

    # 6. The appliance kit, and Windows' lockdown features turned on now (they finish at the next start)
    Set-Status 'Windows'' appliance features'
    foreach ($name in 'Setup-WaveAppliance.ps1', 'Undo-WaveAppliance.ps1') { Release-File $name (Join-Path $Work $name) $release }
    $features = @('Client-EmbeddedShellLauncher')
    if ($o.BlockKeys) { $features += 'Client-KeyboardFilter' }
    if ($o.HideBoot) { $features += 'Client-EmbeddedBootExp', 'Client-EmbeddedLogon' }
    foreach ($f in $features) {
        Set-Status "Turning on $f"
        $job = Start-Job -ScriptBlock { param($n) Enable-WindowsOptionalFeature -Online -FeatureName $n -All -NoRestart -WarningAction SilentlyContinue } -ArgumentList $f
        while ($job.State -eq 'Running') { Start-Sleep -Milliseconds 200; Pump }
        Receive-Job $job -ErrorAction SilentlyContinue | Out-Null
        Remove-Job $job -Force
        Log "$f on"
    }

    # 7. Automatic sign-in, the password kept as Windows' encrypted secret (as Microsoft's Autologon does)
    Set-Status 'Automatic sign-in'
    $stored = [WaveLsa]::Store('DefaultPassword', $o.Password)
    if ($stored -ne 0) { throw "Automatic sign-in couldn't be set (error $stored)" }
    $winlogon = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon'
    Set-ItemProperty -Path $winlogon -Name 'AutoAdminLogon' -Value '1'
    Set-ItemProperty -Path $winlogon -Name 'DefaultUserName' -Value $o.User
    Set-ItemProperty -Path $winlogon -Name 'DefaultDomainName' -Value $env:COMPUTERNAME
    Remove-ItemProperty -Path $winlogon -Name 'DefaultPassword' -ErrorAction SilentlyContinue
    Remove-ItemProperty -Path $winlogon -Name 'AutoLogonCount' -ErrorAction SilentlyContinue
    $passwordless = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\PasswordLess\Device'
    if (-not (Test-Path $passwordless)) { New-Item -Path $passwordless -Force | Out-Null }
    Set-ItemProperty -Path $passwordless -Name 'DevicePasswordLessBuildVersion' -Value 0 -Type DWord
    Log "$($o.User) signs in by itself"

    # 8. Windows' boot menu, when there is more than one Windows: this one named and chosen after 3 seconds
    if ($o.Checks.Others -contains 'another Windows') {
        & bcdedit.exe /set '{current}' description 'Rekordbox Wave' | Out-Null
        & bcdedit.exe /default '{current}' | Out-Null
        & bcdedit.exe /timeout 3 | Out-Null
        Log 'Windows'' boot menu: "Rekordbox Wave" first, chosen after 3 seconds'
    }

    # 9. The rest at the next start, as SYSTEM: Setup-WaveAppliance.ps1 -AtBoot (it restarts into Wave, then removes itself)
    Set-Status 'Finishing at the next start'
    $setupScript = Join-Path $Work 'Setup-WaveAppliance.ps1'
    $command = "& '$setupScript' -User '$($o.User)' -WavePath '$wave' -AtBoot"
    if (-not $o.BlockKeys) { $command += ' -KeepWindowsKeys' }
    if (-not $o.HideBoot) { $command += ' -KeepBootScreen' }
    if ($o.NoFastStartup) { $command += ' -NoFastStartup' }
    $command += " *>> '$Work\appliance-boot.log'"
    $action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -Command `"$command`""
    $trigger = New-ScheduledTaskTrigger -AtStartup
    $principal = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
    Register-ScheduledTask -TaskName 'Rekordbox Wave appliance' -Action $action -Trigger $trigger -Principal $principal -Force | Out-Null
    Log 'The appliance setup finishes by itself at the next start, then restarts into Wave'
    Set-Status 'Ready: restart to finish'
}

function Install-Driver([string]$path) {
    $file = $path
    if ($path -like '*.zip') {
        $out = Join-Path $Work ('driver-' + [IO.Path]::GetFileNameWithoutExtension($path))
        Expand-Archive -Path $path -DestinationPath $out -Force
        $file = (Get-ChildItem -Path $out -Recurse -Filter *.exe | Sort-Object { $_.FullName.Length } | Select-Object -First 1).FullName
        if (-not $file) { throw "No driver installer in $path" }
    }
    if (-not (Signed-By $file @('AlphaTheta', 'Pioneer'))) { throw "$([IO.Path]::GetFileName($file)) isn't signed by AlphaTheta or Pioneer: not run" }
    Log "Driver $([IO.Path]::GetFileName($file)) checked (AlphaTheta's signature): its installer opens, follow it (a few clicks)"
    $code = Wait-Exit (Start-Process -FilePath $file -PassThru)
    Log "Driver installer finished (exit $code)"
}

# Windows' encrypted store for the automatic sign-in password (LsaStorePrivateData, DefaultPassword), as Autologon uses.
if (-not ('WaveLsa' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class WaveLsa {
    [StructLayout(LayoutKind.Sequential)] struct LsaString { public UInt16 Length; public UInt16 MaximumLength; public IntPtr Buffer; }
    [StructLayout(LayoutKind.Sequential)] struct LsaAttributes { public int Length; public IntPtr RootDirectory; public IntPtr ObjectName; public uint Attributes; public IntPtr SecurityDescriptor; public IntPtr SecurityQualityOfService; }
    [DllImport("advapi32.dll")] static extern uint LsaOpenPolicy(IntPtr system, ref LsaAttributes attributes, uint access, out IntPtr policy);
    [DllImport("advapi32.dll")] static extern uint LsaStorePrivateData(IntPtr policy, ref LsaString key, ref LsaString data);
    [DllImport("advapi32.dll")] static extern uint LsaClose(IntPtr policy);
    [DllImport("advapi32.dll")] static extern int LsaNtStatusToWinError(uint status);
    static LsaString Make(string s) {
        LsaString u = new LsaString();
        u.Buffer = Marshal.StringToHGlobalUni(s);
        u.Length = (UInt16)(s.Length * 2);
        u.MaximumLength = (UInt16)(s.Length * 2 + 2);
        return u;
    }
    [DllImport("advapi32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    static extern bool LogonUser(string user, string domain, string password, int type, int provider, out IntPtr token);
    [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr handle);
    // True when the account signs in with an empty password (or Windows refuses it only because it's empty: 1327).
    public static bool BlankPassword(string user) {
        IntPtr token;
        if (LogonUser(user, ".", "", 2, 0, out token)) { CloseHandle(token); return true; }
        return Marshal.GetLastWin32Error() == 1327;
    }
    public static int Store(string key, string value) {
        LsaAttributes attributes = new LsaAttributes();
        attributes.Length = Marshal.SizeOf(typeof(LsaAttributes));
        IntPtr policy;
        uint status = LsaOpenPolicy(IntPtr.Zero, ref attributes, 0x00F0FFF, out policy);
        if (status != 0) return LsaNtStatusToWinError(status);
        LsaString k = Make(key), d = Make(value);
        status = LsaStorePrivateData(policy, ref k, ref d);
        Marshal.FreeHGlobal(k.Buffer);
        Marshal.FreeHGlobal(d.Buffer);
        LsaClose(policy);
        return status == 0 ? 0 : LsaNtStatusToWinError(status);
    }
}
'@
}

# --- Testing (CI): the checks and the plan, nothing changed ----------------------------------------------------------
if ($Testing -eq 'plan') {
    $c = Get-Checks
    Write-Host "Edition $($c.Edition) (lockdown: $($c.Lockdown)), x64 $($c.X64), free $($c.FreeGB) GB, online $($c.Online), admin $($c.Admin), others: $($c.Others -join ', ')"
    Write-Host "Restart pending $($c.RebootPending), updating $($c.Updating), blank admin password $($c.AdminBlank)"
    Write-Host "Controllers: $($Drivers.Count - 2) drivers from Rekordbox $RekordboxVersion"
    $r = Release-Digests
    foreach ($name in 'Rekordbox-Wave-Setup-Windows-x64.exe', 'Setup-WaveAppliance.ps1', 'Undo-WaveAppliance.ps1') {
        Write-Host ("{0}: {1}" -f $name, $(if ($r.Digests[$name]) { 'checksum ' + $r.Digests[$name].Substring(0, 12) } else { 'no checksum' }))
    }
    Write-Host 'Plan finished: nothing was changed.'
    return
}

# --- Administrator, and a window-friendly PowerShell ------------------------------------------------------------------
if (-not (Is-Admin)) {
    Write-Host 'Rekordbox Wave installer: asking Windows for administrator rights...'
    Start-Process powershell.exe -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -STA -Command `"irm '$Self' | iex`""
    return
}
if ([Threading.Thread]::CurrentThread.ApartmentState -ne 'STA') {
    Start-Process powershell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -STA -Command `"irm '$Self' | iex`""
    return
}

# --- The window -------------------------------------------------------------------------------------------------------
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()
$bg = [System.Drawing.Color]::FromArgb(11, 12, 14); $card = [System.Drawing.Color]::FromArgb(22, 24, 28)
$ink = [System.Drawing.Color]::FromArgb(241, 243, 245); $dim = [System.Drawing.Color]::FromArgb(154, 163, 173)
$blue = [System.Drawing.Color]::FromArgb(31, 143, 255); $red = [System.Drawing.Color]::FromArgb(255, 59, 48)
$green = [System.Drawing.Color]::FromArgb(52, 199, 89)
$font = New-Object System.Drawing.Font('Segoe UI', 11)
$bold = New-Object System.Drawing.Font('Segoe UI Semibold', 11)
$title = New-Object System.Drawing.Font('Segoe UI Semibold', 20)

$form = New-Object System.Windows.Forms.Form
$script:Form = $form
$form.Text = 'Rekordbox Wave: appliance installer'
$form.Size = New-Object System.Drawing.Size(860, 640)
$form.StartPosition = 'CenterScreen'
$form.FormBorderStyle = 'FixedDialog'; $form.MaximizeBox = $false
$form.BackColor = $bg; $form.ForeColor = $ink; $form.Font = $font
$form.AutoScaleMode = 'Dpi'

function New-Label([string]$text, [int]$x, [int]$y, [int]$w, [int]$h, $f = $font, $color = $ink) {
    $l = New-Object System.Windows.Forms.Label
    $l.Text = $text; $l.Location = New-Object System.Drawing.Point($x, $y); $l.Size = New-Object System.Drawing.Size($w, $h)
    $l.Font = $f; $l.ForeColor = $color; $l.BackColor = [System.Drawing.Color]::Transparent
    return $l
}
function New-Button([string]$text, [int]$x, [int]$y, [int]$w, $color) {
    $b = New-Object System.Windows.Forms.Button
    $b.Text = $text; $b.Location = New-Object System.Drawing.Point($x, $y); $b.Size = New-Object System.Drawing.Size($w, 46)
    $b.FlatStyle = 'Flat'; $b.FlatAppearance.BorderSize = 0; $b.BackColor = $color; $b.ForeColor = [System.Drawing.Color]::White
    $b.Font = $bold; $b.Cursor = [System.Windows.Forms.Cursors]::Hand
    return $b
}

$form.Controls.Add((New-Label 'REKORDBOX WAVE' 32 22 600 40 $title))
$form.Controls.Add((New-Label 'Appliance installer for Windows 11 IoT Enterprise: this computer starts straight into Wave.' 34 64 780 26 $font $dim))
$pages = New-Object System.Windows.Forms.Panel
$pages.Location = New-Object System.Drawing.Point(32, 104); $pages.Size = New-Object System.Drawing.Size(780, 400); $pages.BackColor = $card
$form.Controls.Add($pages)
$back = New-Button 'BACK' 32 528 140 ([System.Drawing.Color]::FromArgb(44, 48, 54))
$next = New-Button 'NEXT' 672 528 140 $blue
$form.Controls.AddRange(@($back, $next))

# Page 1: this computer
$checks = Get-Checks
$p1 = New-Object System.Windows.Forms.Panel; $p1.Dock = 'Fill'
$p1.Controls.Add((New-Label 'This computer' 24 18 700 30 $bold))
$rows = @(
    @(($checks.Lockdown), "Windows: $($checks.Product) ($($checks.Edition))", 'Needs Windows 11 IoT Enterprise (or Enterprise / Education) for the appliance lockdown.'),
    @(($checks.X64), '64-bit (x64) processor', 'Rekordbox and Wave need an x64 computer.'),
    @(($checks.Online), 'Connected to the internet', 'Connect to Wi-Fi or a network cable, then start the installer again.'),
    @(($checks.FreeGB -ge 15), "$($checks.FreeGB) GB free", 'Needs about 15 GB free.'),
    @((-not $checks.RebootPending), 'No Windows update waiting for a restart', 'Windows has installed updates and waits for a restart: restart, then run the line again.'),
    @((-not $checks.AdminBlank), "Your account ($env:USERNAME) has a password", 'Give it one first (Ctrl+Alt+Del > Change a password, Old password empty), then run the line again.')
)
$y = 64
$ok = $true
foreach ($r in $rows) {
    $mark = if ($r[0]) { 'OK' } else { 'NO' }
    $p1.Controls.Add((New-Label $mark 24 $y 40 26 $bold $(if ($r[0]) { $green } else { $red })))
    $p1.Controls.Add((New-Label $r[1] 70 $y 680 26))
    if (-not $r[0]) { $p1.Controls.Add((New-Label $r[2] 70 ($y + 26) 680 24 $font $dim)); $ok = $false; $y += 26 }
    $y += 40
}
if ($checks.Updating) { $p1.Controls.Add((New-Label 'Windows Update seems busy in the background: best let it finish (Settings > Windows Update) before installing.' 24 ($y - 6) 730 26 $font $red)); $y += 24 }
$othersText = if ($checks.Others) { "Another system boots from this computer ($($checks.Others -join ', ')): fast startup stays off, so it never finds this Windows half-asleep." } else { 'No other system found on this computer.' }
$p1.Controls.Add((New-Label $othersText 24 ($y + 10) 730 50 $font $dim))
$p1.Controls.Add((New-Label 'It installs Microsoft WebView2, Rekordbox 7.2.19, your controller''s driver and Rekordbox Wave, sets up the DJ account to sign in by itself, and makes Wave its only screen. Your other accounts keep Windows'' desktop.' 24 ($y + 64) 730 70 $font $dim))

# Page 2: the DJ account
$p2 = New-Object System.Windows.Forms.Panel; $p2.Dock = 'Fill'
$p2.Controls.Add((New-Label 'The DJ account' 24 18 700 30 $bold))
$p2.Controls.Add((New-Label 'Wave runs as this account, a standard (not administrator) account that signs in by itself. Keep your administrator account for maintenance.' 24 52 730 50 $font $dim))
$p2.Controls.Add((New-Label 'Name' 24 116 200 26))
$userBox = New-Object System.Windows.Forms.TextBox; $userBox.Location = New-Object System.Drawing.Point(24, 144); $userBox.Size = New-Object System.Drawing.Size(320, 30); $userBox.Text = 'DJ'
$p2.Controls.Add($userBox)
$p2.Controls.Add((New-Label 'Password' 24 190 200 26))
$passBox = New-Object System.Windows.Forms.TextBox; $passBox.Location = New-Object System.Drawing.Point(24, 218); $passBox.Size = New-Object System.Drawing.Size(320, 30); $passBox.UseSystemPasswordChar = $true
$p2.Controls.Add($passBox)
$p2.Controls.Add((New-Label 'Password again' 24 264 200 26))
$pass2Box = New-Object System.Windows.Forms.TextBox; $pass2Box.Location = New-Object System.Drawing.Point(24, 292); $pass2Box.Size = New-Object System.Drawing.Size(320, 30); $pass2Box.UseSystemPasswordChar = $true
$p2.Controls.Add($pass2Box)
$p2.Controls.Add((New-Label 'Windows keeps it encrypted for the automatic sign-in.' 24 336 700 26 $font $dim))

# Page 3: the controller
$p3 = New-Object System.Windows.Forms.Panel; $p3.Dock = 'Fill'
$p3.Controls.Add((New-Label 'Your controller' 24 18 700 30 $bold))
$p3.Controls.Add((New-Label 'Its Windows driver comes from inside Rekordbox 7.2.19 (checked as AlphaTheta''s). Its own installer opens for a few clicks.' 24 52 730 50 $font $dim))
$controllerBox = New-Object System.Windows.Forms.ComboBox; $controllerBox.DropDownStyle = 'DropDownList'
$controllerBox.Location = New-Object System.Drawing.Point(24, 116); $controllerBox.Size = New-Object System.Drawing.Size(500, 30)
foreach ($k in $Drivers.Keys) { [void]$controllerBox.Items.Add($k) }
$controllerBox.SelectedItem = 'DDJ-FLX10'
$p3.Controls.Add($controllerBox)

# Page 4: options
$p4 = New-Object System.Windows.Forms.Panel; $p4.Dock = 'Fill'
$p4.Controls.Add((New-Label 'Options' 24 18 700 30 $bold))
function New-Check([string]$text, [string]$help, [int]$y, [bool]$on) {
    $c = New-Object System.Windows.Forms.CheckBox
    $c.Text = $text; $c.Checked = $on; $c.Location = New-Object System.Drawing.Point(24, $y); $c.Size = New-Object System.Drawing.Size(720, 28)
    $p4.Controls.Add($c)
    $p4.Controls.Add((New-Label $help 48 ($y + 28) 700 26 $font $dim))
    return $c
}
$keysCheck = New-Check 'Block the Windows key and its shortcuts' 'Nothing a stray key press can bring up over Wave (your administrator account isn''t affected).' 64 $true
$bootCheck = New-Check 'No Windows logo, spinner or sign-in screen while it starts' 'Black, then Wave''s own startup screen.' 136 $true
$fastCheck = New-Check 'Fast startup' 'Starts quicker after a shut down. Off when another system boots from this computer.' 208 (-not $checks.Others)
$p4.Controls.Add((New-Label 'The lid and the power button put it to sleep; notifications are off; Windows updates only when your administrator account chooses.' 24 290 730 50 $font $dim))

# Page 5: installing
$p5 = New-Object System.Windows.Forms.Panel; $p5.Dock = 'Fill'
$script:StatusLabel = New-Label 'Ready to install' 24 18 730 30 $bold
$p5.Controls.Add($script:StatusLabel)
$script:LogBox = New-Object System.Windows.Forms.TextBox
$script:LogBox.Multiline = $true; $script:LogBox.ReadOnly = $true; $script:LogBox.ScrollBars = 'Vertical'
$script:LogBox.Location = New-Object System.Drawing.Point(24, 56); $script:LogBox.Size = New-Object System.Drawing.Size(730, 320)
$script:LogBox.BackColor = $bg; $script:LogBox.ForeColor = $dim; $script:LogBox.Font = New-Object System.Drawing.Font('Consolas', 10)
$p5.Controls.Add($script:LogBox)

$all = @($p1, $p2, $p3, $p4, $p5)
$script:page = 0
function Show-Page([int]$n) {
    $script:page = $n
    $pages.Controls.Clear(); $pages.Controls.Add($all[$n])
    $back.Visible = ($n -gt 0 -and $n -lt 4)
    $next.Text = @('NEXT', 'NEXT', 'NEXT', 'INSTALL', 'INSTALLING')[$n]
    $next.Enabled = -not ($n -eq 0 -and -not $ok)
}
$back.Add_Click({ Show-Page ($script:page - 1) })
$next.Add_Click({
    if ($script:page -eq 1) {
        $name = $userBox.Text.Trim()
        if ($name -notmatch '^[A-Za-z0-9._-]{1,20}$') { [System.Windows.Forms.MessageBox]::Show('Use letters, digits, . _ or - (20 at most) for the name.', 'Rekordbox Wave') | Out-Null; return }
        if ($passBox.Text.Length -lt 4) { [System.Windows.Forms.MessageBox]::Show('Give the DJ account a password (4 characters or more).', 'Rekordbox Wave') | Out-Null; return }
        if ($passBox.Text -ne $pass2Box.Text) { [System.Windows.Forms.MessageBox]::Show('The two passwords differ.', 'Rekordbox Wave') | Out-Null; return }
        if ($name -eq $env:USERNAME) { [System.Windows.Forms.MessageBox]::Show('Choose another name than this administrator account.', 'Rekordbox Wave') | Out-Null; return }
    }
    if ($script:page -eq 4) {
        if ($next.Text -eq 'RESTART NOW') { Restart-Computer -Force }
        return
    }
    if ($script:page -lt 3) { Show-Page ($script:page + 1); return }
    Show-Page 4
    $next.Enabled = $false
    $options = @{
        Checks = $checks; User = $userBox.Text.Trim(); Password = $passBox.Text
        Controller = [string]$controllerBox.SelectedItem; Driver = $Drivers[[string]$controllerBox.SelectedItem]
        BlockKeys = $keysCheck.Checked; HideBoot = $bootCheck.Checked; NoFastStartup = -not $fastCheck.Checked
    }
    try {
        Install-Everything $options
        $script:StatusLabel.Text = 'Done: restart, and the computer finishes setting up and starts into Rekordbox Wave.'
        $script:StatusLabel.ForeColor = $green
        Log 'Restart when ready. It may restart once more by itself, then Wave appears.'
        $next.Text = 'RESTART NOW'; $next.Enabled = $true
    } catch {
        Log ('STOPPED: ' + $_.Exception.Message)
        $script:StatusLabel.Text = 'Stopped: ' + $_.Exception.Message
        $script:StatusLabel.ForeColor = $red
        $next.Text = 'CLOSE'; $next.Enabled = $true
        $next.Add_Click({ $form.Close() })
        Log "Fix that and run the installer again: it picks up where it left off. The log is $LogFile"
    }
})
Show-Page 0
[void]$form.ShowDialog()
}
