[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$AddOnsPath = 'D:\Games\WOW\World of Warcraft\_forever_\Interface\AddOns'
)

$ErrorActionPreference = 'Stop'
$source = Join-Path $PSScriptRoot 'HunterWatch'
$toc = Join-Path $source 'HunterWatch.toc'
if (-not (Test-Path -LiteralPath $toc -PathType Leaf)) {
    throw "HunterWatch.toc was not found in '$source'."
}
if (-not (Test-Path -LiteralPath $AddOnsPath -PathType Container)) {
    throw "AddOns directory was not found at '$AddOnsPath'. Set -AddOnsPath to your WoW AddOns directory."
}

$destination = Join-Path (Resolve-Path -LiteralPath $AddOnsPath).Path 'HunterWatch'
$copied = 0
foreach ($file in Get-ChildItem -LiteralPath $source -File -Recurse) {
    $relativePath = $file.FullName.Substring($source.Length + 1)
    $target = Join-Path $destination $relativePath
    if ((Test-Path -LiteralPath $target -PathType Leaf) -and
        (Get-FileHash -LiteralPath $file.FullName).Hash -eq (Get-FileHash -LiteralPath $target).Hash) {
        continue
    }

    if ($PSCmdlet.ShouldProcess($target, 'Copy HunterWatch file')) {
        $parent = Split-Path -Parent $target
        [void][System.IO.Directory]::CreateDirectory($parent)
        Copy-Item -LiteralPath $file.FullName -Destination $target -Force
        Write-Host "Copied $relativePath"
        $copied++
    }
}

$version = (Select-String -LiteralPath $toc -Pattern '^## Version:\s*(.+)$').Matches[0].Groups[1].Value
if (-not $WhatIfPreference) {
    Write-Host "HunterWatch ${version}: $copied file(s) copied."
}
