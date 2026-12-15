<#
.SYNOPSIS
Builds the RynthVX Windows installer with Inno Setup.

.DESCRIPTION
Steps performed (each can be skipped):
  1. cargo build --release --locked --bins            -> target\release\rynthvx.exe
                                                          target\release\rynthvx-synth.exe
  2. cargo build --release --locked -p rynthv_plugin_vst3 -p rynthv_ara_vst3
  3. scripts\package_vst3.ps1 -Profile release        -> target\vst3\*.vst3
  4. ISCC.exe scripts\rynthvx.iss                     -> dist\rynthvx-<version>-<commit>-x64-setup.exe

ISCC.exe is located through -IsccPath, then INNO_SETUP_ISCC, PATH, the usual
Inno Setup 6/7 install folders and the uninstall registry entries. Requires
Inno Setup 6.6 or newer.
#>
[CmdletBinding()]
param(
    [string]$Version,
    [string]$CommitHash = "",
    [switch]$SkipCargoBuild,
    [switch]$SkipPluginBuild,
    [switch]$SkipVst3Packaging,
    [string]$IsccPath = $env:INNO_SETUP_ISCC
)

$ErrorActionPreference = "Stop"
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$releaseDir = Join-Path $repoRoot "target\release"
$vst3Dir = Join-Path $repoRoot "target\vst3"

function Invoke-External {
    param(
        [Parameter(Mandatory = $true)][string]$FilePath,
        [string[]]$Arguments = @()
    )
    Write-Host "> $FilePath $($Arguments -join ' ')"
    & $FilePath @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "Command failed (exit code $LASTEXITCODE): $FilePath $($Arguments -join ' ')"
    }
}

function Get-CrateVersion {
    $metadataJson = & cargo metadata --no-deps --format-version 1 | Out-String
    if ($LASTEXITCODE -ne 0) {
        throw "cargo metadata failed; pass -Version to build_installer.ps1 explicitly."
    }
    $metadata = $metadataJson | ConvertFrom-Json
    $package = $metadata.packages | Where-Object { $_.name -eq "rynthvx" } | Select-Object -First 1
    if (-not $package) {
        throw "Could not find package 'rynthvx' in cargo metadata."
    }
    return [string]$package.version
}

function Resolve-Iscc {
    param([string]$Override)

    if ($Override) {
        if (-not (Test-Path -LiteralPath $Override)) {
            throw "ISCC.exe not found at -IsccPath / INNO_SETUP_ISCC: $Override"
        }
        $resolved = (Resolve-Path -LiteralPath $Override).Path
        return $resolved
    }

    $candidates = New-Object System.Collections.Generic.List[string]
    if ($env:INNO_SETUP_ISCC) { $candidates.Add($env:INNO_SETUP_ISCC) }

    $onPath = Get-Command "ISCC.exe" -ErrorAction SilentlyContinue
    if ($onPath) { $candidates.Add($onPath.Source) }

    $programFilesX86 = ${env:ProgramFiles(x86)}
    $programFiles = $env:ProgramFiles
    foreach ($major in @("6", "7")) {
        if ($programFilesX86) { $candidates.Add((Join-Path $programFilesX86 "Inno Setup $major\ISCC.exe")) }
        if ($programFiles) { $candidates.Add((Join-Path $programFiles "Inno Setup $major\ISCC.exe")) }
        if ($env:LOCALAPPDATA) { $candidates.Add((Join-Path $env:LOCALAPPDATA "Programs\Inno Setup $major\ISCC.exe")) }
    }

    $uninstallRoots = @(
        "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall",
        "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall",
        "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall"
    )
    foreach ($root in $uninstallRoots) {
        if (-not (Test-Path $root)) { continue }
        Get-ChildItem $root -ErrorAction SilentlyContinue |
            Where-Object { $_.PSChildName -like "Inno Setup*" } |
            ForEach-Object {
                $location = (Get-ItemProperty $_.PSPath -ErrorAction SilentlyContinue).InstallLocation
                if ($location) { $candidates.Add((Join-Path $location "ISCC.exe")) }
            }
    }

    foreach ($candidate in $candidates) {
        if ($candidate -and (Test-Path -LiteralPath $candidate)) {
            $resolved = (Resolve-Path -LiteralPath $candidate).Path
            return $resolved
        }
    }

    throw "ISCC.exe (Inno Setup 6.6+) not found. Install it with 'winget install --id JRSoftware.InnoSetup -e -s winget', or set INNO_SETUP_ISCC to the full path of ISCC.exe."
}

try {
    if (-not $Version) {
        $Version = Get-CrateVersion
    }
    Write-Host "RynthVX version: $Version"

    if (-not $CommitHash) {
        Push-Location $repoRoot
        try {
            $gitHash = & git rev-parse --short=7 HEAD 2>$null
            if ($LASTEXITCODE -eq 0 -and $gitHash) {
                $CommitHash = ($gitHash | Select-Object -First 1).Trim()
            } else {
                $CommitHash = "local"
            }
        } catch {
            $CommitHash = "local"
        } finally {
            Pop-Location
        }
    }
    Write-Host "Commit hash: $CommitHash"

    if (-not $SkipCargoBuild) {
        Push-Location $repoRoot
        try {
            Invoke-External -FilePath "cargo" -Arguments @("build", "--release", "--locked", "--bins")
        } finally {
            Pop-Location
        }
    }

    if (-not $SkipPluginBuild) {
        Push-Location $repoRoot
        try {
            Invoke-External -FilePath "cargo" -Arguments @("build", "--release", "--locked", "-p", "rynthv_plugin_vst3", "-p", "rynthv_ara_vst3")
        } finally {
            Pop-Location
        }
    }

    if (-not $SkipVst3Packaging) {
        $packageScript = Join-Path $PSScriptRoot "package_vst3.ps1"
        Invoke-External -FilePath "pwsh" -Arguments @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $packageScript, "-Profile", "release")
    }

    $required = @(
        (Join-Path $releaseDir "rynthvx.exe"),
        (Join-Path $releaseDir "rynthvx-synth.exe"),
        (Join-Path $vst3Dir "RynthVX Plugin.vst3"),
        (Join-Path $vst3Dir "RynthVX ARA.vst3")
    )
    foreach ($path in $required) {
        if (-not (Test-Path -LiteralPath $path)) {
            throw "Missing required build artifact: $path"
        }
    }

    $iscc = Resolve-Iscc -Override $IsccPath
    Write-Host "Using ISCC: $iscc"

    $scriptPath = Join-Path $PSScriptRoot "rynthvx.iss"
    $installerPath = Join-Path $repoRoot ("dist\rynthvx-" + $Version + "-" + $CommitHash + "-x64-setup.exe")
    $distDir = Split-Path $installerPath -Parent
    if (-not (Test-Path -LiteralPath $distDir)) {
        New-Item -ItemType Directory -Force -Path $distDir | Out-Null
    }
    if (Test-Path -LiteralPath $installerPath) {
        Remove-Item -LiteralPath $installerPath -Force
    }

    Push-Location $repoRoot
    try {
        Invoke-External -FilePath $iscc -Arguments @("/Qp", "/DMyAppVersion=$Version", "/DCommitHash=$CommitHash", $scriptPath)
    } finally {
        Pop-Location
    }

    if (-not (Test-Path -LiteralPath $installerPath)) {
        throw "Installer was not produced: $installerPath"
    }
    $sizeMb = [math]::Round((Get-Item -LiteralPath $installerPath).Length / 1MB, 1)
    Write-Host "Installer: $installerPath ($sizeMb MB)"
} catch {
    Write-Error $_
    exit 1
}
