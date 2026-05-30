#Requires -Version 5.1
<#
.SYNOPSIS
    Builds the green "hacker screen" for the prank: a braille rendering of an image
    with the handle (rendered as braille too, so any Unicode glyph like the star
    works), saved to art.txt (UTF-8).

.DESCRIPTION
    Run this on a machine that has chafa on PATH. Uses .NET System.Drawing to draw
    the handle text to an image (so glyphs figlet can't enlarge - e.g. the Star of
    David - come through), then braille-izes it with chafa. The output art.txt is
    plain text; the prank just prints it, so the target machine needs no tools.

.EXAMPLE
    .\make-art.ps1 -Image '.\john_weak1.png' -Handle 'bl4ck✡russ1an'
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Image,
    [string]$Handle          = 'bl4ck✡russ1an',
    [string]$OutFile         = (Join-Path $PSScriptRoot 'art.txt'),
    [int]   $ImageSize       = 65,
    [int]   $HandleWidth     = 110,
    [int]   $HandleHeight    = 14,
    [string]$HandleFont      = 'Segoe UI Symbol',   # has dingbats/symbols like ✡
    [int]   $HandlePointSize = 64
)

# Must be UTF-8 BEFORE capturing chafa, or the braille bytes get mis-decoded.
[Console]::OutputEncoding = [Text.Encoding]::UTF8

function ConvertTo-Braille {
    param([string]$ImagePath, [int]$W, [int]$H)
    chafa --format symbols --symbols braille --colors none --size "$($W)x$H" $ImagePath | Out-String
}

function New-TextPng {
    param([string]$Text, [string]$FontName, [int]$PointSize, [string]$PngPath)
    Add-Type -AssemblyName System.Drawing
    $font  = New-Object System.Drawing.Font($FontName, $PointSize, [System.Drawing.FontStyle]::Bold)
    $probe = [System.Drawing.Graphics]::FromImage((New-Object System.Drawing.Bitmap 1, 1))
    $sz    = $probe.MeasureString($Text, $font)
    $bmp   = New-Object System.Drawing.Bitmap ([int]$sz.Width + 20), ([int]$sz.Height + 20)
    $g     = [System.Drawing.Graphics]::FromImage($bmp)
    $g.Clear([System.Drawing.Color]::Black)
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAlias
    $g.DrawString($Text, $font, [System.Drawing.Brushes]::White, 10, 10)
    $g.Dispose(); $bmp.Save($PngPath); $bmp.Dispose()
}

if (-not (Test-Path $Image)) { throw "Image not found: $Image" }

Write-Host "Rendering face -> braille ..." -ForegroundColor Cyan
$face = ConvertTo-Braille -ImagePath $Image -W $ImageSize -H $ImageSize

Write-Host "Rendering handle '$Handle' -> braille ..." -ForegroundColor Cyan
$handlePng = Join-Path $env:TEMP 'nv_handle.png'
New-TextPng -Text $Handle -FontName $HandleFont -PointSize $HandlePointSize -PngPath $handlePng
$banner = ConvertTo-Braille -ImagePath $handlePng -W $HandleWidth -H $HandleHeight
Remove-Item $handlePng -ErrorAction SilentlyContinue

# face, blank line, handle
$art = $face.TrimEnd("`r", "`n") + "`r`n`r`n" + $banner.Trim("`r", "`n") + "`r`n"

Set-Content -Path $OutFile -Value $art -Encoding UTF8
Write-Host "Wrote $OutFile ($([Math]::Round((Get-Item $OutFile).Length/1KB,1)) KB)" -ForegroundColor Green

Write-Host "`nPreview:`n" -ForegroundColor Yellow
Write-Host $art -ForegroundColor DarkGreen
