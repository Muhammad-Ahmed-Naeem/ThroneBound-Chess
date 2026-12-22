# Thronebound Chess — Asset Sources & Licenses

## Milestone 12 — Signature Combat System Audio Assets

---

### 1. Kenney Impact Sounds

**Asset:** Impact Sounds  
**Creator:** Kenney (Kenney.nl)  
**Source URL:** https://kenney.nl/assets/impact-sounds  
**License:** CC0 1.0 Universal (Public Domain Dedication)  
**Commercial use permitted:** Yes — fully public domain, no restrictions  
**Attribution required:** No (attribution appreciated but not required)  
**Modification permitted:** Yes  
**Redistribution requirements:** None  

**Files used from this pack:**

| Project Filename | Original Filename | Purpose |
|-----------------|------------------|---------|
| `piece_contact_0.wav` through `piece_contact_2.wav` | `impactWood_light_000.ogg` through `impactWood_light_002.ogg` | Three wooden capture takes. Mixed with original synthesized contact, recoil and reflections by `tools/audio/render_contacts.py` |
| `sword_impact.ogg` | `impactMetal_heavy_000.ogg` | Queen/King sword contact |
| `spear_thrust.ogg` | `impactPunch_heavy_000.ogg` | Pawn spear thrust contact |
| `arrow_impact.ogg` | `impactWood_heavy_000.ogg` | Rook projectile impact |
| `horse_charge.ogg` | `footstep_wood_000.ogg` | Knight charge sound |
| `spell_impact.ogg` | `impactBell_heavy_000.ogg` | Bishop magical impact |

The original sword, spear, arrow and spell impact files remain archived. Only the new wooden takes play at contact.

**Download date:** 2026-09-03

---

### 2. Kenney RPG Audio

**Asset:** RPG Audio  
**Creator:** Kenney (Kenney.nl)  
**Source URL:** https://kenney.nl/assets/rpg-audio  
**License:** CC0 1.0 Universal (Public Domain Dedication)  
**Commercial use permitted:** Yes — fully public domain, no restrictions  
**Attribution required:** No (attribution appreciated but not required)  
**Modification permitted:** Yes  
**Redistribution requirements:** None  

**Files used from this pack:**

| Project Filename | Original Filename | Purpose |
|-----------------|------------------|---------|
| `sword_swing.ogg` | `knifeSlice.ogg` | Queen/King sword swing |
| `arrow_launch.ogg` | `drawKnife1.ogg` | Rook projectile launch |
| `spell_cast.ogg` | `metalClick.ogg` | Bishop spell cast charge |

**Download date:** 2026-09-03  

---

### 3. Chess Set 3D Model (Pre-existing, Milestone 8)

**Asset:** Chess Set  
**Creator:** Tomas Dvorak (Sketchfab: Tomas_Dvorak)  
**Source URL:** https://sketchfab.com/3d-models/chess-set-df8d1bd2836a42718c2212fbe93702fb  
**License:** Sketchfab Standard License  
**Commercial use permitted:** Yes — "use worldwide, on all types of media, commercially or not, and in all types of derivative works"  
**Attribution required:** Per Sketchfab Standard terms  
**Where used:** `res://assets/models/pieces/scene.gltf`  

---

### 4. OpenGameArt Sword Sounds

**Asset:** 20 Sword Sound Effects (Attacks and Clashes)  
**Creator:** starninjas  
**Source URL:** https://opengameart.org/content/20-sword-sound-effects-attacks-and-clashes  
**License:** CC0 1.0 Universal (Public Domain Dedication)  
**Commercial use permitted:** Yes — fully public domain, no restrictions  
**Attribution required:** No (attribution appreciated but not required)  
**Modification permitted:** Yes  
**Redistribution requirements:** None  

**Files used from this pack:**

| Project Filename | Original Filename | Purpose |
|-----------------|------------------|---------|
| `defeat_clash.ogg` | `sword_clash.1.ogg` | Former defeat sound, archived |

## Original chamber music and foley

This project contains an original 32-bar score (`assets/audio/royal_chamber.ogg`, 87.36 seconds, 44.1 kHz stereo) and three synthesized wooden contact cues (`piece_settle.wav`, `ui/focus.wav`, `ui/confirm.wav`). The sounds were synthesized for Thronebound Chess from oscillators, filtered noise and simulated room reflections. No external recordings, sample libraries or third-party compositions were used. The editable arrangement and synthesis code live in `tools/audio/render_chamber.py`. The Python dependencies and Ogg encoder are offline development tools only. The original ambient and button WAVs remain archived and unused.

## The Keep — environment sources

Only the surroundings use these assets. All source files below are dedicated to the public domain under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). The publishers explicitly permit commercial use, adaptation and redistribution. No game assets from the visual reference are included.

| Publisher and source | Project files under `assets/environments/keep/` | Integration |
| --- | --- | --- |
| Mint [Medieval Knight Armor](https://mint.gg/free-3d-models/medieval-knight-armor) | `suit.glb` and `suit_*` | Static plate suit with separate PBR maps |
| Mint [Medieval Knight Helmet](https://mint.gg/free-3d-models/medieval-knight-helmet) | `helm.glb` and `helm_*` | Removed stand, fitted to gorget |
| Mint [Medieval Halberd](https://mint.gg/free-3d-models/medieval-halberd) | `halberd.glb` and `halberd_*` | Polearm for the armour displays |
| Mint [Claymore Greatsword](https://mint.gg/free-3d-models/claymore-greatsword) | `greatsword.glb` and `greatsword_*` | Wall-mounted weapons |
| Mint [Antique Brass Candelabra](https://mint.gg/free-3d-models/antique-brass-candelabra), based on Poly Haven [Brass Candleholders](https://polyhaven.com/a/brass_candleholders) | `candles.glb` and `candles_*` | Detached original static flame planes and fitted animated flames |
| Poly Haven [Medieval Blocks 03](https://polyhaven.com/a/medieval_blocks_03) | `medieval_blocks_03_*` | Masonry |
| Poly Haven [Stone Floor](https://polyhaven.com/a/stone_floor) | `stone_floor_*` | Flagstones |
| Poly Haven [Wood Table Large](https://polyhaven.com/a/wood_table_large) | `wood_table_large_*` | Hardwood |

Each Mint source page lists its file-specific CC0 dedication. [Poly Haven's asset license](https://polyhaven.com/license) covers the 1K diffuse, OpenGL normal and packed AO/roughness/metallic maps. Original embedded model textures were externalized to keep one copy per texture. The library models are static. All display arrangements, architectural geometry and heraldry are project-specific.
