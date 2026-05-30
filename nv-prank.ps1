#Requires -Version 5.1
<#
.SYNOPSIS
    NV - Harmless "rickroll-style" prank, built as a SECURITY AWARENESS demo.

.DESCRIPTION
    Clears the screen, paints a green braille "hacker screen" (loaded from a .txt
    next to this script), optionally plays a track, waits for Esc, then drops a
    "this was a drill" reveal pointing at the gaps it demonstrates (README.md).

    100% harmless: it only prints text, plays audio, and shows a message. No
    persistence, no data access, no AV/EDR evasion. With -SoundUrl empty it makes
    no network calls and loads no assemblies at all.

.PARAMETER ArtFile
    The art to paint. Defaults to char_star.txt beside this script.

.PARAMETER SoundUrl
    MP3 URL (GitHub raw or a Release asset). Empty = silent.

.PARAMETER HoldSeconds
    0 = hold until Esc. >0 = auto-advance to the reveal after N seconds (Esc still works).

.NOTES
    AUTHORIZED USE ONLY - run only against people/machines in scope for your
    security-awareness testing (your team, with manager sign-off).
    Press ESC at any time.

.EXAMPLE
    .\nv-prank.ps1
    .\nv-prank.ps1 -ArtFile .\char_.txt
    .\nv-prank.ps1 -SoundUrl 'https://raw.githubusercontent.com/NVainer/NV/main/media/track.mp3'
#>
[CmdletBinding()]
param(
    [string]$ArtFile     = (Join-Path $PSScriptRoot 'char_star.txt'),
    [string]$SoundUrl    = '',
    [int]$HoldSeconds    = 0
)

[Console]::OutputEncoding = [Text.Encoding]::UTF8

function Show-Art {
    param([string]$Path)
    if (-not (Test-Path $Path)) { Write-Warning "Art file not found: $Path"; return }
    Clear-Host
    Write-Host (Get-Content -Raw -Encoding UTF8 $Path) -ForegroundColor Cyan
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
    Write-Host "     - ran straight past the default Execution Policy"  -ForegroundColor Yellow
    Write-Host "     - could have done anything you can"                -ForegroundColor Yellow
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
    Show-Art   -Path $ArtFile
    $player = Start-Sound -Url $SoundUrl
    Wait-ForExit -Seconds $HoldSeconds
}
finally {
    if ($player) { $player.Stop(); $player.Close() }
    Show-Reveal
}
