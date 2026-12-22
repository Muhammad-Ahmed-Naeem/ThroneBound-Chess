# Thronebound Chess — Project Architecture & Development Constitution

## 1. Core Philosophy
- **Chess Determines What Happens:** The underlying game is 100% traditional chess.
- **Presentation Determines How It Looks:** Unique identity is driven solely by visual, audio, and animation presentation.
- **Strict Separation of Concerns:** Chess rules system MUST NOT depend on animations, VFX, audio, cameras, models, environments, or UI.
- **No RPG Mechanics:** No HP, damage systems, stats, skills, progression, equipment, loot, XP, or custom chess rules.

## 2. Character & Combat Identity
- **Pawn:** Infantry soldier (spear and shield). Grounded, short spear attack.
- **Knight:** Mounted warrior. Charging attack.
- **Bishop:** Magical priest. Ranged magical projectile.
- **Rook:** Fortified ranged unit. Physical arrows/projectiles (not humanoid).
- **Queen:** Warrior queen. Sword-based combat.
- **King:** Emperor. Dignified, restrained sword attack.
- **Captures:** Short, stylized sequences (0.6–1.2s). NOT lengthy cinematics. Must use a modular, data-driven system (no hardcoded attacker/defender animation pairs).

## 3. High-Level Architecture
- **Chess Core:** `BoardState`, `Piece`, `Move`, `MoveGenerator`, `ChessRules`, `TurnManager`, `GameState`, `GameResult`, `PromotionSystem`
- **Presentation:** `PieceController`, `BoardView`, `MoveVisualizer`, `MovementAnimator`, `CapturePresentationManager`, `CameraController`, `VFXController`, `AudioController`
- **AI:** `ChessAI`, `StockfishAdapter`
- **Environment:** `EnvironmentManager`, `EnvironmentPreset`
- **UI:** `MainMenu`, `GameSetup`, `GameHUD`, `PauseMenu`, `SettingsMenu`, `GameResultScreen`, `PromotionUI`

*Note: Systems should only be implemented as required by the active development milestone.*

## 4. Coding Principles
- **Prefer:** Small focused scripts, composition, clear naming, typed GDScript, signals/events, data-driven configuration, minimal coupling.
- **Avoid:** Giant GameManager scripts, global mutable state, duplicated chess logic, hardcoded presentation logic inside the chess engine, mixing UI/animation code with rules, unnecessary singletons/abstractions.

## 5. Development & AI Rules
1. Implement one coherent feature at a time (no giant single-step implementations).
2. Keep changes localized; do not rewrite unrelated systems.
3. Preserve existing functionality unless explicitly tasked to change it.
4. Document significant architectural decisions in comments.
5. Ensure the project continues to run successfully after each milestone.
6. Prefer simple implementations over clever ones.

## 6. Project Scope & Targets
- **Target:** 60 FPS on Windows PC (primary platform).
- **Camera/Environment:** 3-quarter top-down camera in an atmospheric Throne Room.
- **Assets:** $0 budget (Mixamo, Blender, Godot procedural animation, free licensed audio/VFX). Log all licenses in `res://licenses/`.
- **MVP Features:** Standard chess, 3D board, 6 piece types, movement & capture presentation, Throne Room, Stockfish AI, local multiplayer, basic UI/audio/VFX.
- **Out of Scope for MVP:** Online multiplayer, ranked, leaderboards, any RPG systems, console support, complex cinematics.

## 7. Milestone 1: Chess Core Foundation
- **Coordinate Convention:** Represented via `Vector2i(file, rank)`, where `file` is `0–7` (a-h) and `rank` is `0–7` (1-8).
- **Piece Representation:** Type-safe enums (`ChessTypes.PieceType`, `ChessTypes.PieceColor`). Stored in a lightweight `ChessPiece` data representation independent of presentation.
- **BoardState Responsibility:** Manages the active pieces on a 1D 64-element array backing the 8x8 board. Handles initialization of the standard chess position, placing, retrieving, and removing pieces.
- **Currently Supported:** Empty board representation, valid piece configuration, specific positions, bounds checking, and test script verification (`test_board_state.gd`).
- **Intentionally Excluded:** Legal move generation, captures, check/checkmate logic, castling, en passant, promotion, presentation, AI, UI, and multiplayer.

