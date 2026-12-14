# PRIMATE RUSH

A desktop-only, first-person climbing and tag game built around **two independently
controlled hands**. No VR, no motion controllers, no headset: mouse and keyboard only.

Built with **Godot 3.5** (GLES2 renderer), GDScript 3, ENet multiplayer on port 7777,
up to 10 players.

---

## 1. Required Godot version

* **Godot 3.5.x** (3.5.3 recommended). The project uses Godot 3 APIs only:
  `KinematicBody`, `Spatial`, `MeshInstance`, `CollisionShape`, `NetworkedMultiplayerENet`,
  `ConfigFile`, `SpatialMaterial`.
* It will **not** open in Godot 4 without conversion. Do not convert it.

## 2. Importing the project

1. Download the Godot 3.5.3 editor (Standard, not Mono).
2. Open Godot, choose **Import**, and select `PRIMATE_RUSH/project.godot`.
3. Press **Import & Edit**. The first import converts the audio and font assets
   (a few seconds).
4. Press **F5** (or the Play button) to run.

If you prefer the command line:

```
godot --path PRIMATE_RUSH
```

## 3. Running the game

The main scene is `scenes/main/Main.tscn`.

* **PLAY** – offline match; choose map and mode.
* **HOST GAME** – create an ENet server.
* **JOIN GAME** – connect to an IP and port.
* **PRACTICE** – straight into Casual mode on the Forest map.
* **COSMETICS** – name, body color, hats, glasses, head items, extras.
* **SETTINGS** – resolution, display mode, VSync, quality, shadows, view distance,
  FPS limit, mouse sensitivity, camera smoothing, four audio buses.
* **CREDITS** – asset provenance.
* **QUIT** – exits to desktop.

## 4. Controls

### Camera
| Input | Action |
| --- | --- |
| Mouse | Look (mouse X turns the body, mouse Y pitches the head) |
| Esc | Pause menu |
| F1 | Performance panel |

Vertical look is clamped to -85° / +85°. Default sensitivity is 0.0025 rad per pixel
and is adjustable in Settings.

### Left hand
| Input | Action |
| --- | --- |
| W / S | Hand forward / backward |
| A / D | Hand left / right |
| Q / E | Hand down / up |
| Left mouse | Grip / plant |

### Right hand
| Input | Action |
| --- | --- |
| Up / Down arrow | Hand forward / backward |
| Left / Right arrow | Hand left / right |
| Page Down / Page Up | Hand down / up |
| Right mouse | Grip / plant |

### Other
| Input | Action |
| --- | --- |
| Space | Jump (from the floor, or from a hand contact) |
| Shift | Crouch |
| R | Respawn |
| Tab | Player list |

### How the movement works
* Both hands are always free-moving targets clamped to a 1.65 m arm reach.
* Grip a surface and the hand sticks to it.
* **Stroke a planted hand sideways or up/down to drag your body the other way.** Climbing
  a wall is: grip, hold Q (hand down), and your body rises.
* Push the hand *into* a surface to push your body away from it (wall push).
* Pull the hand *off* a surface to drag yourself toward it.
* When an arm reaches full extension the hand re-grips a nearby hold automatically, so
  keyboard climbing keeps flowing. Releasing the grip always drops that hand only.
* With no hand planted the hands only steer 15% of your momentum, which is what makes
  the air feel floaty but not controllable: you are meant to grab things.

## 5. Hosting a server

1. **HOST GAME**.
2. Set the room name, map, mode, maximum players (2-10), private toggle and port
   (default 7777).
3. **CREATE ROOM** opens the lobby. Share your LAN IP with the other players.
4. **START MATCH** begins the round for everyone.

Hosts are authoritative: teams, infection events, round start/end and respawns are
decided by the server. Clients send their own movement at 20 Hz; the server rejects
implausible jumps.

For internet play, forward UDP 7777 on the router.

## 6. Joining a server

1. **JOIN GAME**.
2. Enter the address (`192.168.1.20`, or a public IP/hostname) and the port.
3. **CONNECT**. Progress and errors appear under the fields.
4. **CANCEL** aborts a connection attempt.

## 7. Changing settings

Settings apply immediately and are saved to `user://settings.cfg`
(`%APPDATA%\Godot\app_userdata\PRIMATE RUSH\settings.cfg` on Windows).

The file also stores your name, body color, equipped cosmetics, audio volumes and last
map/mode. If it is ever corrupted, the game keeps a copy at `user://settings.corrupt.cfg`
and rebuilds a clean one instead of deleting your file.

## 8. Windows build

A pre-built Windows executable is included in `build/`:

* `build/PrimateRush.exe` - the 64-bit Windows binary
* `build/PrimateRush.pck` - the game data; keep it next to the .exe

Double-click `PrimateRush.exe`. To rebuild it yourself:

## 8b. Exporting a Windows executable

1. Install the Godot 3.5.3 **export templates** (Editor → Manage Export Templates →
   Download and Install).
2. Project → Export → Add… → **Windows Desktop**.
3. Set the export path (for example `build/PrimateRush.exe`), keep *Embed PCK* on if you
   want a single file, and press **Export Project**.

The project uses GLES2, so it runs on low-end integrated GPUs.

## 9. Project layout

```
PRIMATE_RUSH/
  project.godot            Godot 3.5 project
  scenes/                  main, player, maps, ui, game_modes, cosmetics, game
  scripts/                 player, networking, game_modes, ui, systems, utilities, maps, game, cosmetics
  assets/                  audio (recorded CC0), fonts (Roboto), materials
  tests/                   movement, physics and visual test scenes
```

## 10. Tests

Run the automated movement suite:

```
godot --path PRIMATE_RUSH res://tests/MovementTests.tscn
```

It drives the real player scene with real input actions and real physics and prints
PASS/FAIL for 21 checks (independent hand movement, reach clamp, wall planting, pulling,
climbing, dual grip, independent release, jumping, high-speed collision, respawn).

`tests/VisualCapture.tscn` loads the real game and writes screenshots of the menu, the
cosmetics screen and all three maps to `/tmp/shots/` (Linux) for visual review.

## 11. Known limitations

* **Movement feel is tuned for keyboard, not motion controllers.** Strokes are constant
  velocity while a key is held, and the hand re-grips automatically at full extension.
* **No dedicated servers.** The host's machine runs the session; if the host leaves, the
  session ends.
* **No LAN server browser.** Direct IP only (the "private room" toggle is stored but there
  is no discovery service).
* **No dedicated anti-cheat.** The server validates speed and ownership, but a modified
  client can still lie about position within the allowed tolerance.
* **Audio:** all audio is recorded CC0 material (see LICENSES.md): 16 Kenney one-shot
  effects plus four OpenGameArt beds (forest, caves, city, menu music). The beds were
  converted to mono 32 kHz Vorbis for size; the city bed and the menu loop are crossfaded
  at the loop point because the source recordings were not authored as seamless loops.
  Nothing in the build is synthesised.
* **No Steam integration, no matchmaking, no voice chat.**
* **Cosmetics attach to the head anchor**; in first person your own hat is not drawn
  (your head is the camera). Other players see it, and the Cosmetics screen previews it.
* **One animation set** shared by all characters (procedural, no skeletons).
