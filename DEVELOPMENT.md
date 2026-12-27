# The Human Simulator, native edition (0.18.0, Windows)

A third-person comedy sandbox for a parent and a young child, built as a normal Godot 4.8 project (Forward+; Vulkan, or Direct3D 12 where there is no Vulkan). It is separate from the browser game: its own folder, its own save, nothing shared but the ids of things you can own.

It is made for **Windows only**, since 0.16.0. The Mac app of 0.15.0 and the browser game stay as they are.

You are a round-faced, blue, long-limbed Human with an extremely long tongue. You live in a green house with a red roof above Great Nibbling Bay. Across the water in the east there is a farm, and in the north a jungle. Somebody keeps knocking on a manhole cover in the old street. From below.

## Open it

**If you just want to play**, install the Windows release using its normal setup program, then open The Human Simulator from the Start menu. Use Check for Updates when a new release package is available. The portable Windows archive can also be unzipped and launched using `Human Simulator.exe`.

**This folder** is the complete source.

1. Unpack it (see *The archive* at the end if Windows cannot). You get a folder called `human-simulator-native`.
2. Get Godot **4.8** for Windows from godotengine.org ("Godot Engine - Windows", not ".NET") and unzip it, for example into your Downloads folder.
3. Double-click **`Play.bat`**. It looks for Godot and starts the game with it; the first time it also gets the models and pictures ready, which takes a few minutes. It is a short text file, so you can read first what it does.

Or in the Godot editor: *Import*, pick `project.godot`, open, and press Play (F5).

Or from a command prompt:

```
cd human-simulator-native
set GODOT=C:\Users\you\Downloads\Godot_v4.8-stable_win64_console.exe
%GODOT% --headless --path . --import                     once, a few minutes
%GODOT% --path .                                         play
```

Nothing is downloaded and there are no plug-ins or native libraries. The game is GDScript and shaders only. The very first start prepares shaders, so give it a moment.

**If you already have the source of 0.16.0**, the small overlay is enough: copy what is in its `overlay` folder over a copy of that folder and say yes to replacing files. Nothing has to be deleted. `Play.bat` notices the new version and gets it ready.

## The white flicker, and how to check that it is gone

Up to 0.15.0 the picture could flash white, on the title picture too. What it was:

- **The rooms behind the windows** are worked out by a shader. For a window exactly at eye level, one of its sums went wrong by up to thirteen kilometres, and the light in that room became infinite, or no number at all. It takes a strip of the glass that is much thinner than one pixel, so mostly nothing happens.
- **FSR 2** moves the camera by a part of a pixel in every frame, eight different ways in turn. One or two of the eight hit that strip. So a camera that stands still got a few such pixels in every eighth frame or so.
- **The glow and the automatic exposure** look at the whole picture. One pixel like that is enough to make the glow flash round it, and one that is no number can make the exposure of the whole picture jump.

What was done, without turning anything down: the sum is right now; a few other shaders that could in theory do the same are safe against it; and before the scaler, the glow and the exposure get the picture, every view (title, game, wardrobe, both halves for two) is searched for such pixels, and they would take the colour of their neighbours. FSR 2, resolution, shadows, exposure, glow, mist and detail are as they were. A second, smaller flash is gone as well: after a change of size, quality or number of players the exposure used to start at its brightest.

**To check it on your own graphics card**, close other programs, then double-click `Check for flicker.bat` beside the game, or type `Play.bat check` here. The game opens by itself and measures every frame it really shows, on the graphics card: the title picture, standing and running, one player and two, at High and Ultra, **drawn as 0.15.0 did and as it is drawn now**; and also FSR 2 at 67 %, FXAA, MSAA 4x and FSR 1 at 75 %, and with the exposure held still. It takes about five minutes and ends by opening a folder:

| | |
|---|---|
| `report.txt` | Graphics card, driver, Vulkan or Direct3D, screen; one line for every case; the result at the end |
| `every frame.csv` | Every single frame: milliseconds, average red, green, blue and luminance, the jump from the frame before, how much of the picture flashed, broken pixels |
| `every case` | A picture of every way it is drawn now, to compare how they look |
| `biggest flash, ....jpg` | The frame before the worst flash and the flash itself, side by side |

