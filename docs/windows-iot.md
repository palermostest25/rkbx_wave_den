# Rekordbox Wave as an appliance: Windows 11 IoT Enterprise

This is an **optional** extra. Rekordbox Wave on ordinary Windows 10/11 and on macOS is, and stays, the main way to
run it: see the [README](../README.md). This guide is for a computer given over to DJing alone, that switches on
straight into Wave the way a CDJ does:

- no Windows desktop, taskbar, Start menu or sign-in screen: power on, and Wave fills the screen;
- no Windows logo or spinner while it starts;
- the Windows key and its shortcuts do nothing on the DJ account;
- no notifications over Wave, and no Windows updates or restarts unless you choose them;
- the lid and the power button put it to sleep, and it wakes into Wave in a second or two;
- if Wave ever crashes, Windows starts it again.

It uses **Windows 11 IoT Enterprise LTSC 2024**, the Windows made for single-purpose machines. Its lockdown features
(Shell Launcher, Keyboard Filter, unbranded boot) aren't in Windows Home or Pro. Being LTSC, it gets security fixes
for years and never the twice-yearly Windows feature updates.

> **Back up first.** This is a fresh Windows install: everything on the computer's drive is erased. Copy off your
> music, and export your Rekordbox library (Rekordbox: File › Library › Backup Library) to an external drive.

---

## What you need