## 8. Milestone 2: Move Representation & Pseudo-Legal Move Generation
- **Move Representation:** `ChessMove` acts purely as an immutable data container describing `from_position`, `to_position`, `moving_piece`, and a nullable `captured_piece`. It does not contain presentation or UI data.
- **MoveGenerator Responsibility:** Generates pseudo-legal moves for any given position using `generate_moves(board, pos)`. It calculates movement according to standard bounds, occupancy, and piece-specific patterns.
- **Immutability:** Move generation strictly reads from `BoardState` and returns an array of `ChessMove`s without mutating the board state.
- **Pseudo-Legal vs Legal:** This tier exclusively computes **pseudo-legal** moves (i.e. physical board movement capability). It strictly avoids check/King-safety detection.
- **Supported Mechanics:** Bounds checking, blocking logic (friendly collision, enemy capture), sliding logic (Bishop, Rook, Queen), jumping (Knight), single step (King), Pawn (forward step, double step from starting rank, diagonal captures).
- **Intentionally Excluded Mechanics:** King-safety filtering, Check/Checkmate, Stalemate, Castling, En passant, Promotion, move execution (state mutation), AI evaluation, and all visual/audio presentation.

## 9. Milestone 3: Move Execution, Turn State & King Safety
- **Move Execution Responsibility:** `MoveExecutor` acts as the sole mutator for the board. It permanently places/removes pieces to reflect a played move.
- **Reversible Simulation:** `simulate_move` returns an opaque `UndoRecord` holding original state. `restore_move` uses it to perfectly rollback the board state without any leakage.
- **Attack Detection:** `ChessRules` independently calculates piece threats against specific squares regardless of legal movement constraints (e.g. independently computing Pawn forward diagonals).
- **Check Detection & King Location:** Consistently maps the King via dynamic lookup (`find_king`) avoiding duplicated state, and verifies if it is threatened via attack detection.
- **Legal Move Filtering:** `ChessRules` encapsulates pseudo-legal generation, simulates every move, flags any move leaving the King under attack (such as exposing pinned pieces), and discards it.
- **Turn Responsibility:** `TurnManager` oversees side ownership and toggling (`WHITE` vs `BLACK`).
- **Intentionally Excluded Rules:** Checkmate, Stalemate, Castling, En passant, Promotion, draw rules, AI, and all presentation/UI systems remain explicitly deferred.

## 10. Milestone 4: Complete Chess Rules
- **Game History:** `GameHistory` tracks contextual variables (Castling rights, En Passant targets, halfmove clock, and position keys). Its `push_state()` and `pop_state()` allow flawlessly reversing mutations during simulation.
- **Special Move Types:** `ChessMove` now encodes `MoveType` (Normal, Castle, En Passant, Promotion) and `promotion_type`.
- **En Passant:** Computed dynamically, matching a valid double-step target logged inside `GameHistory` and clearing properly after one turn.
- **Castling Safety & Rights:** Rights are rigorously enforced and revoked correctly when Kings/Rooks move or are captured. Through-check and in-check limits are tested and explicitly blocked.
- **Promotion:** Safely translates pawns reaching terminal ranks to Queen, Rook, Bishop, or Knight, ensuring simulation cleanly rewinds the morphed `PieceType`.
- **Game Endings:** Implemented strict rule separation to detect Checkmate (in check + 0 legal moves) versus Stalemate (not in check + 0 legal moves).
- **Draw States:** Added explicit methods to verify Automatic Draws via Insufficient Material (K vs K, K+N vs K, K+B vs K) and Claimable Draws (Fifty-move rule via halfmove clock, Threefold Repetition tracking via position hashing). 
- **Intentionally Excluded:** UI overlays, AI logic, 3D presentations, and online networking remain explicitly excluded to maintain headless correctness.