**Do not display the graphics diagnostic tests to any player: older render paths can flash white.** Not for children, or for anybody who does not take flashing light well. The saved game is not touched. Useful extras after the name: `--quick` (only before and now), `--only title`, `--size 2560x1440` (in a window), `--frames 600`.

If something still flickers with your card, *Settings > Edges: MSAA* draws every frame by itself at the full size of the screen, with four samples for every edge and without older frames. It needs more of the graphics card than FSR 2 and turns nothing down.

## Make it into a game that needs no Godot

1. Once: in Godot, *Editor > Manage Export Templates > Download and Install*, for 4.8.
2. Double-click **`Export.bat`**. After some minutes the folder `build` holds the finished game: `Human Simulator.exe` and `Human Simulator.pck`, the check for flicker, a read-me file, the credits and the licences.

There are no DLLs to add, because the official 4.8 program needs only what comes with Windows. In the Godot editor the same is *Project > Export*, *Windows (64-bit)*, *Export Project*, without *Export With Debug*. `tools/export_windows.sh` makes the Windows game on a Mac or on Linux and packs it.

## Controls

| | Keyboard and mouse | Gamepad |
|---|---|---|
| Walk, look | W A S D, mouse | Left stick, right stick |
| Run | Shift | RT, or press the left stick |
| Jump; again in the air to flap | Space | A |
| Tongue: hold to stick and pull, let go to fling | Left mouse, or F | LT or LB |
| Use: open, zip, ride an animal or a scooter, set sail, say hello, dress up | E | X |
| Belly flop | Q | B |
| On a scooter or an animal: steer, faster, hop, get off | W A S D, Shift, Space, E | Left stick, RT, A, X |
| At the wheel of the ship: steer, more sail, tie up or let go of the wheel | W A S D, Shift, E | Left stick, RT, X |
| Helicopter: steer, climb, descend, enter/exit while landed | W A S D, Space, Q, E | Left stick, A, B, X |
| Wardrobe | Tab | Y |
| Select menu item / go back | Enter / Esc | A / B |
| Company: come along, or have a rest | G | RB |
| Camera behind you | V | Press the right stick |
| Pause and settings | Esc | Start |
| Music off and on | M | |
| Speed read-out, picture | F3, F12 | |

## Two can play

Press **2**, or **View** on a gamepad (Create, Share or minus on others), or choose *Two can play* in the pause menu. The picture is cut in half and the second player is the orange one. **1** ends it.

| There are | The first player, blue, left | The second player, orange, right |
|---|---|---|
| Two gamepads | One gamepad, or as below | The other gamepad, or as below |
| One gamepad | As below | The gamepad, or as below |
| None | W A S D, Space, mouse, E, Q, Shift, Tab | Arrows; Enter jumps, `/` licks, `.` uses things, `,` flops, L is the wardrobe. Runs by itself after a moment |

*Pause > Swap what you hold* turns it round. The game and everything found in it belong to the first player; the second has clothes of their own out of the same wardrobe. Lick each other. Flop into each other. When one of you is riding something, the other can hop on behind. The ring of sand behind the house is for **Shove!**

## A good first ten minutes

1. You start on the lawn, with a blue scooter in front of you. Press **E** beside it. The trail goes down to the beach and the town. Two more scooters are parked in town.
2. A gnome is standing very still by the house. **Lick him.** He follows you from then on, and rides on the back.
3. Climb the steps beside the house and press **E** for the zipline. There is a parcel on the red platform.
4. Five fish have come ashore. Lick them, fling them, get them back in the sea.
5. Three goats have got out of the paddock next to your house: one is on the beach, one in the square, one down by the trees. Lick them and pull, or lick them and let go, and they follow you for a while. They butt back. *Settings > Goats: Polite* stops that.
6. Go through the golden ring in the square to start the race round the houses. It is quicker on a scooter.
7. **Bring the post round.** The pile of parcels on the seafront: press **E**, and all five are on your head. The yellow arrow shows who is waiting. Whoever falls over loses the lot, but only for a moment. Other people are waiting every time, and your best time is kept.
8. **Lick somebody.** For a while they believe that they are an animal. There are sixteen kinds. Two gentlemen on the seafront have nice hats, which come off.
9. Stand next to somebody and press **E** to say hello. Some of them know things.
10. Through the arch from the square to Le Petit Coin. You can go in. The chairs are loose. The awnings are bouncy.
11. Look up at the walls and hold the tongue button to hang from them.

