<#
.SYNOPSIS
    Builds the ThroneBound Chess Windows x64 release executable, Inno Setup installer, and SHA256SUMS.txt.

.DESCRIPTION
    1. Exports the Godot Windows Desktop release using the matching Godot 4.8-dev7 console executable.
    2. Regenerates multi-DPI installer wizard artwork from project branding assets.
    3. Compiles installer/ThroneBoundChess.iss with Inno Setup 6.
    4. Writes release/SHA256SUMS.txt and copies installer/RELEASE_NOTES.md to release/.

.PARAMETER Version
    Release version string (default: 1.0.0). Keep consistent with export_presets.cfg.

.PARAMETER GodotExe
    Path to Godot 4.8-dev7 console executable. Defaults to $env:GODOT or Desktop path.

.PARAMETER IsccExe
    Path to Inno Setup ISCC.exe.

.PARAMETER SkipExport
    Reuse the existing build\Thronebound Chess.exe instead of running Godot export.
#>
[CmdletBinding()]
param(
    [string]$Version = "1.0.0",
    [string]$GodotExe = "",
    [string]$IsccExe = "",
    [switch]$SkipExport
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$BuildDir = Join-Path $RepoRoot "build"
$GameExe = Join-Path $BuildDir "Thronebound Chess.exe"
$ReleaseDir = Join-Path $RepoRoot "release"
$IssPath = Join-Path $PSScriptRoot "ThroneBoundChess.iss"
$InstallerName = "ThroneBound-Chess-Setup-$Version-win-x64.exe"
$InstallerPath = Join-Path $ReleaseDir $InstallerName

if (-not $SkipExport) {
    if ([string]::IsNullOrWhiteSpace($GodotExe)) {
        if ($env:GODOT) {
            $GodotExe = $env:GODOT
        } else {
            $GodotExe = Join-Path $env:USERPROFILE "OneDrive\Desktop\Godot_v4.8-dev7_win64_console.exe"
        }
    }
    if (-not (Test-Path $GodotExe)) {
        throw "Godot console executable not found: $GodotExe. Pass -GodotExe or set `$env:GODOT."
    }

    New-Item -ItemType Directory -Force -Path $BuildDir | Out-Null
    Write-Host "Exporting Windows Desktop release with $GodotExe ..."
    & $GodotExe --headless --path $RepoRoot --export-release "Windows Desktop" $GameExe
    if ($LASTEXITCODE -ne 0) {
        throw "Godot export failed with exit code $LASTEXITCODE."
    }
}

if (-not (Test-Path $GameExe)) {
    throw "Exported executable not found: $GameExe"
}

Write-Host "Generating installer wizard artwork ..."
& python (Join-Path $PSScriptRoot "build_wizard_art.py")
if ($LASTEXITCODE -ne 0) {
    throw "Wizard artwork generation failed."
}

if ([string]::IsNullOrWhiteSpace($IsccExe)) {
    $candidates = @(
        (Join-Path $env:LOCALAPPDATA "Programs\Inno Setup 6\ISCC.exe"),
        "C:\Program Files (x86)\Inno Setup 6\ISCC.exe",
        "C:\Program Files\Inno Setup 6\ISCC.exe"
    )
    foreach ($candidate in $candidates) {
        if (Test-Path $candidate) {
            $IsccExe = $candidate
            break
        }
    }
}
if ([string]::IsNullOrWhiteSpace($IsccExe) -or -not (Test-Path $IsccExe)) {
    throw "Inno Setup ISCC.exe not found. Install Inno Setup 6.7+ or pass -IsccExe."
}

New-Item -ItemType Directory -Force -Path $ReleaseDir | Out-Null

Write-Host "Compiling installer with $IsccExe ..."
& $IsccExe "/DMyAppVersion=$Version" "/DPayloadDir=$BuildDir" $IssPath
if ($LASTEXITCODE -ne 0) {
    throw "Inno Setup compilation failed with exit code $LASTEXITCODE."
}

if (-not (Test-Path $InstallerPath)) {
    throw "Expected installer was not created: $InstallerPath"
}

$hash = (Get-FileHash -Path $InstallerPath -Algorithm SHA256).Hash.ToLowerInvariant()
$checksumLine = "$hash  $InstallerName"
$checksumFile = Join-Path $ReleaseDir "SHA256SUMS.txt"
Set-Content -Path $checksumFile -Value $checksumLine -Encoding ascii

$releaseNotesSrc = Join-Path $PSScriptRoot "RELEASE_NOTES.md"
if (Test-Path $releaseNotesSrc) {
    Copy-Item -Force $releaseNotesSrc (Join-Path $ReleaseDir "RELEASE_NOTES.md")
}

Write-Host ""
Write-Host "Done."
Write-Host "  Installer : $InstallerPath"
Write-Host "  SHA-256   : $hash"
Write-Host "  Checksums : $checksumFile"