| | |
|---|---|
| **Windows 11 IoT Enterprise LTSC 2024** | A licence (product key), and its installation ISO, x64, **not** an "N" edition (N lacks the media codecs Rekordbox plays music with). It's sold through Microsoft's authorised embedded distributors and their resellers; buy from one, as keys sold cheaply elsewhere are often not genuine. To try everything before buying, Microsoft's **Evaluation Center** offers a free 90-day evaluation of Windows 11 IoT Enterprise LTSC. |
| **A USB stick** | 8 GB or more, to install Windows from (it is erased). |
| **Rufus** | [rufus.ie](https://rufus.ie): writes the ISO to the USB stick (on any Windows computer). |
| **Your computer's drivers** | From its maker. For a Surface: Microsoft's *Surface drivers and firmware* download for your exact model (an `.msi`). |
| **Pioneer DJ's driver** for your controller | [pioneerdj.com](https://www.pioneerdj.com) › Support › Software & firmware updates › your controller (e.g. DDJ-FLX10) › Windows driver. |
| **Microsoft Edge WebView2 Runtime** | [developer.microsoft.com/microsoft-edge/webview2](https://developer.microsoft.com/microsoft-edge/webview2/) › Evergreen Standalone Installer, x64. LTSC leaves it out; Rekordbox uses it for its sign-in and streaming pages. |
| **Autologon** | Microsoft's free Sysinternals tool: [learn.microsoft.com/sysinternals/downloads/autologon](https://learn.microsoft.com/sysinternals/downloads/autologon). It signs the DJ account in by itself, keeping its password encrypted. |
| **Wave's IoT kit** | `Rekordbox-Wave-Windows-IoT-Kit.zip` from the [latest release](https://github.com/palermostest25/rkbx_wave_den/releases/latest) (beside the usual Windows and macOS downloads). |

Download the drivers, WebView2, Autologon and the IoT kit onto the USB stick (in a folder) or a second stick
**before** you start: a freshly installed Windows may have no Wi-Fi driver yet.

---

## 1. Install Windows 11 IoT Enterprise LTSC

1. On any Windows computer, open **Rufus**, choose the USB stick and the ISO, and press **Start** (keep Rufus'
   defaults: GPT, UEFI). Rufus may offer to remove Windows' requirements or skip the online account: you can leave
   those unticked.
2. Plug the stick into the DJ computer and start it from USB. A Surface: hold **volume down** while pressing power,
   release when the Surface logo shows. Others: the boot menu key (often F12, F9 or Esc) at power-on.
3. Install Windows: **Custom: install Windows only**, delete every partition on the computer's drive, and install
   to the unallocated space. Enter the product key when asked (the evaluation needs none).
4. When Windows asks for an account, create the **administrator** account, for example `Admin`, **with a password**.
   This is the account for maintenance; the DJ account comes next.

## 2. Drivers, updates and runtimes (as Admin)

Signed in as **Admin**, on the normal desktop:

1. Run the computer maker's driver package (the Surface `.msi`), then restart.
2. Connect to the internet. **Settings › Windows Update › Check for updates**: install everything, restart, and
   repeat until nothing is left (this is the last time Windows Update does anything by itself).
3. Install the **Pioneer DJ driver** for your controller, and the **WebView2 Runtime**.
4. **Settings › System › Power**: check the screen and sleep times suit you (Wave keeps the screen on while it runs).

## 3. The DJ account

1. **Settings › Accounts › Other users › Add account › I don't have this person's sign-in information › Add a user
   without a Microsoft account**. Name it `DJ` and **give it a password** (Autologon needs one). It stays a
   **standard** account: the Keyboard Filter applies to standard accounts only, and Admin stays your way in for
   maintenance.
2. Sign out, and sign in as **DJ**.
3. Install **Rekordbox Wave** with `Rekordbox-Wave-Setup-Windows-x64.exe` from the release. As DJ, it installs for
   DJ (in DJ's own Programs folder), so Wave can update itself later without asking an administrator. Leave
   **Download and install Rekordbox 7.2.19** ticked: it installs the Rekordbox version Wave supports (Windows asks
   for Admin's password, once). Wave can also do it later from its Settings › Rekordbox.
4. Open Wave, and open Rekordbox through it (REKORDBOX in the toolbar). Set Rekordbox up as you always do:
   - sign in to your Rekordbox account and activate it;
   - **Preferences › Audio**: your controller as the audio device;
   - import your library (File › Library › Restore Library, from your backup) and check your music drive's letter;
   - sign in to Beatport, Spotify and so on in Rekordbox's browser (BEATPORT in Wave opens it).
5. In Wave, check what matters to you works: CONNECT, BROWSE, BEATPORT, loading, the decks. This is how it'll be.

## 4. Make it an appliance (as Admin)

1. Sign out of DJ and sign in as **Admin**.
2. Unzip `Rekordbox-Wave-Windows-IoT-Kit.zip` into a folder, for example `C:\WaveKit`.
3. Right-click **Start › Terminal (Admin)** (or Windows PowerShell, *Run as administrator*) and go to the folder:

   ```powershell
   cd C:\WaveKit
   ```

4. See what it will do first (nothing changes):

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\Setup-WaveAppliance.ps1 -User DJ -DryRun
   ```

5. Then do it:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\Setup-WaveAppliance.ps1 -User DJ
   ```

   If it says Windows needs a restart to finish turning features on: restart, sign in as Admin, and run the same
   line again (it picks up where it left off).

   Options: `-KeepWindowsKeys` leaves the Windows key working; `-KeepBootScreen` leaves Windows' boot logo;
   `-WavePath "C:\…\Rekordbox Wave.exe"` if Wave is somewhere else.

6. Run **Autologon** (`Autologon64.exe`): Username `DJ`, Domain as shown, DJ's password, **Enable**.
7. Restart. The computer starts straight into Rekordbox Wave, and Wave starts Rekordbox behind it.

## Using it

- **Sleep:** close the lid or press the power button, or × in Wave's top right › **SLEEP**. Opening the lid brings
  Wave back in a second or two, decks as you left them.
- **Restart / shut down:** × › **RESTART** or **SHUT DOWN**. Wave won't while a deck is playing; it asks Rekordbox
  to close first, so the library is saved.
- **Wave updates:** UPDATE in Wave's toolbar, as everywhere: the new Wave takes over by itself.
- **Rekordbox** stays on the version Wave supports (Wave keeps Rekordbox's own updater away).
- **Alt+F4** on Wave opens the same × menu: there's nothing behind Wave to close it to.

## Maintenance

- **A desktop, quickly:** × › **DESKTOP** opens Windows' desktop and taskbar in the DJ session (for a file, a
  driver's settings…). Wave stays open; click it in the taskbar to come back. A restart returns to appliance mode.
- **As Admin** (Windows Update, installing drivers, anything needing an administrator): press **Ctrl+Alt+Del ›
  Switch user**, and sign in as Admin, who gets Windows' normal desktop. Or hold **Shift** while the computer starts
  until the sign-in screen shows, to skip DJ's automatic sign-in once.
- **Windows Update:** nothing downloads or installs by itself. Every month or two, as Admin: **Settings › Windows
  Update › Check for updates**, install, restart. Not on a gig day.
- **Sending a problem:** Settings › Problems › **SEND TO GITHUB** in Wave, as everywhere.

## Undo it

As Admin, in an administrator terminal in the kit's folder:

```powershell
powershell -ExecutionPolicy Bypass -File .\Undo-WaveAppliance.ps1 -User DJ
```

Then in Autologon press **Disable**, and restart: DJ signs in to Windows' normal desktop, Wave is an ordinary app
again. Nothing of Rekordbox, Wave or your library is touched.

## Optional, for the careful: a write-protected drive

Windows IoT Enterprise can make the drive read-only (**Unified Write Filter**), so every restart starts from exactly
the same state, whatever happened. It's **not** part of the kit, because Rekordbox writes your library, cues, history
and settings as you play: they'd be lost at every restart unless those folders are excepted. If you want it anyway,
as Admin:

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

Your music on a separate drive or partition isn't affected. Check after a test set that cues and history were kept.

## When something isn't right

| | |
|---|---|
| **Black screen after start** | Wave didn't start. Ctrl+Alt+Del › Task Manager › Run new task › `explorer.exe` for a desktop, then check Wave is installed for DJ; run the setup again as Admin. |
| **Windows' sign-in screen shows** | Autologon isn't set (or DJ's password changed): run Autologon again as Admin. |
| **The setup says the feature doesn't exist** | This isn't Windows IoT Enterprise (Settings › System › About shows the edition). |
| **Wave says Rekordbox isn't installed** | Install it through Wave's Rekordbox page as DJ (Admin's password when Windows asks). |
| **No sound / controller not found** | The Pioneer driver: install it as Admin, restart. |
| **Beatport or Spotify sign-in page is blank** | Install the WebView2 Runtime as Admin. |
| **Anything else** | SEND TO GITHUB in Wave's Settings › Problems, and say what happened. |
