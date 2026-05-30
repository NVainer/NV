# NV — Security Awareness Prank (authorized use only)

A deliberately harmless "rickroll-style" PowerShell prank, built to show colleagues
how easily an untrusted script runs — and then to **close the gaps** it exposes.

> ⚠️ **Authorized use only.** Run this against your own machines and against people
> who are in scope for security-awareness testing (your team, with manager / IT
> sign-off). It is harmless, but consent and scope still matter.

## What it does

1. (If needed) relaunches itself in an STA PowerShell window.
2. **Streams a video+sound straight from a GitHub URL** — the script hands the URL
   to the Windows media engine and never writes the payload to disk itself.
3. Plays it **fullscreen with sound** (press **Esc** to bail at any time).
4. Shows a "gotcha — this was a drill" message box pointing here.

No persistence. No data access. No AV/EDR evasion. It only plays media and shows a
message.

## Files

| File | Purpose |
|------|---------|
| `nv-prank.ps1` | The prank / demo payload. Streams media from `-MediaUrl`. |
| `media/` | Drop your clip here (e.g. `prank.mp4`) and push it to GitHub. |

## Setup

```powershell
cd C:\Git_Project\NV

# 1. Put a short, harmless clip in media\ (MP4 = H.264 video + AAC audio recommended)
#    e.g. media\prank.mp4

# 2. Publish it so it is reachable by URL
git add media/prank.mp4
git commit -m "Add prank media"
git push

# 3. Run it the way a "victim" would
powershell.exe -ExecutionPolicy Bypass -File .\nv-prank.ps1
#    (or point at any URL:)
.\nv-prank.ps1 -MediaUrl https://raw.githubusercontent.com/NVainer/NV/main/media/prank.mp4
```

The default URL is `https://raw.githubusercontent.com/NVainer/NV/main/media/prank.mp4`.
If your file lives elsewhere, pass `-MediaUrl`.

## Hosting notes (important)

- **The repo must be PUBLIC.** `raw.githubusercontent.com` serves anonymously only
  for public repos. For a private repo, anonymous streaming fails.
- **raw vs. Releases.** `raw.githubusercontent.com` is fine for short clips. If
  playback stutters or won't start, upload the clip as a **Release asset** instead —
  those are served from a CDN with proper `Content-Type` and byte-range support,
  which the media engine prefers:
  `https://github.com/NVainer/NV/releases/download/<tag>/prank.mp4`
- **Size.** Keep the clip small (a few seconds / a few MB). GitHub's per-file limit
  is 100 MB, and raw has rate limits + ~5 min caching.

## The gaps this demonstrates → and how to fix them

1. **Users run untrusted scripts** — double-clicking a `.ps1`, or pasting an
   `iex (irm http://…)` one-liner.
   - *Fix:* awareness training (this drill); remove local-admin rights.

2. **Execution Policy is not a security boundary** — `-ExecutionPolicy Bypass`
   walks right past it (this script does exactly that).
   - *Fix:* treat it as a guardrail, not a control. Use **AllSigned** + code signing,
     **Constrained Language Mode**, and **AppLocker / WDAC** for real enforcement.

3. **Remote staging / fileless** — the script is tiny and innocent-looking, then
   pulls its real payload from the internet at runtime and never lands it on disk.
   - *Fix:* **network egress monitoring / proxy allow-listing**; **AMSI** (scans the
     content in memory); Defender **ASR** "Block execution of potentially obfuscated
     scripts"; alert on PowerShell making outbound web requests.

4. **No code signing is required** — anonymous scripts run freely.
   - *Fix:* require Authenticode signatures (`Set-ExecutionPolicy AllSigned`) and
     **WDAC** script enforcement.

5. **It runs with your full privileges** — a real payload could do anything you can.
   - *Fix:* least privilege / no local admin, **EDR**, and Defender **ASR** rules
     (e.g. "Block process creations originating from PSExec and WMI").

## Dependencies

Everything below ships with Windows — **no third-party packages or modules needed.**

- Windows 10 / 11 (or Server 2016+)
- Windows PowerShell 5.1 (preinstalled; STA console). PowerShell 7 also works — the
  script self-relaunches into an STA thread.
- WPF assemblies `PresentationCore`, `PresentationFramework`, `WindowsBase` (.NET
  Framework desktop runtime — preinstalled).
- Media codecs: WPF `MediaElement` uses Windows Media Player / Media Foundation,
  present by default on standard Win 10/11. On **N / KN** editions or **Server Core**
  you need the **Media Feature Pack** for MP4 (H.264 / AAC).
- **Network access** to the media URL, and a **publicly readable** host (public repo
  / Release asset).
- A media file: a short **MP4 (H.264 + AAC)** is ideal; `.wav` / `.mp3` also play
  (audio-only, black screen).

**Optional, only to demo the FIXES**
- A code-signing cert (self-signed `New-SelfSignedCertificate` is fine) to show
  `AllSigned` + `Set-AuthenticodeSignature`.
- AppLocker (Windows Enterprise) or WDAC for script control.
- Microsoft Defender ASR rules / EDR for the detection side.
- Sysmon + PowerShell Script Block Logging to show the telemetry.

## Cleanup

The script writes nothing to disk while running. To remove the demo entirely:

```powershell
Remove-Item .\nv-prank.ps1 -ErrorAction SilentlyContinue
```
