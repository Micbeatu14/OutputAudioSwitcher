# Output Audio Switcher

A PowerShell script that switches Windows sound between two devices, such as speakers and a headset. Run it once to switch, and again to switch back.

**Built:** December 2026

## Set it up

You need Windows 10 or 11. PowerShell is already included.

1. Download this repository and keep the files in one folder.
2. Copy `AudioConfig.example.psd1` and name the copy `AudioConfig.psd1`.
3. Open **Settings > System > Sound** and find the names of your two output devices.
4. Put the names in `AudioConfig.psd1`:

```powershell
@{
    SpeakerName = "Speakers"
    HeadsetName = "Headphones"
}
```

Use only the part of the name before any brackets. For `Speakers (Realtek(R) Audio)`, enter `Speakers`. If two devices have the same name, rename one in Windows first.

## Use it

Open PowerShell in the folder and run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\AudioScript.ps1
```

### Switch with a keyboard shortcut

1. Right-click the desktop and choose **New > Shortcut**.
2. Enter this, with the path to your own folder:

   ```
   powershell -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "C:\path\to\AudioScript.ps1"
   ```

3. Right-click the new shortcut, choose **Properties**, click **Shortcut key** and press the keys you want, such as Ctrl + Alt + A.

## How it works

- Reads the list of active output devices from the Windows registry and finds the two in your config file.
- Sets the default device through `IPolicyConfig`, a Windows audio interface, using a small C# helper inside the script. It changes the default for normal sound, media and calls.
- Saves the last choice in a small file in your temp folder, so it knows which device comes next.

## Good to know

- If you change the device in Windows yourself, the script doesn't notice, so you may need to run it twice.
- Both devices need to be connected. If one is missing, the script uses the other or does nothing.
- Microsoft doesn't document `IPolicyConfig`, so a future Windows update could stop the script from working.