## Dress up
Open Wardrobe with Y (controller) or Tab. The illustrated categories include shirts, shorts/trousers, hats, glasses and faces, shoes, hair, toys and accessories, plus your body color and company. Choose a piece and then a colored swatch; Original restores its starting colors. Each player has their own colors and outfit, while the wardrobe inventory is shared. More clothing is available immediately and additional outfits are earned through familiar missions. Locked items show a clue when focused. In two-player mode, switch between player portraits at the top or open your own wardrobe directly with Y.

## Muse City
Visit the marked Old Town helicopter platform or follow the new bridge to the metropolitan island. Press X or E beside a parked helicopter; A/Space raises it, B/Q lowers, steer using the usual movement controls, and X/E leaves it when landed. Land at rooftop helipads, find the elevators and explore the parks, towers and streets. Landing School, Skyline Air Mail and Skyline Scavenger Hunt start at the marked mission boards and offer clothing prizes.

Say hello to the visiting friends on the seafront and the farm path. They are gentle, friendly characters, not unlockable players. Their current models are fictional costume placeholders rather than likenesses.

## Your house

Your house is rather empty. **Whatever you pull in through the front door with your tongue stays there**, also next time: chairs, cones, bins, a car. Every mission also sends something, which arrives on the lawn. Lick a wall inside and it changes colour. Pause > Paint house offers direct visual colors for siding, roof, trim, door and interior. You can preview and change each independently; the original house texture detail is retained. Eight different things make it a home.

## After dark

A day lasts 24 minutes, and it begins at eight in the morning. If you cannot wait, **lie down on your sofa** (**E**): you wake up in the evening, or the next morning.

1. The grass round your house lights up. **Lick the big fireflies.** Ten will do.
2. Look for the manhole in the old street with Le Petit Coin. Somebody small would like to see the sea. Press **E** to talk to her, three times, and then show her the way.
3. Stand on the seafront when the moon comes up.

## In winter

From 12 December to 10 January, by the clock of your computer, it snows on the bay. There is a tree in the square then, with six presents under it. **Lick them open.** What comes out can be dragged home and stays there. There is a hat as well. *Settings > Snow* can be *Always* or *Never*.

**Lick the snow** and you have a snowball. Let go of it and it flies where you look; people throw back. Or keep hold of it and walk, or push it along: it grows as it rolls. A good big one, a smaller one rolled against it, and a small one for the head, and you have built Melvin. He comes along, and gets smaller where it is warm.

## Out in the bay

1. Look for a fountain that moves. That is Mildred, and she has a cold. Swim to her, press **E** to climb on, and stand on the hole in her head.
2. Steer while you are up there. There are twelve gold rings.
3. When you swim, two sharks come along. Press **E** to ride one. They turn round by themselves where it gets shallow.

## Out past the buoys

There is a row of buoys where the bay gets deep, and a sign on the beach. There used to be seven buoys.

1. **Swim out past them and stay there for a while.** If you would rather not, turn round: it loses interest as soon as you are back in the bay. It never touches anybody in the bay, near a beach, on a ship, on Mildred or on a shark.
2. You will be swallowed. That is not the end; it is a place. There is a ship in there with somebody on it, and he knows how one gets out. It takes **three fizzy tablets**, a lake, and a tongue.
3. Some tablets stick in the walls. Hold on with your tongue until they come off, and bring them into the lake. If you are stuck, wait a little: the Captain helps.
4. Look round before you leave. There is a cave at the back, with somebody very small and very hungry in it. **Throw him three different things.**
5. The next time there is a clock, and he keeps the tablets somewhere else. Out again within a minute and a half earns something to wear. Jump or **E** skips the way down and the way out.
6. Six bottles with letters in them are floating about in the sea.

Your company, and whatever you have in your tongue, come along and come back out. If the game is closed in there, you wake up on the beach. *Settings > Something in the deep: Fast asleep* and it never comes; then the sea carries you back at the buoys, as it did before.

Swim still farther out in the southeast ocean lane to find **Tidecrown**, the enormous whale. A distant silhouette, a call and water warning give you time to turn back. At night, explore the southwest woods to find the towering **Briarstride**. Neither encounter hurts the Human or companions; each releases you in a safe place. Use *Settings > Tidecrown, giant whale* or *Night woods guardian* to make either creature sleep. The original deep-water setting is the master ocean opt-out.

