[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$AddOnsPath = 'D:\Games\WOW\World of Warcraft\_forever_\Interface\AddOns'
)

$ErrorActionPreference = 'Stop'
$source = Join-Path $PSScriptRoot 'GatherWatch'
$toc = Join-Path $source 'GatherWatch.toc'
if (-not (Test-Path -LiteralPath $toc -PathType Leaf)) {
    throw "GatherWatch.toc was not found in '$source'."
}
if (-not (Test-Path -LiteralPath $AddOnsPath -PathType Container)) {
    throw "AddOns directory was not found at '$AddOnsPath'. Set -AddOnsPath to your WoW AddOns directory."
}

$destination = Join-Path (Resolve-Path -LiteralPath $AddOnsPath).Path 'GatherWatch'
$copied = 0
$expectedHashes = @{}
$skipped = 0
foreach ($file in Get-ChildItem -LiteralPath $source -File -Recurse) {
    $relativePath = $file.FullName.Substring($source.Length + 1)
    $target = Join-Path $destination $relativePath
    $sourceHash = (Get-FileHash -LiteralPath $file.FullName).Hash
    if ((Test-Path -LiteralPath $target -PathType Leaf) -and
        $sourceHash -eq (Get-FileHash -LiteralPath $target).Hash) {
        $expectedHashes[$target] = $sourceHash
        continue
    }

    if ($PSCmdlet.ShouldProcess($target, 'Copy GatherWatch file')) {
        $parent = Split-Path -Parent $target
        [void][System.IO.Directory]::CreateDirectory($parent)
        Copy-Item -LiteralPath $file.FullName -Destination $target -Force
        $expectedHashes[$target] = $sourceHash
        Write-Host "Copied $relativePath"
        $copied++
    } else {
        $skipped++
    }
}

if (-not $WhatIfPreference) {
    foreach ($target in $expectedHashes.Keys) {
        if (!(Test-Path -LiteralPath $target -PathType Leaf) -or
            (Get-FileHash -LiteralPath $target).Hash -ne $expectedHashes[$target]) {
            throw "Installation verification failed for '$target'."
        }
    }
    $version = (Select-String -LiteralPath $toc -Pattern '^## Version:\s*(.+)$').Matches[0].Groups[1].Value
    Write-Host "GatherWatch ${version}: $copied file(s) copied, $($expectedHashes.Count) verified by SHA-256, $skipped skipped."
}
