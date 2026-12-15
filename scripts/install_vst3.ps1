<#
.SYNOPSIS
Installs the built RynthVX VST3 and ARA2 bundles.
- RynthVX Plugin.vst3 -> Common Files\VST3
- RynthVX ARA.vst3    -> Common Files\VST3 AND Common Files\ARA
Run from an elevated (Administrator) PowerShell prompt after building release VST3 bundles.
#>
param(
    [string]$SourceDir = (Join-Path (Split-Path $PSScriptRoot -Parent) "target\vst3"),
    [string]$Vst3DestDir = "$env:CommonProgramFiles\VST3",
    [string]$AraDestDir = "$env:CommonProgramFiles\ARA"
)

$ErrorActionPreference = "Stop"

function Install-Bundle {
    param([string]$BundleName, [string]$DestRoot)
    $src = Join-Path $SourceDir $BundleName
    if (-not (Test-Path $src)) {
        throw "Missing built VST3 bundle: $src. Build release workspace and stage target\vst3 first."
    }
    if (-not (Test-Path $DestRoot)) {
        New-Item -ItemType Directory -Path $DestRoot -Force | Out-Null
    }
    $dst = Join-Path $DestRoot $BundleName
    if (Test-Path $dst) {
        Remove-Item -Path $dst -Recurse -Force
    }
    Copy-Item -Path $src -Destination $dst -Recurse -Force
    Write-Host "Installed $BundleName -> $dst"
}

Install-Bundle -BundleName "RynthVX Plugin.vst3" -DestRoot $Vst3DestDir
Install-Bundle -BundleName "RynthVX ARA.vst3" -DestRoot $Vst3DestDir
Install-Bundle -BundleName "RynthVX ARA.vst3" -DestRoot $AraDestDir