**With two players** each has a monster of their own. One can be swallowed while the other goes on swimming, takes the ship, or goes down a drain; each half of the picture shows only what happens to its own player. If both are out there, it takes one after the other. Whoever is spat out lands near the other one: on the beach, on the deck of the ship, or out of a drain.

## Then the farm

1. The pier starts on the seafront. The ship is at the end of it. Walk over the plank and press **E** at the wheel, or press **E** on the pier. Steer for the island in the east. It takes about half a minute. Press **E** when you are near the jetty and she ties herself up.
2. Follow the track between the tall trees to the yard. **Walk up to an animal and press E.** Cows, pigs, sheep and the donkey can be ridden. The dog and one of the piglets can come along with you for good.
3. Colin stands by the sheep. Barnaby stands by the wheat. Both would like a favour.
4. Hold on to a sail of the windmill with your tongue.
5. Take a cow back to town.

## And the jungle

1. Take the ship north, towards the lighthouse. It takes a little over half a minute. Press **E** near the jetty.
2. Go through the big gate. Everything large can be ridden the same way as a cow: **walk up to it and press E**. The elephants make the ground shake when they jump, the tiger jumps highest, the zebras are fastest, and the hippos and crocodiles are quicker in the water than you are on a scooter.
3. The Professor sits by the fire on the beach and needs somebody with a good tongue. Anjali stands by the mud hole with three very dirty elephants. King Norbert the Quite Small stands in front of his palace and holds a race on the water, for hippos.
4. There is a small elephant by the mud who would like to come along.
5. The rope bridge has a hole in it. Run and jump.
6. Go back after dark, for the lighthouse and the fireflies.

## Somebody is knocking

1. Go from the square through the arch to the old street with Le Petit Coin. There is a manhole in the road. The lid hops, and somebody says *excuse me*.
2. **Stick your tongue to the lid and pull it off.** Then walk over the hole.
3. You land in Lower Nibbling. Four people live there, all of them turtles, and none of them is in a hurry. Mr. Pemberton keeps the Lost Property office. Six things have gone missing and are floating about in the water and the tunnels. Drag each one to his counter.
4. Lick a turtle and it is at home. A shell slides very well.
5. Follow the long tunnel to the round room, get **into** the basin, and pull the chain with your tongue. Lean left and right to run up the walls of the pipe. There are thirty gold rings in it; they add up over several rides.
6. Whatever you drop into the hole arrives down there. The gnome comes too. He slides first, backwards.
7. The ladder by the pool goes back up to the street.

*Pause > Things to do* keeps count of all this.

There are 49 things to wear. One of them takes two players. The wardrobe gives a hint for each one you have not found.

## Picture quality

Settings > Picture has Low, Medium, High and Ultra. *Automatic* starts from the kind of graphics card, then measures how long pictures really take while you play and steps down until it is smooth; it steps up again only when there is clear room, and remembers. The picture is drawn at a set number of pixels and brought up to full size by FSR 2. Ultra adds bounced light (SDFGI) and screen-space reflections. **F3** shows frames per second, draw calls, triangles and video memory. The small number in the corner while playing is the version in `project.godot`.

*Settings > Edges* is new. *FSR 2* puts every picture together from the last few, which is what it always did. *MSAA* looks at every frame by itself, at the full size of the screen.

*Settings > Time of day* stops the clock at early morning, midday, afternoon, evening or night, or lets it run. `data/moods.json` has the hours of the day; everything in between is mixed from them, and `day_minutes` says how long a day lasts.

## Saves

- **Version 0.18.0 preserves compatible 0.17.1 or 0.17.0 progress on first launch if its own save does not exist.** The older version files are left alone; 0.18.0 maintains its own independent save. Other versions preserve their own existing saves.
- *Pause > Settings > Start all over* goes back to the first day within a version. It asks first, and keeps the settings.
- `%APPDATA%\HumanSimulatorNative\saves\0.18.0\game.json`, with the copy before it as `game.json.bak`. The game writes it a moment after anything changes. Type `%APPDATA%\HumanSimulatorNative` into the address line of the Explorer to get there; pictures (F12), the log and the reports of the check are in the same folder.
- It has its own name space, `human-simulator-native`, and a version number.
- **From the browser game:** copy the save code in the browser game's settings, then Pause > Settings > *Bring things over from the browser game*. It reads `HUMAN1.` and `HUMAN2.` codes. It only adds; it never changes the browser save. Things without a native model yet are remembered and wait.

