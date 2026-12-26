# The Human Simulator

**A ridiculous physics sandbox. A whole world of things to discover.**

Be a Human. Lick traffic cones. Fly a helicopter. Dress up your character, paint your home, meet friendly characters, discover mysterious creatures, and explore a sprawling cartoon world — alone or beside a friend in local split-screen.

![The Human Simulator — native gameplay](docs/media/gameplay.webp)

[Watch the 12-second gameplay preview](docs/media/gameplay.mp4) · [Visual credits](docs/media/VISUAL-CREDITS.md)

Authentic in-engine captures; staged camera angles, not performance measurements.

## Play the public edition

**Windows x64 · Version 0.20.0 · Early playable preview · Godot 4.8**

[Download the Windows installer](https://github.com/linuxdave/human-simulator-game/releases/latest/download/Human-Simulator-Setup.exe)

[Release notes, checksum and all downloads](https://github.com/linuxdave/human-simulator-game/releases/latest)

1. Download the public edition installer.
2. Run it and follow the installation wizard. This edition uses a separate install folder and compatible save namespace.
3. Launch **The Human Simulator Public Edition** from the Start menu.

Windows 10/11 64-bit and a GPU supporting Godot Forward+ (Vulkan/D3D12) are required. A dedicated gaming GPU is recommended. No service account or internet connection is required to play after installation. Use Settings to choose graphics quality. This is an unsigned community preview; verify it came from the official release and compare the supplied SHA-256 before running it.

## A world built for discovery

| Explore | Make trouble | Make it yours |
|---|---|---|
| Old town, seafront, farmlands, jungle and city | Long-tongue physics, rideable animals and vehicles | Hats, shirts, trousers, shoes, glasses and more |
| Skyscrapers with physical elevators and rooftop helipads | Driveable cars, moving traffic, helicopters and boats | Independent outfit colors and pet companions |
| Minimap with three zoom levels and mission targets | Giant ocean creatures and a nighttime forest guardian | Paint your house inside and out |

### See the world

| Fly above the city | Drive the streets |
|---|---|
| ![Helicopter above Muse City](docs/media/airborne-city.webp) | ![Driveable car](docs/media/city-road.webp) |
| **Rise above skyscrapers** | **Explore the city's roads** |
| ![Glass elevator](docs/media/glass-lift.webp) | ![Meet a garden gnome](docs/media/human-and-gnome.webp) |
| **Ride a real glass elevator** | **Find playful companions** |
| ![Jungle lagoon](docs/media/jungle-lagoon.webp) | ![Farm island](docs/media/farm-windmill.webp) |
| **Discover the far-off jungle** | **Visit the peaceful farms** |
| ![Ocean adventure](docs/media/ocean-adventure.webp) | ![City and nature](docs/media/gameplay-poster.webp) |
| **Watch out for huge creatures** | **Explore your own way** |

### What's new in v0.20.0

- Real road-following traffic: 14 AI cars and ten accessible parking bays.
- Drive, brake, reverse and ride as a passenger; local two-player exploration.
- Sixteen paired elevator systems with animated cabins and doors, connecting streets to rooftop landings.
- Context-sensitive control prompts, three minimap zoom levels, wardrobe and home customization, missions, giant encounters.
- Professional, recognizable menu pictograms and keyboard/controller support.

Original soundtrack **Sun Silence of the Spin Trail**, by **David & Otto**, included with the game by authorization, alongside original creature and environmental sound effects. Existing compatible save progress is retained.

## Early-preview notes

This is a growing playable prototype, not a finished commercial release. It has been exercised by native automated gameplay regressions, but not every Windows graphics card, controller combination, or collision edge case has been tested. Performance depends on hardware and graphics settings; no particular frame rate is promised. Multiplayer is local split-screen, not networked multiplayer.

## Controls

| Action | Keyboard and mouse | Xbox-style controller |
|---|---|---|
| Walk / look | WASD / mouse | Left / right stick |
| Run | Shift | RT / left stick press |
| Jump | Space | A |
| Tongue / grab / fling | Hold left mouse or F | LT / LB |
| Interact / board | E | X |
| Flop | Q | B |
| Wardrobe | Tab | Y |
| Menu select / back | Enter / Esc | A / B |
| Pause | Esc | Start |
| Add local player | 2 | View |
| Helicopter flight | WASD, Space, Q | Left stick, A, B |
| Map zoom / hide | Settings or map shortcuts | D-pad Up / Down |

## Build from source

1. Download [Godot 4.8](https://godotengine.org/download/) and the matching export templates.
2. Clone or download this public repository.
3. Import `project.godot` into Godot 4.8 and press F5 (run the project).
4. On Windows, run `Export.bat` to export the 64-bit game; on macOS or Linux, use `tools/export_windows.sh` to cross-export Windows. The public installer is offline; no account or private update infrastructure is required.

See [development notes](DEVELOPMENT.md), [changelog](CHANGELOG.md), [test instructions](TEST_REPORT.md) and [asset credits](ATTRIBUTION.md).

## Credits and use

This is a public-source edition, not a new blanket open-source license. Third-party assets retain their respective licensed rights and obligations, documented in [ATTRIBUTION.md](ATTRIBUTION.md) and [licenses/](licenses/). No license grant for the project's original code or assets is implied by public visibility.

Made for the joy of exploration, discovery and ridiculous physics.
