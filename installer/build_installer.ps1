<#
.SYNOPSIS
    Builds the ThroneBound Chess Windows x64 release executable, Inno Setup installer (with bundled Stockfish 16.1 x86-64), and SHA256SUMS.txt.

.DESCRIPTION
    1. Exports the Godot Windows Desktop release using the matching Godot 4.8-dev7 console executable (unless -SkipExport is specified).
    2. Downloads and SHA-256 verifies official Stockfish 16.1 x86-64 (SSE2 baseline) and extracts the executable, GPLv3 license, authors, and src\ into installer\stage\stockfish\.
    3. Regenerates multi-DPI installer wizard artwork from project branding assets.
    4. Compiles installer/ThroneBoundChess.iss with Inno Setup 6.
    5. Writes release/SHA256SUMS.txt and copies installer/RELEASE_NOTES.md to release/.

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

$StockfishUrl = "https://github.com/official-stockfish/Stockfish/releases/download/sf_16.1/stockfish-windows-x86-64.zip"
$StockfishZipSha256 = "f9a2fa3f7a47b64367927f207e15f0642955da4c36a3f0b04940b93da1a679b5"
$StockfishExeSha256 = "e384c82c3b016a29273f927b7b58c2ef5ac90222414d0b6c5c237dd85850baa2"

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$BuildDir = Join-Path $RepoRoot "build"
$GameExe = Join-Path $BuildDir "Thronebound Chess.exe"
$ReleaseDir = Join-Path $RepoRoot "release"
$StageRoot = Join-Path $PSScriptRoot "stage"
$StockfishZip = Join-Path $StageRoot "stockfish-download\stockfish-windows-x86-64.zip"
$StockfishStage = Join-Path $StageRoot "stockfish"
$StockfishExe = Join-Path $StockfishStage "stockfish.exe"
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

# Stage & verify official Stockfish 16.1 x86-64 (SSE2 baseline) if missing or mismatched.
$needsStockfish = $true
if ((Test-Path $StockfishExe) -and (Test-Path (Join-Path $StockfishStage "Copying.txt")) -and (Test-Path (Join-Path $StockfishStage "src\Makefile"))) {
    $currentSfHash = (Get-FileHash -Path $StockfishExe -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($currentSfHash -eq $StockfishExeSha256) {
        $needsStockfish = $false
    }
}

if ($needsStockfish) {
    New-Item -ItemType Directory -Force -Path (Split-Path $StockfishZip -Parent) | Out-Null
    if (-not (Test-Path $StockfishZip) -or ((Get-FileHash -Path $StockfishZip -Algorithm SHA256).Hash.ToLowerInvariant() -ne $StockfishZipSha256)) {
        Write-Host "Downloading official Stockfish 16.1 x86-64 ..."
        & curl.exe -L --retry 3 -o $StockfishZip $StockfishUrl
        if ($LASTEXITCODE -ne 0) {
            throw "Failed to download Stockfish 16.1 archive."
        }
    }
    $zipHash = (Get-FileHash -Path $StockfishZip -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($zipHash -ne $StockfishZipSha256) {
        throw "Stockfish zip SHA-256 mismatch! Expected $StockfishZipSha256, got $zipHash"
    }

    if (Test-Path $StockfishStage) {
        Remove-Item -Recurse -Force $StockfishStage
    }
    New-Item -ItemType Directory -Force -Path $StockfishStage | Out-Null

    Write-Host "Extracting Stockfish 16.1 executable, GPLv3 notices, and src/ ..."
    $pyExtract = @"
import os, zipfile
zip_path = r'$StockfishZip'
out_dir = r'$StockfishStage'
members = {
    'stockfish/stockfish-windows-x86-64.exe': 'stockfish.exe',
    'stockfish/Copying.txt': 'Copying.txt',
    'stockfish/AUTHORS': 'AUTHORS.txt',
    'stockfish/Top CPU Contributors.txt': 'Top CPU Contributors.txt',
    'stockfish/README.md': 'README.md',
}
with zipfile.ZipFile(zip_path) as z:
    for src_name, dst_name in members.items():
        with z.open(src_name) as s, open(os.path.join(out_dir, dst_name), 'wb') as f:
            f.write(s.read())
    for info in z.infolist():
        if info.filename.startswith('stockfish/src/') and not info.is_dir():
            rel = info.filename[len('stockfish/'):]
            dst = os.path.join(out_dir, rel)
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            with z.open(info) as s, open(dst, 'wb') as f:
                f.write(s.read())
"@
    & python -c $pyExtract
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to extract Stockfish 16.1 archive."
    }

    $exeHash = (Get-FileHash -Path $StockfishExe -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($exeHash -ne $StockfishExeSha256) {
        throw "Stockfish executable SHA-256 mismatch! Expected $StockfishExeSha256, got $exeHash"
    }
}
Write-Host "Stockfish 16.1 x86-64 verified: $StockfishExe"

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
& $IsccExe "/DMyAppVersion=$Version" "/DPayloadDir=$BuildDir" "/DStockfishDir=$StockfishStage" $IssPath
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
