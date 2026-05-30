#Requires -Version 5.1
<#
.SYNOPSIS
    NV - Harmless "rickroll-style" prank, built as a SECURITY AWARENESS demo.

.DESCRIPTION
    Pulls the braille "hacker screen" from the repo's media/ folder over the web at
    runtime (a remote-staging pattern: tiny script, remote payload), paints it cyan,
    optionally plays a track, waits for Esc, then drops a "this was a drill" reveal
    pointing at the gaps it demonstrates (README.md).

    Harmless: it only fetches text, prints it, plays audio, and shows a message.

.PARAMETER SoundUrl
    MP3 URL. Empty = silent.

.PARAMETER HoldSeconds
    0 = hold until Esc. >0 = auto-advance to the reveal after N seconds (Esc still works).

.NOTES
    AUTHORIZED USE ONLY - in scope for your security-awareness testing only.
    Press ESC at any time.

    The art is fetched from raw.githubusercontent.com, which serves anonymously ONLY
    for PUBLIC repos. While NVainer/NV is private, the fetch fails and the script
    falls back to the local media\ copy.
#>
[CmdletBinding()]
param(
    [string]$SoundUrl = '',
    [int]$HoldSeconds = 0
)

[Console]::OutputEncoding = [Text.Encoding]::UTF8

# --- art source -------------------------------------------------------------
$ArtName  = 'char_.txt'                                                         # or 'char_star.txt'
$ArtUrl   = "https://raw.githubusercontent.com/NVainer/NV/main/media/$ArtName"  # RAW url (not the github.com/tree page)
$ArtLocal = Join-Path $PSScriptRoot "media\$ArtName"                            # fallback if the fetch fails

function Get-Art {
    param([string]$Url, [string]$LocalPath)
    # 1) pull it from GitHub (remote staging)
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $bytes = (New-Object System.Net.WebClient).DownloadData($Url)
        return ([Text.Encoding]::UTF8.GetString($bytes)).TrimStart([char]0xFEFF)
    }
    catch {
        Write-Warning "Remote fetch failed ($($_.Exception.Message)). Trying local media\ ..."
    }
    # 2) fall back to the local copy in media\
    if (Test-Path $LocalPath) {
        return (Get-Content -Raw -Encoding UTF8 $LocalPath).TrimStart([char]0xFEFF)
    }
    Write-Warning "No art available (remote failed and '$LocalPath' not found)."
    return $null
}

function Start-Sound {
    param([string]$Url)
    if (-not $Url) { return $null }
    try {
        Add-Type -AssemblyName PresentationCore -ErrorAction Stop
        $p = New-Object System.Windows.Media.MediaPlayer
        $p.Open([Uri]$Url); $p.Volume = 1.0; $p.Play()
        return $p
    }
    catch { Write-Warning "Sound failed ($($_.Exception.Message)) - continuing silent."; return $null }
}

function Wait-ForExit {
    param([int]$Seconds)
    $deadline = if ($Seconds -gt 0) { (Get-Date).AddSeconds($Seconds) } else { $null }
    while ($true) {
        if ([Console]::KeyAvailable -and ([Console]::ReadKey($true)).Key -eq 'Escape') { break }
        if ($deadline -and (Get-Date) -ge $deadline) { break }
        Start-Sleep -Milliseconds 100
    }
}

function Show-Reveal {
    Clear-Host
    Write-Host ""
    Write-Host "   ***  SECURITY AWARENESS DRILL  ***" -ForegroundColor Red
    Write-Host ""
    Write-Host "   You just ran an untrusted PowerShell script. It:" -ForegroundColor Yellow
    Write-Host "     - executed with YOUR account's privileges"        -ForegroundColor Yellow
    Write-Host "     - pulled its payload from a remote server"         -ForegroundColor Yellow
    Write-Host "     - ran straight past the default Execution Policy"  -ForegroundColor Yellow
    Write-Host ""
    Write-Host "   This time it was a harmless prank. A real" -ForegroundColor Gray
    Write-Host "   attacker's payload would not be." -ForegroundColor Gray
    Write-Host ""
    Write-Host "   See README.md for the gaps this shows and the fixes." -ForegroundColor DarkGray
    Write-Host ""
}

# --- main -------------------------------------------------------------------
$player = $null
try {
    $art = Get-Art -Url $ArtUrl -LocalPath $ArtLocal
    if ($art) { Clear-Host; Write-Host $art -ForegroundColor Cyan }
    $player = Start-Sound -Url $SoundUrl
    Wait-ForExit -Seconds $HoldSeconds
}
finally {
    if ($player) { $player.Stop(); $player.Close() }
    Show-Reveal
}
