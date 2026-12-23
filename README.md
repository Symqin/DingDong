# Ding Dong

> *Don't open the door.*

A first-person 3D horror game made with **Godot 4.7.2**. You are home alone on a rainy night. Mom won't be back until three. Then the doorbell rings, and whoever is standing outside wants to play hide and seek.

**The game itself is in Indonesian.** The [in-game words](#in-game-words) below cover what you need to play.

![Main menu](docs/menu.jpg)

## Download and play (Windows)

1. Go to [**Releases**](https://github.com/Symqin/DingDong/releases/latest) and download `DingDong-v1.1.1-windows.zip`.
2. Extract it and run `DingDong.exe`. No installation needed.
3. If Windows SmartScreen shows a warning, that is because the file is not digitally signed. Choose **More info**, then **Run anyway**.

## Download and play (Android)

1. On your phone, download `DingDong-v1.1.1-android.apk` from [**Releases**](https://github.com/Symqin/DingDong/releases/latest).
2. Open the file. If asked, allow installs from this source.

Requires Android 7 or later, a 64-bit (arm64) processor, and Vulkan support. The game asks for no permissions.

The Android version has only been tested on an emulator so far. If something goes wrong on your phone, please report it in [Issues](https://github.com/Symqin/DingDong/issues).

![Touch controls on a phone](docs/hp.jpg)

Best played with headphones. If the game runs slowly, choose **Pengaturan > Grafis: Rendah** (Settings > Graphics: Low).

**Content warning:** jumpscares, images of blood, flickering lights and screen effects.

## Screenshots

| | |
|---|---|
| ![Peephole](docs/lubang_intip.jpg) | ![Hallway](docs/lorong.jpg) |
| ![Glinting fuse](docs/sekring.jpg) | ![Danger sign at the edge of the screen](docs/tanda_bahaya.jpg) |

## How to play

Press **?** in the main menu or on the pause screen to open the in-game version of this page (in Indonesian).

| Key | Action |
|---|---|
| W A S D | Walk |
| Shift | Run (drains stamina, noisy) |
| Ctrl / C | Crouch (quieter steps) |
| E | Pick up, use, open, hide |
| F | Second option, when there is one |
| Q | Flashlight |
| Space / right click | Hold your breath while hiding |
| Esc | Pause |

**On a phone:** drag your left thumb to walk (push past the circle to run) and drag on the right side to look around. The action buttons appear when they apply. The Back button pauses the game.

**Goal:** when the power goes out, find three fuses and fit them in the storage room. Then find the key in the parents' bedroom and escape through the back door in the kitchen.

**Signs**
- Golden glint: there is a fuse there. Fuse locations are random every time you play.
- Screen edges pulsing red: she is close. The reddest side is the direction she is in.
- Flickering lamps or dimming candles: she is near them.

**Staying alive:** hide before she sees you, hold your breath while she checks, and don't keep using the same spot. She remembers.

There are three endings, one of them secret.

### In-game words

| Indonesian | English |
|---|---|
| Mulai / Lanjut / Keluar | Start / Continue / Quit (or leave a hiding spot) |
| Pengaturan / Jeda / Kembali | Settings / Paused / Back |
| Grafis: Tinggi / Rendah | Graphics: High / Low |
| Pakai / Buka | Use / Open |
| Senter / Jongkok / Tahan napas | Flashlight / Crouch / Hold breath |
| Tenaga / Napas | Stamina / Breath |
| Sekring / Kunci / Gudang | Fuse / Key / Storage room |
| Sembunyi di lemari | Hide in the wardrobe |
| Matikan TV di ruang keluarga | Turn off the TV in the family room |

## Opening the project

1. Install [Godot 4.7.2](https://godotengine.org/download) or a later 4.7 release.
2. `git clone https://github.com/Symqin/DingDong.git`
3. In Godot, choose **Import**, select `project.godot`, then press **F5**.

Node names, scene names and code comments are in Indonesian.

## Changing the game in the editor

| To change | Open |
|---|---|
| House layout, walls, furniture | `scenes/house.tscn`, node `Navigasi/<room name>` |
| The shape of one piece of furniture (everywhere it is used) | `scenes/props/` |
| Fuse, battery, key and flashlight locations, patrol route | `scenes/house.tscn`, node `Titik` |
| The Guest's look / behavior | `scenes/characters/guest_model.tscn` / `scripts/guest.gd` |
| Flashlight and player camera | `scenes/characters/player.tscn` |
| Moonlight, fog, menu camera | `scenes/main.tscn`, `materials/lingkungan_malam.tres` |
| Menu text, UI layout, colors, fonts | `scenes/ui/hud.tscn`, `scenes/ui/tema.tres` |
| Materials and colors | `materials/` |
| Sounds | replace files in `audio/`, keeping the same names |
| Dialogue and story flow | `scripts/main.gd` |

- New furniture: drag a scene from `scenes/props` under a room. The Guest's paths are recalculated every time the game starts.
  Wardrobes, beds, lamps, candles and doors work right away, with no code.
- Boxes use the `BevelBox` node: change `Size` and `Bevel` in the Inspector. Their collision shape is a separate `Padat` node.
- "How to play" page (the ? button): node `CaraMain` in `scenes/ui/hud.tscn`. Fonts, colors and button styles: `scenes/ui/tema.tres`.
- Danger sign (red screen edges): node `EfekLayar` in `scenes/ui/hud.tscn`, parameters `threat_color` and `threat_strength` (0 = off). Its starting distance is in `_process` in `scripts/main.gd` (8 meters).
- Fuse glint: node `Bintang` in `scenes/items/sekring.tscn` (`reach` = visible distance, `idle` = brightness when not looked at). Its color is in `materials/kilau.tres`.
- Touch controls: button positions and sizes are in `scenes/ui/kontrol_sentuh.tscn`, look speed is `look_speed` on its root node. To try them on a computer, run the game with `-- --sentuh`.
- Graphics cost: node `Grafis` in `scenes/main.tscn` (resolution, rain, FPS threshold). New lamps and walls follow its rules automatically.
- Keep at least three fuse locations. After moving things around, run the tests to make sure everything can still be reached.

## Tests

`bash tests/run.sh` runs eight automated play tests in about a minute. If `godot` is not in your PATH, give its location: `G=/path/to/godot bash tests/run.sh`.

Touch control test: `godot --path . --rendering-method mobile --resolution 1600x720 res://tests/touch_test.tscn -- --sentuh <image folder>`.

Game running slowly? `tests/perf.tscn` measures FPS, and `tests/bobot.tscn` shows which parts cost the most. The command for each is at the top of its `.gd` file.

## Building the APK

Install the Android SDK and JDK 17, then export with the **Android** preset. Enter your own keystore in the Export window; Godot stores it in `.godot/`, which is not tracked by git.

`tools/` holds the scripts that first generated the scenes, textures and sounds. You don't need to run them again; running them with `--timpa` overwrites your edits.

## Credits

- **Inspiration:** the premise of the song "Hide and Seek" / "숨바꼭질" (Ho-ong-i, SeeU, 2012). Its lyrics, melody and recording are not used. This is a fan work and is not affiliated with the song's creators.
- **Guest model:** assembled and recolored from the [VRoid Studio sample models](https://opengameart.org/content/vroid-studio-cc0-models) by VRoid Project (pixiv), CC0. Details in `textures/tamu/KREDIT.txt`.
- **Door and wardrobe sounds:** [RPG sounds](https://opengameart.org/content/50-rpg-sound-effects) by Kenney, CC0. Details in `audio/KREDIT.txt`.
- **Fonts:** Nosifer (OFL 1.1), Special Elite and Rock Salt (Apache 2.0). Their licenses are in `fonts/`.
- **Engine:** [Godot Engine](https://godotengine.org), MIT.
- Developed with the help of [Claude Code](https://claude.com/claude-code).
