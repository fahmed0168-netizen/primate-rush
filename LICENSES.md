# PRIMATE RUSH — licences and asset provenance

## Engine
Godot Engine 3.5.3 — MIT licence — https://godotengine.org/license
The exported game includes the Godot runtime; its licence text ships with the export.

## Code
All GDScript in this project was written for PRIMATE RUSH. No third-party code,
no Gorilla Tag code, and no decompiled or copied game logic.

## Models and textures
Every mesh is generated in code from Godot primitives (boxes, cylinders, spheres,
prisms) by `scripts/maps/map_builder.gd`, the map scripts, `scripts/player/player_animation.gd`
and `scripts/cosmetics/cosmetic_models.gd`. There are no imported 3D models and no
external textures. Everything is original to this project.

## Audio
**Recorded effects** — Kenney (https://kenney.nl), CC0 1.0 Universal (public domain):
Impact Sounds, UI Audio, Digital Audio and Music Jingles packs. Files in `assets/audio/*.ogg`,
renamed to their in-game role:

| In-game | Kenney file | Pack |
| --- | --- | --- |
| hand_wood | impactWood_medium_000 | Impact Sounds |
| hand_stone | impactPlate_heavy_001 | Impact Sounds |
| hand_metal | impactMetal_light_002 | Impact Sounds |
| hand_grass | footstep_grass_001 | Impact Sounds |
| hand_release | impactSoft_medium_003 | Impact Sounds |
| land | footstep_concrete_001 | Impact Sounds |
| jump | footstep_wood_002 | Impact Sounds |
| ui_hover | rollover2 | UI Audio |
| ui_click | click2 | UI Audio |
| ui_back | switch2 | UI Audio |
| infect | lowDown | Digital Audio |
| round_start | pepSound3 | Digital Audio |
| round_end | jingles_HIT04 | Music Jingles |
| player_join | highUp | Digital Audio |
| player_leave | highDown | Digital Audio |
| respawn | phaseJump3 | Digital Audio |

**Ambience and menu beds** - OpenGameArt (https://opengameart.org), all CC0 1.0 Universal:

| In-game file | Original | Author | Page |
| --- | --- | --- | --- |
| amb_forest.ogg | Forest Ambience | tinyworlds | https://opengameart.org/content/forest-ambience |
| amb_caves.ogg | Loopable Dungeon Ambience | jaggedstone | https://opengameart.org/content/loopable-dungeon-ambience |
| amb_city.ogg | Busy but Calm Street | skylethefrench | https://opengameart.org/content/busy-but-calm-street |
| music_menu.ogg | Simple menu/background music loop | polosik | https://opengameart.org/content/simple-menubackground-music-loop |

Each was converted to mono Vorbis at 32 kHz for size; the recordings themselves are unedited.

## Font
Roboto (Regular, Bold) — Apache License 2.0 — https://github.com/googlefonts/roboto
Used for all UI text via `assets/fonts/`.

## Trademarks
PRIMATE RUSH is an original game. It is **not** affiliated with, endorsed by, or derived
from Gorilla Tag, Another Axiom, or any of their assets, maps, branding or source code.
No Gorilla Tag content is used anywhere in this project.
