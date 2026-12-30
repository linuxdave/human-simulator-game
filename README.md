# The Human Simulator

**A ridiculous physics sandbox. A whole world of things to discover.**

Be a Human. Lick traffic cones. Fly a helicopter. Dress up your character, paint your home, meet friendly characters, discover mysterious creatures, and explore a sprawling cartoon world — alone or beside a friend in local split-screen.

![The Human Simulator — native gameplay](docs/media/gameplay.webp)

[Watch the 21-second cinematic gallery](docs/media/gameplay.mp4) · [Visual credits](docs/media/VISUAL-CREDITS.md)

Authentic in-engine imagery: v0.24.0 city photographs and v0.22.0 moving gameplay footage of other districts, across weather, time of day and islands. The city stills have gentle editorial camera moves; these are not performance measurements.

## Play the public edition

**Windows x64 · Version 0.26.0 · Early playable preview · Godot 4.8**

[Download the Windows installer](https://github.com/linuxdave/human-simulator-game/releases/latest/download/Human-Simulator-Setup.exe)

[Release notes, checksum and all downloads](https://github.com/linuxdave/human-simulator-game/releases/latest)

1. Download the public edition installer.
2. Run it and follow the installation wizard. This edition uses a separate install folder and compatible save namespace.
3. Launch **Human Simulator** in the **Human Simulator Public** Start menu folder. Existing public installs keep a **Previous Version** shortcut when available.

Windows 10/11 64-bit and a GPU supporting Godot Forward+ (Vulkan/D3D12) are required. A dedicated gaming GPU is recommended. No service account or internet connection is required to play after installation. Use Settings to choose graphics quality. This is an unsigned community preview; verify it came from the official release and compare the supplied SHA-256 before running it.

## New in v0.26.0: Friends, shops and spectacular crashes

Meet Otto and friends as six detailed shopkeepers in New Nibbling. Each has a personal storefront, a special activity and a stamp to collect: sour candy, hats, bin bowling, haircuts, deliveries and robot repair. Look for their custom billboards on the way into the city.

Now the streets react to your driving: bins spill rubbish, café furniture tumbles, hydrants spray and cars accumulate dents, steam and smoke. A wreck throws its occupants clear for a brief comic knockout before they get back up. The three new helicopters can also crash and eject their riders. Hidden simulation work now sleeps when neither player is nearby, without lowering render quality.

| Meet the shopkeepers | Drive a little too enthusiastically |
|---|---|
| ![V26 friends in New Nibbling shops](docs/media/v26-friends-shops.jpg) | ![V26 crash and recovery sequence](docs/media/v26-crash-sequence.jpg) |
| ![V26 storefronts in daylight and at night](docs/media/v26-shops-day-night.jpg) | ![V26 destructible market clutter](docs/media/v26-market-chaos.jpg) |

*Actual in-engine V26 gameplay and preview renders. The original RTX 3090 family-build benchmark at 3440×1440 High measured 54 → 75 FPS in the city drive and 33 → 47 FPS in local split-screen. Hardware and settings vary; the repaired release's startup shader preparation was separately tested for first-use stalls.*

## Previously in v0.25.0: The Unplace

Something very strange is hiding in the woods. Find a door into an entirely separate, surreal world of towering inhabitants, bizarre jobs, original analog-synth music, and things that seem to belong in a lost television program. The path is yours to discover.

The drive to New Nibbling also has seven custom billboards, painted road signs, a working drawbridge with traffic that waits, and a boat that can sail through the open span. If you time it right, jump across in a car. Both players can explore independently, including one in The Unplace while the other stays on the mainland.

| The Unplace | The drawbridge |
|---|---|
| ![Actual gameplay in The Unplace](docs/media/v25-unplace.jpg) | ![Actual gameplay on the city drawbridge](docs/media/v25-drawbridge.jpg) |

*Actual V25 in-engine images. The existing motion gallery below shows earlier chapters of the game.*

## A world built for discovery

| Explore | Make trouble | Make it yours |
|---|---|---|
| Old town, seafront, farmlands, jungle and city | Long-tongue physics, rideable animals and vehicles | Hats, shirts, trousers, shoes, glasses and more |
| Skyscrapers with physical elevators and rooftop helipads | Driveable cars, moving traffic, helicopters and boats | Independent outfit colors and pet companions |
| Minimap with three zoom levels and mission targets | Giant ocean creatures and a nighttime forest guardian | Paint your house inside and out |

### See the world

| New Nibbling market at night | Old Nibbling after dark |
|---|---|
| ![New Nibbling market lane at night](docs/media/new-nibbling-night.webp) | ![A snowy town square at night](docs/media/snow-village.webp) |
| **New Nibbling market lane — v0.24** | **Winter in the village** |
| ![A snowy home and its companion](docs/media/snow-home.webp) | ![Sunny Farm Island](docs/media/farm-clear.webp) |
| **Snowy morning at home** | **Clear skies on Farm Island** |
| ![Golden light at the jungle lagoon](docs/media/jungle-dusk.webp) | ![Central Snack park at night](docs/media/central-snack-night.webp) |
| **Jungle at golden hour** | **Central Snack at night — v0.24** |
| ![Number Two Works](docs/media/sewage-works.webp) | ![Trash heaps on Mount Stinkmore](docs/media/dump-detail.webp) |
| **The Number Two Works** | **Mount Stinkmore** |
| ![Central Snack in the snow](docs/media/central-snack-snow.webp) | ![The candy shop](docs/media/city-candy-shop.webp) |
| **Winter in Central Snack — v0.24** | **Candy shop — v0.24** |
| ![Winter market lane](docs/media/city-winter-market.webp) | ![Walk-in arcade](docs/media/city-arcade.webp) |
| **Snowy market — v0.24** | **Arcade — v0.24** |

### What's new in v0.24.0

- Organic city blocks, curved streets, new waterfront, Central Snack park and detailed trees.
- Twelve enterable shops, interactive street toys, four new jobs and thousands of rendered details.
- Winter weather throughout New Nibbling, improved night lighting and a rebuilt minimap.
- Predictive camera collision correction, verified on Windows with an RTX 3090.

### Previously in v0.23.0

- **New Nibbling:** rebuilt city blocks, shops, signs and traffic, with the city connected to the landfill and sewage works.
- Closed cliffs, caves, mounted signage, better camera collision and more reliable save migration.
- Directional shadow flicker repaired without reducing graphics quality; more controlled Enormouth encounter and flume lighting.

### Also included from v0.22.0

- **Mount Stinkmore and Number Two Works:** a sprawling landfill, recycling hall and sewage plant across a new truck bridge.
- Three jobs with clothing prizes for both players, the Dookie Meter, the Log Flume, golden plungers, Loohenge, and heaps of silly interactive trash.
- Solid cliffs, an explorable illuminated cave, improved camera collision, mounted signs and repaired terrain (v0.21.1).
- Adaptive soundtrack layers that fade into adventures or soften underground, using the full original song.
- Tidecrown remains disabled pending further graphics testing; the older ocean encounter remains in the game.

Original soundtrack **Sun Silence of the Spin Trail**, by **David & Otto**, included with the game by authorization, alongside original creature and environmental sound effects. Existing compatible save progress is retained.

## Early-preview notes

**Visual safety notice:** This preview includes bright effects and camera movement. V24's original abrupt camera cuts were repaired and targeted covered RTX tests passed. Some passing contrast, a brief object pop, and rare camera jumps remain possible; the flume may produce rapid transitions on Ultra. This is not exhaustive photosensitivity testing. Slow look speed is recommended; Tidecrown remains disabled. Avoid flashing imagery if sensitive to it.

This is a growing playable prototype, not a finished commercial release. The matching V26 family runtime passed targeted RTX 3090 tests for crashes, ejection, shops, save migration, and waking distant simulation for both players. The public installer uses the established offline packaging and excludes the private updater. The family runtime and public installer are not separately benchmarked; graphics quality and gameplay are retained. There is a small reference-release warning at shutdown. Ultra and other graphics configurations have not been exhaustively tested. It has been exercised by native automated gameplay regressions, but not every Windows graphics card, controller combination, or collision edge case has been tested. Performance depends on hardware and graphics settings; no particular frame rate is promised. Multiplayer is local split-screen, not networked multiplayer.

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
