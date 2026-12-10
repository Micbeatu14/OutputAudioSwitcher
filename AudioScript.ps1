# ToggleAudio.ps1
# Toggles the default audio output between speakers and headset (all roles).

$configPath = Join-Path $PSScriptRoot "AudioConfig.psd1"
if (-not (Test-Path -LiteralPath $configPath -PathType Leaf)) {
    throw "Missing configuration file: $configPath. Copy AudioConfig.example.psd1 to AudioConfig.psd1 and set your device names."
}

$config = Import-PowerShellDataFile -LiteralPath $configPath
$SpeakerName = [string]$config.SpeakerName
$HeadsetName = [string]$config.HeadsetName

if ([string]::IsNullOrWhiteSpace($SpeakerName) -or [string]::IsNullOrWhiteSpace($HeadsetName)) {
    throw "AudioConfig.psd1 must define non-empty SpeakerName and HeadsetName values."
}

# Load the helper only once per PowerShell session
if (-not ("AudioSwitcher" -as [type])) {
    Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;

[ComImport, Guid("F8679F50-850A-41CF-9C72-430F290290C8"),
 InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IPolicyConfig {
    [PreserveSig] int GetMixFormat(IntPtr a, IntPtr b);
    [PreserveSig] int GetDeviceFormat(IntPtr a, int b, IntPtr c);
    [PreserveSig] int ResetDeviceFormat(IntPtr a);
    [PreserveSig] int SetDeviceFormat(IntPtr a, IntPtr b, IntPtr c);
    [PreserveSig] int GetProcessingPeriod(IntPtr a, int b, IntPtr c, IntPtr d);
    [PreserveSig] int SetProcessingPeriod(IntPtr a, IntPtr b);
    [PreserveSig] int GetShareMode(IntPtr a, IntPtr b);
    [PreserveSig] int SetShareMode(IntPtr a, IntPtr b);
    [PreserveSig] int GetPropertyValue(IntPtr a, IntPtr b, IntPtr c);
    [PreserveSig] int SetPropertyValue(IntPtr a, IntPtr b, IntPtr c);
    [PreserveSig] int SetDefaultEndpoint([MarshalAs(UnmanagedType.LPWStr)] string id, int role);
    [PreserveSig] int SetEndpointVisibility(IntPtr a, int b);
}

[ComImport, Guid("870af99c-171d-4f9e-af0d-e63df40c2bc9")]
class PolicyConfigClient { }

public static class AudioSwitcher {
    public static void SetDefault(string id) {
        var pc = (IPolicyConfig)new PolicyConfigClient();
        for (int role = 0; role < 3; role++) pc.SetDefaultEndpoint(id, role);
    }
}
"@
}

# Find active playback devices from the registry
$base = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\MMDevices\Audio\Render"
$devices = Get-ChildItem $base | ForEach-Object {
    $state = (Get-ItemProperty $_.PSPath).DeviceState
    $props = Get-ItemProperty "$($_.PSPath)\Properties"
    [pscustomobject]@{
        Id    = "{0.0.0.00000000}." + $_.PSChildName
        Name  = $props.'{a45c254e-df1c-4efd-8020-67d146a850e0},2'
        State = $state
    }
} | Where-Object { $_.State -eq 1 }

$speaker = $devices | Where-Object { $_.Name -like "*$SpeakerName*" } | Select-Object -First 1
$headset = $devices | Where-Object { $_.Name -like "*$HeadsetName*" } | Select-Object -First 1

# Remember the last choice in a small state file
$stateFile = Join-Path $env:TEMP "audio_toggle_state.txt"
$last = if (Test-Path $stateFile) { (Get-Content $stateFile).Trim() } else { "speaker" }

if ($last -eq "speaker" -and $headset) {
    [AudioSwitcher]::SetDefault($headset.Id)
    Set-Content $stateFile "headset"
} elseif ($speaker) {
    [AudioSwitcher]::SetDefault($speaker.Id)
    Set-Content $stateFile "speaker"
}