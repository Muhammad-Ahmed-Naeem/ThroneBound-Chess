# ThroneBound Chess 1.0.0

Official Windows x64 release of **ThroneBound Chess**, developed by **SkyVault Studios**.

A cinematic 3D chess game set in a candlelit medieval keep, featuring **local two-player** mode, **Computer** mode powered by **Stockfish 16.1** (three difficulty levels: Easy, Medium, Hard), capture choreography, royal chamber music, and scalable graphics presets (`Performance`, `Balanced`, and `High`).

## Download & Install

1. Download **`ThroneBound-Chess-Setup-1.0.0-win-x64.exe`**.
2. *(Optional)* Verify the SHA-256 checksum against **`SHA256SUMS.txt`**:
   ```powershell
   Get-FileHash .\ThroneBound-Chess-Setup-1.0.0-win-x64.exe -Algorithm SHA256
   ```
3. Run the installer. By default, it installs per-user under `%LOCALAPPDATA%\Programs\ThroneBound Chess` without requiring administrator rights.
4. Launch from the Start menu (or the optional desktop shortcut). Uninstalling removes the app, shortcuts, and Windows Apps registration while preserving your settings at `%APPDATA%\Godot\app_userdata\Thronebound Chess\`.

The installer is self-contained and offline.

## System Requirements

- **OS & Architecture:** Windows 10 / 11 x64 (`x64compatible`; runs on Windows 11 Arm64 under x64 emulation).
- **CPU:** Any 64-bit x86-64 processor (SSE2 baseline — the bundled Stockfish 16.1 binary does **not** require AVX2 or BMI2).
- **Graphics:** Exported with **Godot 4.8 dev7** using the **Forward+** renderer (requires a Vulkan-compatible GPU/driver; **Balanced** is the default preset at 85% 3D render scale with FSR upscaling).

## Included Chess Engine (Stockfish 16.1)

**Computer** mode works out of the box with no extra setup.

- **Bundled Engine:** Official **Stockfish 16.1** (`stockfish-windows-x86-64.zip`, baseline `x86-64` SSE2) installed as a separate executable at `stockfish\stockfish.exe`.
- **Architecture:** ThroneBound Chess communicates with Stockfish strictly at arm's length over standard input/output pipes (UCI protocol).
- **Licensing & Source Code (GPLv3):** The full GPLv3 license text (`Copying.txt` / `licenses\STOCKFISH_GPLv3.txt`), `AUTHORS.txt`, source provenance (`licenses\STOCKFISH_SOURCE.txt`), and Stockfish's `src\` directory are installed alongside the binary. Matching upstream source code and embedded NNUE network references are also available from the official [Stockfish `sf_16.1` release](https://github.com/official-stockfish/Stockfish/releases/tag/sf_16.1).
- Advanced players may replace `stockfish\stockfish.exe` with a CPU-tuned Stockfish build (such as AVX2/BMI2) for faster analysis.

## Signing Status

This installer and its executables are **unsigned**. Windows SmartScreen may display an *"Unknown publisher"* warning when launching the installer for the first time. Verify the checksum in `SHA256SUMS.txt` before running.
