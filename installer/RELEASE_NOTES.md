# ThroneBound Chess 1.0.0

Official Windows x64 release of **ThroneBound Chess**, developed by **SkyVault Studios**.

A cinematic 3D chess game set in a candlelit medieval keep, featuring alternating local two-player play, capture choreography, royal chamber music, and scalable graphics presets (`Performance`, `Balanced`, and `High`).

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
- **Graphics:** Exported with **Godot 4.8 dev7** using the **Forward+** renderer (requires a Vulkan-compatible GPU/driver; **Balanced** is the default preset at 85% 3D render scale with FSR upscaling).

## Game Modes & Optional Stockfish Setup

This installer includes **local two-player mode**. **Stockfish is not bundled** with this release. In-game **Computer** mode remains disabled with the prompt *"Install Stockfish to play against the computer."* until you add it yourself.

To enable optional Computer mode after installing:

1. Download a CPU-compatible Windows binary from [Stockfish](https://stockfishchess.org/download/).
2. Create a `stockfish` folder next to `Thronebound Chess.exe` in your install directory (by default `%LOCALAPPDATA%\Programs\ThroneBound Chess\stockfish\`).
3. Place the executable there and name it `stockfish.exe`.
4. Restart ThroneBound Chess.

Stockfish runs as a separate process over UCI under GPLv3. See `licenses\STOCKFISH_LICENSE.md` in the installation folder for details.

## Signing Status

This installer and the game executable are **unsigned**. Windows SmartScreen may display an *"Unknown publisher"* warning when launching the installer for the first time. Verify the checksum in `SHA256SUMS.txt` before running.