## Tests

```
%GODOT% --headless --fixed-fps 60 --path . res://tests/run_all.tscn -- --test-save                    everything: the 133 tests of 0.16.0 and the new ones
%GODOT% --headless --fixed-fps 60 --path . res://tests/run_tests.tscn -- --test-save                  only the 133, unchanged
%GODOT% --headless --fixed-fps 60 --path . res://tests/run_all.tscn -- --test-save --only deep_two    some of them, by name
Play.bat check                                                   the check for flicker, see above
Play.bat speed                                                   measures speed in twenty-two places, about two minutes, and prints a table
Play.bat speed --quality ultra --size 2560x1440 --mood dusk
Play.bat speed --two                                             the same with two players
Play.bat speed --snow                                            the same in winter
```

The tests play the real game: they walk the trail, climb the steps, lick, drag, fling, swing, ride the zipline and the scooter, herd goats, race, sail to the farm and the jungle, ride a pig through the wheat and a hippo through the rings, wash an elephant, fall down a manhole, slide out to sea, dress up and finish the missions, are swallowed and get out again, and then most of it again with two players. They use a separate save folder. `TEST_REPORT.md` has the latest results and says what has not been tested.

## How it is put together

| Folder | What is in it |
|---|---|
| `data/` | The world and the rules as plain JSON: `world.json` lists districts, `districts/*.json` say what stands where, then items, parcels, areas, missions, people and what they say, animals, the ship, moods, music slots, loose things |
| `scripts/core` | Controls, saves, data, quality, music, announcements |
| `scripts/world` | Asset packs, terrain (one piece of land per island), grass, wheat, butterflies and fireflies, districts (built and taken down by distance), light and sky, birds, what is solid |
| `scripts/play` | The Human, its limbs, the tongue, camera, zipline, scooter, ship, company, goats, the farm, the jungle, their animals, the drains, the long pipe, the turtles, the second player, the house, people, missions, parcels, fish, loose things; and what lives in the deep: `deep.gd` (who, when, where they come out), `hunt.gd` and `hunt_show.gd` (one for each player), `belly.gd` and what is in it |
| `scripts/ui` | Title, hints, wardrobe, pause, settings, credits |
| `shaders/` | Ground, cliffs, grass, sea, sky, leaves, rooms behind windows, face, cloth, tongue, goat hair, wool, wheat, mud, fire, birds, wet brick, water below ground, turtles |
| `assets/` | One folder per pack; each is one glTF with many named models |
| `scripts/tools` | The check for flicker |
| `expansions/ocean` | The Enormouth module 1.0.0: the monster, its movements, its water, its rules and its staging. Unchanged, but for the name of one enum in `scripts/ocean_encounter.gd` (`Quality` is taken in this game) and the import settings of its pictures |
| `tools/` | The scripts behind `Play.bat` and `Export.bat`, and the Python and Node scripts that made the packs and the world from the original sources |
| `tests/` | The self-playing tests, the speed test and the photo script |

**A new district** is a new file in `data/districts/` and one line in `data/world.json` with a centre, a radius and the distances at which it is built and taken down. **Somebody new** is one entry in `data/people.json`: who, where, what they do, what they say. **A new animal** is one line in the `herd` of `data/beasts.json`; a new kind of animal is one entry in its `kinds`. If the streets change, run `%GODOT% --headless --path . res://tests/bake_walkways.tscn` to work out again where people can walk. To work on one place without waiting for the rest: `%GODOT% --path . -- --window --districts headland,seafront`. **A new thing to wear** is one entry in `data/items.json` with a new id. Ids never change meaning.

**The house** keeps loose things by their `uid`. `data/furniture.json` says what each mission sends, what things are called and which colours the walls have; a new loose thing is one entry in `data/props.json`.

**The second player** is another `Human` with its own `CameraRig`. `Human.all` is everybody who is being played; `Human.near(spot)` is whom an animal minds. `scripts/play/duo.gd` brings the second one in and draws both halves; `scripts/core/controls.gd` deals out keys and gamepads.

