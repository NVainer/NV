# NV — Security Awareness Prank (authorized use only)

A deliberately harmless "rickroll-style" **terminal** prank, built to show colleagues
how easily an untrusted script runs — and then to **close the gaps** it exposes.

> ⚠️ **Authorized use only.** Run only against people/machines in scope for your
> security-awareness testing (your team, with manager / IT sign-off).

## What it does

1. Sets the console to UTF-8.
2. **Pulls a green braille "hacker screen" from the repo's `media/` folder over the
   web** (a remote-staging pattern) — falls back to the local `media\` copy if the
   fetch fails.
3. Paints it **cyan**; optionally plays a track (`-SoundUrl`).
4. Waits — **Esc** to bail (or auto-advance with `-HoldSeconds N`).
5. Flips to a red **SECURITY AWARENESS DRILL** reveal.

Harmless: it only fetches text, prints it, plays audio, and shows a message. No
persistence, no data access, no AV/EDR evasion.

## Files

| File | Purpose |
|------|---------|
| `nv-prank.ps1` | The prank. Pulls art from `media/`, paints cyan, then the reveal. |
| `media/char_.txt` | Screen: face + `bl4ck_russ1an` — **default**. |
| `media/char_star.txt` | Screen: face + `bl4ck✡russ1an`. |

## Run

```powershell
cd C:\Git_Project\NV
.\nv-prank.ps1

# the way a "victim" runs it (also demonstrates the execution-policy bypass):
powershell -ExecutionPolicy Bypass -File .\nv-prank.ps1

# with sound:
.\nv-prank.ps1 -SoundUrl 'https://example.com/track.mp3'
```

Switch screen by editing `$ArtName` in `nv-prank.ps1` (`char_.txt` ↔ `char_star.txt`).

## Hosting note

The art is fetched from
`https://raw.githubusercontent.com/NVainer/NV/main/media/<file>`, which serves
anonymously **only for PUBLIC repos**. While the repo is private the remote fetch
fails and the script uses the local `media\` copy. To use the remote pull, make the
repo public (or switch the fetch to a GitHub token header).

## How the art was made (build-time only — not needed to run)

The `.txt` screens are prebuilt. To regenerate, on a machine with
[`chafa`](https://hpjansson.org/chafa/) (`scoop install chafa`):

```powershell
[Console]::OutputEncoding = [Text.Encoding]::UTF8

# 1) face image -> braille
chafa --format symbols --symbols braille --colors none --size 65x65 .\john_weak1.png > face.txt

# 2) handle text (any Unicode glyph) -> image (System.Drawing) -> braille
Add-Type -AssemblyName System.Drawing
$text = 'bl4ck_russ1an'
$font = New-Object System.Drawing.Font('Segoe UI Symbol', 64, [System.Drawing.FontStyle]::Bold)
$probe = [System.Drawing.Graphics]::FromImage((New-Object System.Drawing.Bitmap 1,1))
$sz = $probe.MeasureString($text, $font)
$bmp = New-Object System.Drawing.Bitmap ([int]$sz.Width + 20), ([int]$sz.Height + 20)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.Clear([System.Drawing.Color]::Black)
$g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAlias
$g.DrawString($text, $font, [System.Drawing.Brushes]::White, 10, 10)
$g.Dispose(); $bmp.Save("$env:TEMP\handle.png"); $bmp.Dispose()
chafa --format symbols --symbols braille --colors none --size 110x14 "$env:TEMP\handle.png" > handle.png.txt
```

Then paste face + handle into one `.txt`, fix padding, save **UTF-8**. (Color isn't
stored — the prank applies cyan at print time via `Write-Host -ForegroundColor`.)

## The gaps this demonstrates → and how to fix them

1. **Users run untrusted scripts** — double-clicking a `.ps1`, pasting an
   `iex (irm http://…)` one-liner.
   - *Fix:* awareness training (this drill); remove local-admin rights.
2. **Execution Policy is not a security boundary** — `-ExecutionPolicy Bypass`
   walks right past it.
   - *Fix:* **AllSigned** + code signing, **Constrained Language Mode**,
     **AppLocker / WDAC**.
3. **Remote staging** — the script is tiny and innocent-looking, then pulls its real
   payload from the internet at runtime.
   - *Fix:* **network egress monitoring / proxy allow-listing**, **AMSI**, Defender
     **ASR** ("block obfuscated scripts"), alert on PowerShell making web requests.
4. **No code signing required** — anonymous scripts run freely.
   - *Fix:* require Authenticode signatures (`Set-ExecutionPolicy AllSigned`), **WDAC**.
5. **Runs with full user privileges** — a real payload could do anything you can.
   - *Fix:* least privilege / no local admin, **EDR**, Defender **ASR** rules.

## Dependencies — all built into Windows

- Windows PowerShell 5.1 (or PowerShell 7)
- conhost / Windows Terminal
- .NET `System.Console` + PowerShell cmdlets
- A console font with braille glyphs — Cascadia (Windows Terminal default) has them;
  Consolas relies on **Segoe UI Symbol** fallback, which is present on all Windows
- Network — only for the remote art pull and `-SoundUrl`
- **Sound only:** WPF `PresentationCore` (`MediaPlayer`) + Windows media codecs

## Cleanup

The prank writes nothing to disk. To remove it: `Remove-Item .\nv-prank.ps1`.
