# Rekordbox Wave as an appliance: Windows 11 IoT Enterprise

This is an **optional** extra. Rekordbox Wave on ordinary Windows 10/11 and on macOS is, and stays, the main way to
run it: see the [README](../README.md). This guide is for a computer given over to DJing, that switches on straight
into Wave the way a CDJ does:

- no Windows desktop, taskbar, Start menu, sign-in screen, logo or spinner: black, then Wave's own loading screen;
- the Windows key and its shortcuts do nothing on the DJ account;
- no notifications over Wave, and no Windows updates or restarts unless you choose them;
- the lid and the power button put it to sleep, and it wakes into Wave in a second or two, with no password;
- if Wave ever crashes, Windows starts it again.

It uses **Windows 11 IoT Enterprise LTSC 2024**, the Windows made for single-purpose machines: its lockdown features
(Shell Launcher, Keyboard Filter, unbranded boot) aren't in Windows Home or Pro, and being LTSC it gets security fixes
for years and never the yearly Windows feature updates. Once Windows is installed, **one line** does the rest.

**Contents:** [What you need](#what-you-need) · [1. Install Windows](#1-install-windows-11-iot-enterprise) ·
[Beside another system (GRUB, Bliss OS, another Windows)](#beside-another-system-grub-bliss-os-another-windows) ·
[2. The one line](#2-the-one-line) · [3. The first start](#3-the-first-start) · [Using it](#using-it) ·
[Maintenance](#maintenance) · [Undo it](#undo-it) · [By hand](#by-hand-without-the-one-line) ·
[When something isn't right](#when-something-isnt-right)

---

## What you need

| | |
|---|---|
| **Windows 11 IoT Enterprise LTSC 2024** | Its installation ISO, **x64**, not an "N" edition (N lacks the media codecs Rekordbox plays music with). **To try it free:** Microsoft's [Evaluation Center](https://www.microsoft.com/en-us/evalcenter/evaluate-windows-11-iot-enterprise-ltsc) gives a 90-day evaluation (fill in the form, download the x64 ISO; no product key). An evaluation can't be turned into the paid version with a key: when you buy, you install again, the same way. **To buy:** through Microsoft's authorised embedded distributors and their resellers (keys sold cheaply elsewhere are often not genuine). |
| **A USB stick** | 8 GB or more, to install Windows from (it is erased). |
| **Rufus** | [rufus.ie](https://rufus.ie): writes the ISO to the USB stick (on any Windows computer). |
| **Your computer's drivers** | From its maker, if Windows Update doesn't find them all. A Surface: Microsoft's *Surface drivers and firmware* `.msi` for your exact model. Download it **before** you start (a fresh Windows may have no Wi-Fi driver). |

Everything else (WebView2, Rekordbox 7.2.19, your controller's driver, Wave, automatic sign-in, the lockdown) the
one line installs and checks.

Check the ISO you downloaded matches Microsoft's [published SHA-256](https://cdn-dynmedia-1.microsoft.com/is/content/microsoftcorp/microsoft/final/en-us/microsoft-brand/documents/Windows11IoTEnterpriseLTSC2024EvalHashValues.pdf):
in PowerShell, `Get-FileHash .\the-file.iso`.

> **Back up first.** Copy off your music and anything else you keep on the computer, and export your Rekordbox
> library (Rekordbox: File › Library › Backup Library) to an external drive.

## 1. Install Windows 11 IoT Enterprise

*Installing beside another system you keep (Bliss OS through GRUB, or your current Windows)? Read
[the next section](#beside-another-system-grub-bliss-os-another-windows) first.*

1. On any Windows computer, open **Rufus**, choose the USB stick and the ISO, and press **Start** (Rufus' defaults:
   GPT, UEFI).
2. Plug the stick into the DJ computer and start it from USB. A Surface: hold **volume down** while pressing power,
   release at the Surface logo. Others: the boot menu key at power-on (often F12, F9 or Esc).
3. If Setup offers it, choose **Previous version of Setup** (its disk screen is clearer). **Custom: install Windows
   only**; to give the whole computer to it, delete every partition on its drive and install to the unallocated space.
4. When Windows asks for an account, create your **administrator** account, for example `Admin`, **with a password**.
   It stays your way in for maintenance; the one line creates the DJ account. Made it without a password? Press
   **Ctrl+Alt+Del › Change a password**, leave *Old password* empty and type a new one twice (the one line won't go on
   while it has none).
5. Signed in as Admin: install the computer maker's drivers if needed, connect to the internet, and run
   **Settings › Windows Update** until nothing is left (restarting as it asks). **Let it finish before the one line**:
   Windows can't turn the appliance features on while it's installing updates, and could restart in the middle (the
   one line waits for a pending restart). This is the last time Windows Update does anything by itself.

## Beside another system (GRUB, Bliss OS, another Windows)

IoT Enterprise installs happily beside what you have, without touching it, if you choose the right space. Your drive
has a small **EFI partition** (every system's start-up files, GRUB's included), and one or more partitions per
system. Windows Setup only adds its own files to the EFI partition; it leaves other systems' folders alone.

**Before you start** (your safety net):

1. **Back up** your data, as above.
2. **Back up the EFI partition** (GRUB's files are there). In your current Windows, **Terminal (Admin)**:

   ```
   mountvol S: /S
   robocopy S:\ E:\ESP-backup /E
   mountvol S: /D
   ```

   (`E:` is a USB stick.) If GRUB ever goes missing, copying that folder back brings it back.
3. Best of all, a whole-drive image to an external drive with a free tool like [Rescuezilla](https://rescuezilla.com):
   whatever happens, restoring it puts everything back exactly.
4. **Make room.** In your current Windows: right-click Start › **Disk Management**.
   - *Keeping your current Windows too:* right-click **C:** › **Shrink Volume** by 80,000–100,000 MB (64 GB is
     enough for Windows, Rekordbox and Wave if your music stays on another partition; 80–100 GB is comfortable).
   - *Replacing your current Windows:* note the size of **C:**; you'll pick that partition in Setup.
5. **If you keep your current Windows and share music between them:**
   - turn **BitLocker / Device encryption** off for the partition with your music (`manage-bde -status` shows it), or
     the other Windows can't read it;
   - turn **Fast Startup** off there: Control Panel › Power Options › *Choose what the power buttons do* › untick
     **Turn on fast startup** (otherwise the other Windows finds the drive half-asleep).

**In Setup** (step 1.3 above): choose **Previous version of Setup**, **Custom**, then:

- *beside your current Windows:* select the **Unallocated space** you made and press **Next**: Windows creates its own
  partition there;
- *replacing your current Windows:* select **only** the partition with your old C:'s size, press **Format**, then
  **Next**.

**Never** delete or format anything else: not the small EFI ("System") partition, not Recovery, not Bliss OS'
partitions, not anything you don't recognise. If anything looks unclear, stop and ask.

**After Windows is installed:** it usually makes itself the first thing the computer starts, so GRUB seems gone. It
isn't: only the order changed.

- **Surface:** hold **volume up** while pressing power › **Boot configuration** › drag **GRUB** (or Bliss) above
  **Windows Boot Manager**.
- **Or in Windows (Terminal (Admin)):** `bcdedit /enum firmware`, find GRUB's entry, then
  `bcdedit /set {fwbootmgr} displayorder {its-identifier} /addfirst`.

GRUB's **Windows** entry starts Windows' boot manager, as before. With two Windows on the drive, Windows' boot manager
then shows a menu: the one line names this one **Rekordbox Wave** and picks it after 3 seconds, so you needn't touch
anything. It also sees the other system and keeps fast startup off on this Windows.

For the quickest start: in GRUB make Windows the default with a 1-second timeout, or put Windows Boot Manager first
in the firmware and reach GRUB from the firmware's boot menu when you want Bliss.

## 2. The one line

Signed in as **Admin**, connected to the internet: right-click **Start › Windows PowerShell (Admin)** (or Terminal
(Admin)) and paste:

```powershell
irm https://github.com/palermostest25/rkbx_wave_den/releases/latest/download/install-iot.ps1 | iex
```

(`irm` downloads the installer from this project's latest release; `iex` runs it. Read it first if you like: it's
[`installer/iot/install-iot.ps1`](../installer/iot/install-iot.ps1).)

A window opens:

1. **This computer:** it checks the Windows edition (IoT Enterprise), x64, the internet, free space, that no Windows
   update waits for a restart, and that your account has a password; and whether another system boots from this
   computer.
2. **The DJ account:** a name (`DJ`) and a password. It's a standard account that signs in by itself.
3. **Your controller:** pick it, for example **DDJ-FLX10**. Its Windows driver comes from inside Rekordbox 7.2.19,
   about 50 Pioneer DJ / AlphaTheta units in all. Not listed? Choose *Another controller*, and your browser opens
   AlphaTheta's downloads to fetch it.
4. **Options:** block the Windows key, hide Windows' logo and sign-in, fast startup (all on, except fast startup
   beside another system).
5. **Install.** In turn, each checked before it runs:
   - **Microsoft WebView2** (Rekordbox's sign-in and streaming pages), signed by Microsoft;
   - **Rekordbox 7.2.19**, AlphaTheta's own installer (about 660 MB, from this project's mirror), checked against its
     SHA-256 and AlphaTheta's signature, installed silently;
   - **your controller's driver**, signed by AlphaTheta / Pioneer: its own installer opens, click through it;
   - **Rekordbox Wave**, for the DJ account (it updates itself there, no administrator needed), checked against
     GitHub's checksum;
   - **automatic sign-in** for the DJ account (the password kept as Windows' encrypted secret, as Microsoft's
     Autologon does);
   - Windows' **appliance features** turned on, and the rest left to finish by itself at the next start.

Press **RESTART NOW** when it's done. The computer finishes setting up as it starts: it may restart once or twice by
itself. Then it starts into Wave.

Something stopped it? It says what in red, and the log is at `C:\ProgramData\RekordboxWave\install-iot.log`. Put it
right and run the line again: it picks up where it left off.

## 3. The first start

Wave starts as the DJ account, with Rekordbox behind it. Rekordbox needs setting up once, as on any new computer.
Press **REKORDBOX** in Wave's toolbar to see it:

- sign in to your Rekordbox account and activate it;
- **Preferences › Audio**: your controller as the audio device (RB SETTINGS opens Preferences inside Wave);
- your library: File › Library › Restore Library from your backup. If your music is on another partition, Rekordbox's
  **Relocate** finds the tracks again; give that partition a fixed letter in Disk Management (as Admin) first;
- sign in to Beatport, Spotify and so on in Rekordbox's browser (BEATPORT in Wave opens it).

Then play a couple of full practice sets on it, sleep and wake included, before trusting it at a gig.

## Using it

- **Sleep:** close the lid or press the power button, or **×** in Wave's top right › **SLEEP**. It wakes into Wave
  in a second or two, decks as you left them.
- **Restart / shut down:** × › **RESTART** or **SHUT DOWN**. Wave won't while a deck is playing; it lets Rekordbox
  close first, so your library is saved.
- **Wave updates:** UPDATE in Wave's toolbar, as everywhere. The new Wave takes over by itself.
- **Rekordbox** stays on the version Wave supports (Wave keeps Rekordbox's own updater away).
- **Alt+F4** opens the same × menu: there's nothing behind Wave to close it to.

## Maintenance

- **A desktop, quickly:** × › **DESKTOP** opens Windows' desktop and taskbar in the DJ session (a file, a driver's
  settings…). Wave stays open; click it in the taskbar to come back. A restart returns to Wave alone.
- **As Admin** (Windows Update, drivers, anything needing an administrator): **Ctrl+Alt+Del › Switch user**, sign in
  as Admin, who has Windows' normal desktop. Or hold **Shift** while the computer starts, until the sign-in screen
  shows, to skip the DJ account's automatic sign-in once.
- **Windows Update:** nothing downloads or installs by itself. Every month or two, as Admin: **Settings › Windows
  Update**, install, restart. Not on a gig day.
- **A problem:** Wave's Settings › Problems › **SEND TO GITHUB**.

## Undo it

As Admin, in an administrator PowerShell:

```powershell
powershell -ExecutionPolicy Bypass -File C:\ProgramData\RekordboxWave\Undo-WaveAppliance.ps1 -User DJ
```

Restart: Windows asks who signs in, and the DJ account gets Windows' normal desktop with Wave as an ordinary app.
Rekordbox, Wave, the accounts and your library are untouched. (Also in the IoT kit download.)

## By hand (without the one line)

The release's **`Rekordbox-Wave-Windows-IoT-Kit.zip`** has the same scripts. Step by step, as Admin:

1. Install the Pioneer driver for your controller and the
   [WebView2 Runtime](https://developer.microsoft.com/microsoft-edge/webview2/) (Evergreen Standalone, x64).
2. **Settings › Accounts › Other users › Add account** › *I don't have this person's sign-in information* › *Add a user
   without a Microsoft account*: `DJ`, with a password, a standard account.
3. Sign in as DJ, install Wave with `Rekordbox-Wave-Setup-Windows-x64.exe`, leaving **Download and install Rekordbox
   7.2.19** ticked (Windows asks for Admin's password once).
4. Back as Admin, in an administrator PowerShell in the kit's folder: first
   `powershell -ExecutionPolicy Bypass -File .\Setup-WaveAppliance.ps1 -User DJ -DryRun` to see what it does, then the
   same without `-DryRun`. Options: `-KeepWindowsKeys`, `-KeepBootScreen`, `-NoFastStartup` (beside another system),
   `-WavePath`. If it asks for a restart, restart and run it again.
5. Automatic sign-in: Microsoft's [Autologon](https://learn.microsoft.com/sysinternals/downloads/autologon) for DJ.
6. Restart.

## Optional, for the careful: a write-protected drive

Windows IoT Enterprise can make the drive read-only (**Unified Write Filter**), so every restart starts from exactly
the same state. It's **not** part of the setup: Rekordbox writes your library, cues, history and settings as you play,
which would be lost at every restart unless those folders are excepted. If you want it anyway, as Admin:

```powershell
Enable-WindowsOptionalFeature -Online -FeatureName Client-UnifiedWriteFilter -All
# after a restart:
uwfmgr volume protect C:
uwfmgr file add-exclusion "C:\Users\DJ\AppData\Roaming\Pioneer"
uwfmgr file add-exclusion "C:\Users\DJ\AppData\Local\Pioneer"
uwfmgr file add-exclusion "C:\Users\DJ\AppData\Roaming\rkbx_wave"
uwfmgr file add-exclusion "C:\Users\DJ\Music"
uwfmgr filter enable
# restart; to update anything later: uwfmgr filter disable, restart, update, uwfmgr filter enable, restart
```

## When something isn't right

| | |
|---|---|
| **The one line says this Windows isn't IoT Enterprise** | Settings › System › About shows the edition. The appliance needs IoT Enterprise (or Enterprise / Education). |
| **It stopped with a message in red** | Put that right (connection, space…) and run the line again. Log: `C:\ProgramData\RekordboxWave\install-iot.log`. |
| **Black screen after start** | Wave didn't start. Ctrl+Alt+Del › Task Manager › Run new task › `explorer.exe` for a desktop; check `C:\ProgramData\RekordboxWave\appliance-boot.log`, and run the line again as Admin. |
| **Windows' sign-in screen shows** | Automatic sign-in isn't set (or the DJ password changed): run the line again as Admin. |
| **GRUB is gone after installing** | Only the start order changed: see [Beside another system](#beside-another-system-grub-bliss-os-another-windows). |
| **No sound / controller not found** | The driver: run the line again and pick your controller, or install it from AlphaTheta's site as Admin. |
| **Beatport or Spotify sign-in page is blank** | WebView2: run the line again (it installs it if missing). |
| **Anything else** | SEND TO GITHUB in Wave's Settings › Problems, and say what happened. |