**Below the street** is a district like the others. It stands four hundred metres above the town, out of sight, and the way down is a cut; that way nothing had to be dug out of the old street. `tools/make_drains.py` builds it, and `data/drains.json` says where its water, ladder, basin and lamps are.

**The deep.** `Deep` keeps one `Hunt` for each player. A `Hunt` is the module's own encounter, tied to the game's player, sea, ships, company, camera and quality, and it owns a monster and its water by itself, so no two of them share anything. Only one is up at a time: the next one waits. `HuntShow` plays the module's staging on that player's camera (`CameraRig.film`) and puts the player's own state to `PREY`; nothing is paused. The dark is a curtain over that player's half (`GameUI.curtain`), and the air of the belly is an `Environment` on that player's own `Camera3D`: the `WorldEnvironment` and its compositor, which takes broken pixels out, are left alone and go on working for both. The belly stands seven hundred metres above the bay (`tools/make_belly.py` builds it), and is switched off while nobody is in it. `data/deep.json` has the beaches where people come out, what the Captain says, his letters, and what lies about.

**Noises.** The monster and its inside can be heard; the rest of the game is as silent as before. The 26 noises in `assets/sounds` are worked out from noise, pulses and filters by `tools/make_sounds.py`. They are on the *SFX* bus and get quieter with distance. The music is not touched by any of this.

**Music.** Sun Silence of the Spin Trail by David & Otto is included by authorization for use with this game. The original waveform and loop are unchanged. Cleared additional recordings may be configured locally.
`data/music.json` lists what plays where. `everywhere` is the theme. The 17 slots under `zones` are for other cleared recordings that belong to one area: put a WAV or OGG where the slot says (`res://assets/music/seafront_a.ogg` and so on), fill in title, credit, licence and loop points (counted in samples), and that area fades over to it, and back to the theme when you leave.

## What is a stand-in

The Human, its red top and green striped shorts, the gnome, **the turtles**, the toy sword and blaster, the rubber ring, the goats, the birds, the scarf, the home, the paddock, the zipline decks, the pier, the new tops and shorts, the red winter hat, the star on the tree, the inside of the monster with its tablets, the Captain's beard and the three blue towers are functional stand-ins made by script from the child's described ideas. They are meant to be replaced by art made from the real drawings. The drains were built by script, too, out of the old street's own brick and stone. The scenery, the farm, the jungle, their animals, the lost furniture, the ship, the people and the way they move come from free, licensed sources listed in `ATTRIBUTION.md`.

## The archive

It holds everything that is needed and nothing that can be made again: no import caches, no engine, no finished games. It is a `.tar.xz` because a ZIP of the same files would be a quarter bigger. On a Mac a double-click opens it. Windows 11 opens it as well; Windows 10 needs 7-Zip (free, from 7-zip.org) for it, once for the `.xz` and once for the `.tar` inside.

### Optional local soundtrack (authorization required)

The included original recording is authorized for distribution with the game only. If you have a recording that you are authorized to use, place it locally in assets/music and add an entry to the `everywhere` array in `data/music.json` (file, title, credit, licence, sample rate, loop begin/end sample indices). Use the track's own accurate loop points and keep local files out of public commits until distribution rights are clear. Existing audio engine behavior remains available.

### Reproduce the public Windows installer

1. Install Godot 4.8 and its official Windows x64 export templates, and install NSIS from https://nsis.sourceforge.io/.
2. Export the Windows preset with `godot --headless --path . --export-release "Windows (64-bit)" "payload/Human Simulator.exe"` using an absolute output path if necessary. This produces the x64 executable and its .pck file.
3. Place those two files into a clean staging directory named `payload`, alongside a copy of `tools/export/public-installer.nsi` (rename the copy to `public-installer.nsi`).
4. Copy `ATTRIBUTION.md` to `payload/Who made what.txt`, `tools/export/read_me_windows.txt` to `payload/Read me first.txt`, and the complete `licenses` directory into `payload/licenses` (the .gdignore marker may be omitted).
5. In that staging directory, run `makensis public-installer.nsi`. Verify the generated executable's SHA-256 before distributing. It is a per-user offline installer, uses a separate program directory/registry entry, and does not remove saved progress on uninstall. It contains no updater or credentials.

The installer is unsigned. Never imply Windows SmartScreen verification or GPU playtesting unless it has actually been performed.