## 11. Milestone 5: Chess Game Flow
- **ChessGame Orchestrator:** Acts as the primary facade joining `BoardState`, `GameHistory`, `TurnManager`, `ChessRules`, and `MoveExecutor`. It provides a high-level API (`try_move`, `get_legal_moves`, `get_game_result`) to drive a match without duplicating internal core logic.
- **MoveResult & GameResult:** `try_move()` returns explicit `MoveResult` values (`SUCCESS`, `GAME_OVER`, `INVALID_SOURCE`, `WRONG_TURN`, `ILLEGAL_MOVE`, `INVALID_PROMOTION`) rather than relying on exceptions. `GameResult` tracks states like `CHECKMATE`, `STALEMATE`, and `DRAW_*` cleanly.
- **Execution Pipeline:** `try_move()` generates purely legal moves internally, validates the requested move via `to_position` and `promotion_type`, invokes `MoveExecutor`, modifies `TurnManager`, records resulting `GameHistory`, and re-evaluates `_evaluate_terminal_state()`.
- **Signal Boundary:** Emits a `move_executed(move: ChessMove)` signal post-success to bridge the core simulation logically cleanly out to the future Presentation Layer.
- **Move History:** A clean array of successfully executed `ChessMove` entries is maintained on the orchestrator, containing pure data representation devoid of presentation bindings.

## 12. Milestone 6: 3D Presentation Foundation
- **Dependency Direction:** The Presentation Layer strictly observes the `ChessGame`. It does not calculate move legality, check status, or draw rules. `Chess Core -> Presentation`.
- **Mathematical Picking:** Uses `Plane(Vector3.UP, 0.0).intersects_ray(origin, normal)` to perform input detection against the mathematical XZ plane instead of utilizing expensive Physics/Collider bodies.
- **BoardView:** Orchestrates the 3D generation of squares and pieces and handles mouse interactions. It intercepts clicks, builds requests, and delegates them to `ChessGame.try_move()`.
- **PieceController:** Manages purely the visual instantiation and mesh updates (e.g. promoting mesh shape). Driven entirely by the `BoardView` synchronizing its list of active logical pieces.
- **MoveVisualizer:** Receives an array of `ChessMove` instances from `ChessGame` when a piece is clicked, and draws pooled markers over target squares (teal dots for moves, vermilion rings for captures) independent of rules engines.
- **Intentionally Deferred:** No animations, complex UI, settings, Stockfish, or polished VFX are added. The goal is technical validation of the core bridge logic.

## 13. Milestone 7: Presentation Smoothness & Visual Feedback
- **Tween-based Movement:** `PieceController` replaces instant translation with mathematical Tween interpolation. It interpolates its logical path over 0.25 seconds.
- **Selection Feedback:** `BoardView` draws a gold outline around the selected square and keeps the piece planted.
- **Input Locking:** `BoardView` strictly ignores all new `_unhandled_input` while `_is_animating` is true, ensuring rapid or overlapping clicks do not desync the visual interpolations.
- **Capture Response:** Section 18 describes the current capture and tray choreography.
- **Last Move Highlighting:** A translucent gold wash tracks the last destination.
- **Synchronization Strategy:** Leveraged Godot's `Signal` pipeline dynamically binding to `move_completed` to await dynamic tween lengths without blocking `ChessGame`'s headless simulation capability.

## 14. Milestone 8: Game-Ready Assets & Combat Visuals
- **Asset Integration:** Successfully imported 3D static meshes for all pieces and board. Integrated them into `PieceController` with procedural scaling to match logical square size.
- **Graveyard System:** Eliminated pieces are no longer freed instantly. They are procedurally animated (tumbled) into neat, organized rows on the left (captured White) and right (captured Black) sides of the board.
- **Capture Presentation:** Added `CapturePresentationManager` as a dedicated orchestration class for captures. It takes control of the attacker and defender pieces and puppets them through a procedural combat sequence before returning control to the board.
- **Core Separation:** The manager remains completely isolated from the `ChessGame`. It only reads the visual `PieceController` instances and the `ChessMove`. Input is locked (`_is_animating` via `_animations_pending`) until the sequence finishes, ensuring perfect visual synchronization with the already-advanced logical state.
- **Edge Cases:** Safely handles Promotion (the pawn changes mesh after arrival) and En Passant (finds defender via `move.captured_piece.position` instead of destination square).

