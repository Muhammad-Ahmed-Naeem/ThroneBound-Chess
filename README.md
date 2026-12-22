# Thronebound Chess

A cinematic 3D chess game set in a candlelit medieval keep. Play across an ivory-and-ebony board, watch captures unfold on the table, and inspect the room from the seat of either player.

![The chess table in the candlelit great hall](docs/media/screenshots/great-hall.jpg)

## Play

- **Two players** share a board. The camera turns with each move.
- **Computer** lets you choose a side and one of three Stockfish difficulty levels.
- **Settings** saves your audio, window and graphics preferences. Choose **Performance**, **Balanced** or **High** under **Graphics**. Balanced is the default.

Click a piece and a highlighted square to move. Hold the **right mouse button** and drag to inspect the board, then release to return to the playing view. Press **Esc** to pause or return from a menu.

## Run from source

1. Clone this repository and import `project.godot` into [Godot 4.8](https://godotengine.org/download/archive/). The project was tested on Windows with **Godot 4.8 dev7** and the **Forward+** renderer.
2. For computer play, download a CPU-compatible build from [Stockfish](https://stockfishchess.org/download/). On Windows, name the executable `stockfish.exe` and place it at `assets/bin/stockfish/stockfish.exe`. Local play is available immediately.
3. Press **F6** in an open scene to preview it or **F5** to launch the game from its main menu.

For a Windows build, install the matching [Godot export templates](https://docs.godotengine.org/en/latest/tutorials/export/exporting_projects.html) and use the **Windows Desktop** preset under **Project → Export**. Create the `build` directory before exporting to the preset path. To enable computer play in the exported game, place `stockfish/stockfish.exe` next to the game executable. Stockfish runs as a separate process under GPLv3. See [Stockfish licensing](licenses/STOCKFISH_LICENSE.md).

## Screenshots and video

| Main menu | Local match |
| --- | --- |
| ![Thronebound Chess main menu](docs/media/screenshots/main-menu.jpg) | ![Opening position in a local match](docs/media/screenshots/match.jpg) |
| ![Match setup with Stockfish options](docs/media/screenshots/match-setup.jpg) | ![The board and the surrounding knight armour displays](docs/media/screenshots/side-view.jpg) |

[Gameplay teaser · 27s · 16:9](docs/media/thronebound-chess-teaser.mp4) · [Social reel · 15s · 9:16](docs/media/thronebound-chess-reel.mp4) · [Full-resolution screenshot gallery](docs/media/screenshots/)

## Development

The chess rules, game state and move validation live in `scripts/chess/`. Board rendering, camera movement, capture choreography and the alternating local-player view live in `scripts/presentation/`. Read the [architecture notes](docs/PROJECT_ARCHITECTURE.md) for the scene and capture lifecycle.

On Windows, set the `GODOT` environment variable to your Godot 4.8 console executable and run `run_tests.bat`. It runs the 11 headless regression suites. The `tests/integration/` scenes cover grid alignment, camera behavior, capture teardown and match flow.

See [asset credits and licenses](licenses/ASSET_SOURCES.md) for the chess set, environment, typography and audio sources.