## 15. Milestone 9: Environment, VFX & Audio Foundation
- **Procedural Environment:** Introduced `EnvironmentManager` to construct a stylized dark fantasy Throne Room entirely procedurally (using shared meshes and simple box and cylinder geometry). This avoids heavy textures and external asset dependencies while providing scale and depth.
- **Lighting Strategy:** Employs a `DirectionalLight3D` key light (moonlight) and warm `OmniLight3D` nodes (torchlight) with subtle fog/glow to create atmosphere without compromising the readability of the chess pieces.
- **VFX Integration:** Created `VFXController` to manage procedural generic particle effects (e.g., impact dust/sparks using `GPUParticles3D`). This is directly triggered during the "strike" phase of `CapturePresentationManager`.
- **Audio Architecture:** Built a clean event-driven `AudioController` to manage spatialized sound (`AudioStreamPlayer3D`). It allows transparent injection of `.wav`/`.ogg` files later without altering the presentation calling logic.
- **Strict Separation:** The environment, VFX, and audio presentation systems are completely decoupled from `ChessGame`, `BoardState`, and rules engines, continuing the established project philosophy.

## 16. Milestone 10: Game Shell & UI Flow
- **Architecture Philosophy:** The UI is an outer shell. It observes the Chess Core via `ChessGame` but never calculates chess rules, checkmate conditions, or move legality itself.
- **Scene Flow:** `MainMenu` -> `GameSetup` -> `ChessBoard`. 
- **SceneTransition Autoload:** A minimal autoload (`SceneTransition`) is used exclusively to hold the active `GameConfiguration` and trigger scene swaps. It is intentionally restricted from becoming a global GameManager.
- **UI Components:**
  - `MainMenu`: Application entry point. Handles Play, Settings, Quit.
  - `GameSetup`: Configures the match (e.g. Local 2 Player vs AI). The side and difficulty controls appear in VS AI mode.
  - `GameHUD`: Minimalist overlay indicating current turn and check state. Displayed within the `ChessBoard` scene.
  - `PauseMenu`: Overlays the match on `ESC`. Safely pauses the `SceneTree` while remaining interactive, preventing rogue input to the `BoardView`.
  - `GameResultScreen`: Appears upon terminal game states (Checkmate/Draw). Evaluates winner purely from `ChessGame` data.
  - `SettingsMenu`: Manages volume (Master, Music, SFX via Godot's audio buses) and window modes. Saves persistently using `ConfigFile` to `user://settings.cfg`.


## 17. Milestone 11: Stockfish AI Integration
- **Strict Orchestration Architecture:** AI is cleanly bridged as an external recommender. `ChessGame` remains the absolute sovereign authority over rules, movement validation, check, and board states.
- **AI Subsystem:** 
  - `FenGenerator`: Translates `ChessGame`, `TurnManager`, and `GameHistory` into strict FEN format strings. Handles En Passant targets, Castling validation, and Move clocks natively from history.
  - `StockfishEngine`: Raw process wrapper invoking `assets/bin/stockfish/stockfish.exe` over a background Thread using `OS.execute_with_pipe()`. Deals only with raw UCI string processing, isolating the game loop from blocking input.
  - `StockfishAdapter`: Bridging facade tying `StockfishEngine` to `ChessGame`. Automatically parses `bestmove` strings (like `e7e8q`) back to `Vector2i` endpoints and `PieceType` enums, injecting them into `ChessGame.try_move()`.
- **Presentation Seamlessness:** By routing AI decisions back through `ChessGame.try_move()`, AI moves automatically trigger `move_executed`, meaning AI captures and movements utilize the exact same animation, audio, and VFX systems built for humans without any duplicate code.
- **Graceful Lifecycle Management:** Checks `_is_ai_turn()` and automatically requests moves without human input. Handles headless pauses securely (`stop` search on pause, `go` on resume) and cleans up processes safely when exiting back to the Main Menu. Missing binaries result in a logged error rather than an application crash.
- **Licensing Constraint:** Because Stockfish is GPL-licensed, it communicates strictly over independent external process pipelines. Usage and distribution rules are correctly documented in `licenses/STOCKFISH_LICENSE.md`.

## 18. Milestone 12 — Signature Piece Combat System

### Core Philosophy
All six chess piece types now have distinct visual identities during capture sequences. The Chess Core is completely unchanged — combat is 100% presentation-layer only.

### Architecture Overview
```
CapturePresentationManager          [ORCHESTRATOR — unchanged public API]
    │
    ├── CaptureContext              [Internal data transfer object]
    ├── CaptureProfile              [Per-piece timing configuration]
    │
    ├── CaptureChoreographyBase     [Abstract base with shared helpers]
    │       ├── PawnCaptureChoreography
    │       ├── KnightCaptureChoreography
    │       ├── BishopCaptureChoreography
    │       ├── RookCaptureChoreography
    │       ├── QueenCaptureChoreography
    │       └── KingCaptureChoreography
    │
    ├── ProjectileController        [Reusable visual projectile — Bishop + Rook]
    └── DefenderReaction            [Reusable defeated-piece animation]
```

### Six Attack Identities

| Piece | Identity | Mechanism | Duration |
|-------|----------|-----------|----------|
| **Pawn** | Infantry spear thrust | Backward lean → fast lunge → thrust snap | ~0.90s |
| **Knight** | Mounted charge | Rear up → arc trajectory with live rotation → heavy impact | ~1.1s |
| **Bishop** | Magical ranged spell | Stay on square → cast bob → magical orb projectile → advance | ~1.29s |
| **Rook** | Siege tower volley | Power pulse → three staggered arrows → advance | ~1.18s |
| **Queen** | Elegant sword strike | Fast approach → sweeping slash rotation → elegant settle | ~0.84s |
| **King** | Heavy dignified strike | Slow deliberate approach → strong lean → single slam → hold pose | ~1.05s |

### Projectile System
- **`ProjectileController`** — Reusable Node3D. No physics body. Tween-based arc or straight trajectory.
- The bishop fires a cyan orb with a halo, two animated torus rings, an omni light and a 40-particle trail.
- The rook launches three arrows at 0, 50 and 100 ms with lateral offsets of −0.4, 0 and +0.4. Each has a shaft, steel tip and three fins. The first impact starts the defender reaction.
- One orb and three arrows live under the board's VFX controller. Each releases its callback at impact, stops the trail and returns to the pool after the particles expire.

### Defender Reaction System
- **`DefenderReaction`** — Two reaction types: `PHYSICAL_MELEE` (low arc tumble) and `RANGED_IMPACT` (high upward burst).
- Shared across all attacker types. No 6×6 combination explosion.

### Promotion Safety
`CapturePresentationManager._determine_attacker_type()` detects `PROMOTION` move type and hardcodes `PAWN` as the choreography selection, ensuring a promoting pawn always plays the Pawn attack animation even after `moving_piece.type` has been mutated to the promoted type.

### En Passant Support
`CaptureContext` uses `move.captured_piece.position` (not `move.to_position`) to compute `defender_world`. All choreographies target the actual captured pawn position, not the destination square.

### Audio Integration
Movement and combat use the SFX bus. The knight charge starts at takeoff. Approach cues precede one wooden contact at the defender’s square, including en passant and the main arrow of each volley. The shared reaction selects among three takes without consecutive repeats. The old metal, punch, explosion and tumble impacts are silent.

### VFX Additions (VFXController)
- `play_magical_impact_vfx()` — Blue-purple arcane burst for Bishop
- `play_physical_impact_vfx()` — Heavy sparks/dust for Rook
- `play_power_up_flash()` — Light pulse for cast/activation (Bishop + Rook)
- `play_camera_shake()` — Subtle pivot shake per impact strength

### Chess Core Modifications
**None.** Zero modifications to `BoardState`, `ChessPiece`, `ChessMove`, `MoveGenerator`, `MoveExecutor`, `ChessRules`, `GameHistory`, or `ChessGame`.

### Asset Licensing
See `licenses/ASSET_SOURCES.md` for asset credits and `licenses/STOCKFISH_LICENSE.md` for external process isolation. This pass adds no external assets.

## 19. Godot 4.8 presentation and lifecycle

The Windows development build uses Godot 4.8 dev7 and Forward+. The project targets 60 FPS. Balanced is the default graphics preset. It renders 3D at 85% resolution with FSR upscaling and uses the board's directional shadow. Performance drops the 3D scale to 67% and disables glow. High restores native-resolution 3D, 2× MSAA, ambient occlusion, depth of field on the title and local torch shadows. The UI stays at the viewport's resolution across all presets.

### Coordinates and materials

- `PieceController` extracts the original `board_low` mesh and twelve piece meshes from `assets/models/pieces/scene.gltf` in one pass, then frees the temporary scene. The board, complete raised frame and pieces retain their imported materials and texture maps.
- `BoardView` identifies the four vertices of the recessed playing bed by its lower-left UV island. It scales that bed to 16 × 16 and centers it at (7, 0, 7). The bed spans −1 through 15 on X and Z. Each logical center is (2 × file, 0, 2 × rank). Individual seams retain the source artwork's texel variation. The plinth meets the transformed bottom of the board.
- The perspective camera pulls back during each local turn. Looking toward +Z projects +X left, so `board_view.gdshader` reflects the 3D image before the HUD. `pick_square()` reverses that reflection before intersecting Y = 0. Coordinate text follows the raised frame. VS AI keeps the human side near. Hold the right mouse button and drag to inspect the pieces at a different pitch and yaw. Release to ease back into the playing view.
- All six models share a scale of 1.26 / 26.506 at square size 2. The measured base width and height in world units are below. The raw knight faces +Z, so White rests at zero yaw and Black at π. Each mesh uses its rotated bottom-center offset.

| Piece | Maximum base span | Height |
| --- | ---: | ---: |
| Pawn | 0.92 | 1.69 |
| Rook | 1.26 | 1.98 |
| Knight | 1.24 | 2.17 |
| Bishop | 1.21 | 2.30 |
| Queen | 1.23 | 2.54 |
| King | 1.24 | 2.75 |

- Depth-tested unshaded markers share a plane. The last move sits at 0.01 and legal moves and selection at 0.015. Each tray spans two files of eight slots with spacing 2. Its top is at Y = 0. Captures fill the inner file first.
- Eight reusable bursts share spark, dust and flare resources. The VFX controller submits particle and projectile materials under the table during startup.

### The great hall

`EnvironmentManager` owns the world environment, the table and the trays. The directional key and fill, candle pools on the table and tray lights illuminate layer 1. The room uses layer 2 and its own light masks. This keeps the original pieces and board legible when the torchlight changes. The scene retains the original exposure, ambient fill, SSAO, fog and glow.

`hall_fittings.gd` builds the four walls around the table. Each gallery shares a mesh set with clustered columns, nested arch mouldings and a leaded window. The shields in front of the crossed greatswords carry the same crown motif as the folded pennants. Four static armour displays share a suit, helm and halberd. At about 9.5 units per metre each suit stands 1.8 metres tall. The floor is at −16.5 and the steps rise to a landing under the hardwood table. Scenery has no collision or picking code.

Each seven-branch candelabrum shares visibility bounds with its stem and moving flames. The title scene retains its own flame material. Eight wall sconces have separate flicker phases. Only the four facing the players cast local shadows. Each corner shares a light between its two weapon racks. Stone, paving and hardwood use triplanar projections of scanned colour, normal and packed occlusion/roughness maps. Plate uses the original UV maps with a roughness adjustment to soften highlights.

The six custom modules in `assets/environments/keep/` are baked assets. To edit the geometry, run `python tools/environment/build_keep.py` from the repository root with NumPy installed, then reimport in Godot. Node names identify the finish applied by the script. Players need only the exported game. See [asset sources](../licenses/ASSET_SOURCES.md) for the third-party meshes and scans.

### Match and menu state

The move signal supplies the authoritative piece references. BoardView updates their old keys in one pass. Capture completion waits for both the attacker's settle and the defender's tray landing. Restart removes piece nodes with their bound tweens, cancels the camera turn and pending AI delay, stops audio and clears pooled effects. Stockfish starts only for VS AI. A stopped UCI search must return its bestmove before another request begins.

The Preferences autoload applies Master, Music, SFX, window mode, graphics quality and VSync at startup. The menu previews changes immediately and saves to `user://settings.cfg` on Back, Escape or window close. Fullscreen uses exclusive mode. Borderless uses Godot's native fullscreen mode. Pause owns its settings overlay. Escape closes the topmost overlay, and canceling promotion leaves the position unchanged.

### Title scene and audio

The main menu, setup and standalone settings share `menu_backdrop.tscn`. Its camera looks across the original glTF board at the two king meshes. The candle lights, focus falloff and camera motion run in real time. The crown and action ornaments are drawn with Godot controls. Settings opened from Pause skips the entire backdrop so the active match keeps its camera and environment.

The `Soundscape` autoload owns one looping Music player and two short SFX voices for menu actions. Music continues under overlays and fades from −8 dB in menus to −15 dB during play. Headless runs skip music playback. Window close and Quit share the fade and shutdown path. The editable arrangement and wooden contact synthesis are in `tools/audio/render_chamber.py`. Runtime builds only need the imported audio files.

`AudioController` plays spatial SFX on the board. Its transform mirrors the camera's horizontal axis to match the reflected 3D image. A normal move plays one wooden contact at the end of the movement. Castling uses the king's landing. The six capture choreographies share a single contact cue through `CaptureChoreographyBase._defeat()`.

### Verification

Use `run_tests.bat` for the eleven headless scripts. Override `GODOT` with the absolute console executable path on another machine. On a clean checkout import the project first. Run these additional scenes from the project root with the same executable.

| Arguments | Checks |
| --- | --- |
| `--headless res://tests/integration/board_checks.tscn` | Geometry, picking, markers, footprints and slots |
| `res://tests/integration/combat_checks.tscn` | Both colors, six attackers, interrupted volleys and casts, frame times and orphan counts |
| `res://tests/integration/combat_checks.tscn -- --stockfish` | Same captures through the external Windows engine |
| `res://tests/integration/flow_checks.tscn -- --test-settings` | Menu navigation, display modes, special moves, results, pause and AI resume |
| `res://tests/integration/flow_checks.tscn -- --test-settings --reload` | Relaunch and verify the isolated preferences saved by the preceding run |

The board checks verify the imported mesh, four recessed corners, original materials, projection, tray framing through the orbit, right-button inspection, automatic camera return and spatial audio placement from both seats. The combat scene also checks that no active tweens or orphan nodes remain after exiting during an arrow volley. It accepts `--profile` after the argument separator to disable VSync and raise its temporary cap to 120 FPS. Check the console for errors and the final completion message. The flow tests use `.godot/test-settings.cfg` and require Stockfish.

### Threefold repetition

Each history snapshot stores the number of recorded positions. Restoring a simulation keeps the initial position and all committed moves, while undoing a recorded position trims only the keys added after its snapshot. Repetition keys distinguish the side to move, the pieces, castling rights and legally available en passant captures. The raw en passant target remains available for FEN. The draw tests cover repeated legal queries, rejected moves, nested restoration, two knight cycles from both sides and an absolutely pinned pawn.
