# Who made what

## Music: `assets/music`

**Sun Silence of the Spin Trail**, an original recording by **David & Otto**, made for The Human Simulator and supplied by them on 25 December 2026.
Original recording and adaptive stems are authorized for distribution with The Human Simulator only. They are not released under the third-party licenses below; no separate soundtrack redistribution or blanket license is granted.
Not changed: `sun_silence_of_the_spin_trail.wav` holds the same 8,102,400 samples as their FLAC master (16 bits, stereo, 48 kHz). The game plays its beginning once and then repeats 18.8 to 168.8 seconds.
The three files in `adaptive` are that same recording in layers, made for the game: guitar and bass, the rest of the band, and the singer. Played together they are the recording again, sample for sample. They are David's and Otto's as well, on the same terms.

## Everything else

Everything below may be redistributed. CC BY and CC BY-SA works need this credit to stay with them; please keep this file and the `licenses` folder with any copy. The CC BY-SA files (the farm, the jungle, their animals and hats, the laurels, the windmill, the ship's wheel) must also stay under that licence when they are passed on, changed or not. That applies to those files, not to the rest of the game.

For version 0.15.0 the pictures were stored again, to make the archive smaller: colour pictures as WebP, relief pictures (normal maps) with a coarser blue channel or as smaller JPEGs, the others packed better without any change. Their size in pixels and what they show are the same.

## Street, buildings, café, lamps, hedges, scooter, furniture: `assets/town`

**Amazon Lumberyard Bistro**, by Amazon Lumberyard, 2017, published in NVIDIA's Open Research Content Archive (ORCA): https://developer.nvidia.com/orca/amazon-lumberyard-bistro
Licence: **CC BY 4.0** (`licenses/CC-BY-4.0.txt`). Citation: *Amazon Lumberyard Bistro, Open Research Content Archive (ORCA), July 2017.*
Taken from the glTF edition at https://github.com/zeux/niagara_bistro, commit `2bdb6a410f8ebd475d3737e7c8e038ed2b00b02e`, itself from https://github.com/NVIDIAGameWorks/rtxdi-assets, which carries an MIT licence, © 2023 NVIDIA GameWorks (`licenses/bistro-github-MIT.txt`).
Changes: split into 92 separate models, materials turned from specular-gloss into metal-rough, pictures made smaller and saved as JPEG or PNG, the wall on one side of the square removed, buildings also reused along the seafront. Everything to do with alcohol and smoking, and the paintings, is left out. Some of its textures also dress the home, decks, promenade, paddock and parcels. The drains (`assets/drains`) are built by script and wear its brick, stone and paving. Its blank back walls were given windows, shutters, sills and drainpipes made by script from its own textures, and it has plainer copies of its leaves and larger models for further away. Two of its houses were open at the back; the missing walls (`assets/walls`) were made by script, with its own pictures.

The three scooters (`assets/vehicles`) are its parked scooter, stood upright and split into body, handlebars, wheels and stand so that it can be ridden.

The plainer copies were made with **meshoptimizer** 1.3.0 by Arseny Kapoulkine (MIT, https://github.com/zeux/meshoptimizer), which is a tool and is not included.

## Trees and bushes: `assets/trees`

Grown with **EZ-Tree** by Daniel Greenheck, https://github.com/dgreenheck/ez-tree, commit `dcf309bd86bd521083d9c70f01f2de45fdc7c457`, and npm package `@dgreenheck/ez-tree` 1.1.0. Licence: **MIT**, © 2024 Daniel Greenheck (`licenses/ez-tree-MIT.txt`). Leaf pictures are from the same package. Bark: *Bark Brown 02* and *Bark Willow 02* by Poly Haven (**CC0**), from the same package, and *pine bark* by Poly Haven (**CC0**), from the scene below.

## Rocks, cliffs, ferns, castle ruins, pebbles, logs: `assets/nature`, and woodland and trail ground

By **Poly Haven** (https://polyhaven.com), **CC0 1.0**. Taken from two scenes in https://github.com/BabylonJS/Assets, commit `45ed004fdd76b7291b6ce89c511554ecd1ca1eb5`:
- `meshes/MeshBlending/coastalCliff.glb` (`licenses/coastal-cliff-poly-haven-CC0.txt`)
- `meshes/PineForest/pine-forest-ruins-f35-b10.glb`, from the Pine Forest collection (`licenses/pine-forest-poly-haven-CC0.txt`)

Changes: unpacked, split into separate models, pictures re-saved. The cliffs keep their shape and bumps but take their colour from the ground's cliff picture below. They were as thin as paper; copies with the thickness of rock, and with a way cut through for the cave, are in `assets/rocks`. The cave between them was made by script. Poly Haven did not produce or endorse this version.

## Ground: `assets/terrain`

- Grass and cliff: **ambientCG** *Ground037* and *Rock023*, **CC0** (`licenses/ambientcg-CC0.txt`), from the demo in https://github.com/TokisanGames/Terrain3D, commit `ea9067bfcecf8f91d2db0cf96697b4ff7010f5a7`.
- Woodland floor and stony trail: Poly Haven, CC0, from the Pine Forest scene above.
- Sand: `textures/sand.jpg` from https://github.com/BabylonJS/Assets (commit above), Babylon.js contributors, **CC BY 4.0**. Changed: paler, and its surface relief worked out from it.

## The farm, the jungle and their animals: `assets/farm`, `assets/jungle`, `assets/animals`, `assets/farm_hats`, `assets/jungle_hats`, `assets/prizes`, `assets/ship_wheel`

**0 A.D.** by **Wildfire Games**, http://www.wildfiregames.com/, https://play0ad.com
Licence: **CC BY-SA 3.0**, http://creativecommons.org/licenses/by-sa/3.0/ (`licenses/0ad-art-CC-BY-SA-3.0.txt`). Taken from https://github.com/0ad/0ad, commit `61a3b9507d974084e6badb88a0826bd89a6d5b8b`, folder `binaries/data/mods/public/art`.
For the farm: buildings, walls, carts, well, crates, hay, orchard trees, vines and lavender; cow, sheep, pig, hen, donkey, dog and rabbit with their pictures and movements; the straw hat and the captain's cap; one wagon wheel, which is now the ship's wheel. For the jungle: palms, bamboo, banyan, baobab, teak, fig, banana and all the smaller plants; temple, palace, dome, houses, towers, gate, lighthouse, tent, pillars, obelisk, rope bridge, wreck and camp fire; elephants, giraffes, hippos, crocodile, zebra, peacock, tiger and rhino with their pictures and movements; the crown, the turban and the rice hat. For the winner of Shove: the golden laurels. For the bay: the fin whale, the shark and the small fish, with their pictures and movements. Changes: converted to glTF, scaled, split or joined, some shapes made rounder and pictures sharper, one piglet made from a pig, the gate's doors opened, stone steps built from the temple's masonry picture, the whale made slate blue instead of brown, the holes between the roots of the banyan cut out again, and inner sides added to the temple, the market stall, the farmhouse and the hay shed (`assets/walls`). The cow, zebra, tiger and giraffe clothes use the pictures of those animals. These changed files are released under the same licence.

**Windmill** by **ahedov**, https://www.blendswap.com/blends/view/69174, licence **CC BY-SA 3.0** (`licenses/windmill-CC-BY-SA-3.0.txt`), taken from https://github.com/mrdoob/three.js, commit `0fe7e6bb91025073059da5e532e569a2e0f377a0`. Changes: scaled, sails made a separate piece that turns, pictures smaller. The changed files (`mill_tower` and `mill_sails` in `assets/farm`) are released under the same licence.

## The ship: `assets/ship`

**Dutch Ship Medium** by **Poly Haven**, https://polyhaven.com/a/dutch_ship_medium, **CC0 1.0** (`licenses/dutch-ship-medium-poly-haven-CC0.txt`), taken from https://github.com/godotengine/godot-demo-projects, commit `64e8cd6dd1495acf1dfa1461d632b9b18abeab0e`. Changes: split into hull, rigging and sails, scaled, pictures re-saved.

## Things to wear and to throw: `assets/things`

From **Khronos glTF Sample Assets**, https://github.com/KhronosGroup/glTF-Sample-Assets, commit `6927e3f720516e33929f0361d564a2c075f4b3d2`. All were scaled and their pictures made smaller.

| In the game | Model | Made by | Licence | Other changes |
|---|---|---|---|---|
| Very Cool Shades | SunglassesKhronos | Eric Chadwick | CC BY 4.0 | Logos removed, lenses darker |
| Zipline Pilot's Cap | FlightHelmet | Gary Hsu (conversion) | CC0 | Stand, mask and hose removed, badge painted over |
| Enormous Trainers | MaterialsVariantsShoe | Shopify | CC BY 4.0 | One colour kept, badge painted over |
| Traffic Cone | TrafficCone | hinndia | CC BY 4.0 | One cone of two, ground removed |
| Flower Pot | DiffuseTransmissionPlant | Eric Chadwick (materials), Rico Cilliers (original) | CC BY 4.0, CC0 | |
| Moon Helmet | SciFiHelmet | Michael Pavlovic, Norbert Nopper (conversion) | CC0 | |
| The fish | BarramundiFish | Microsoft | CC0 | |
| Boom box | BoomBox | Microsoft | CC0 | |
| Flask | WaterBottle | Microsoft | CC0 | Logo painted over |
| Avocado | Avocado | Microsoft | CC0 | |
| Garden lantern | Lantern | sbtron, Frank Galligan (compression) | CC0 | |
| Toy car | ToyCar | Guido Odendahl, Eric Chadwick | CC0 | Cloth removed |
| Sofa | SheenWoodLeatherSofa | Eric Chadwick (improvements), Fran Calvente (original) | CC BY 4.0, CC0 | |

And in `assets/lost`, for the Lost Property office, from the same place and commit:

| In the game | Model | Made by | Licence | Other changes |
|---|---|---|---|---|
| Armchair | ChairDamaskPurplegold | Eric Chadwick, © 2021 Wayfair | CC BY 4.0 | Label left out |
| Old camera | AntiqueCamera | Maximillan Kamps, UX3D | CC0 | Logo painted over |
| Teacup, and Doreen's Best Cup | DiffuseTransmissionTeacup | Polyhaven.com and Eric Chadwick | CC0 | The hat is cup and saucer in one |
| Wall lamps | AnisotropyBarnLamp | Eric Chadwick, © 2023 Wayfair, LLC | CC BY 4.0 | |
| Vase of flowers | GlassVaseFlowers | Eric Chadwick (vase), Rico Cilliers (flowers) | CC0 | |
| Glass lamp, and The Lampshade | StainedGlassLamp | Eric Chadwick, © 2021 Wayfair | CC BY 4.0 | The hat is the shade alone |

The Khronos, 3D Commerce, UX3D and other marks in the original files are not used here.

## The people: `assets/people`, the hat in `assets/hats` and the hair in `assets/wigs`

**Bodies, clothes, hair**: **MakeHuman** (https://www.makehumancommunity.org), **CC0 1.0** (`licenses/makehuman-assets-CC0.txt`).
- Base body, body and face shapes, joints and weights: https://github.com/makehumancommunity/makehuman, commit `a8bc2d54ff0ac92e78ff71431b1023eda42bf482`.
- Clothes, shoes, hats, hair, eyebrows, eyes and skins: MakeHuman's own system assets, all listed as CC0 at https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html. They were taken in an older, smaller edition from the npm package `makehuman-data` 0.0.2. The notes inside that 2016 edition still name the licence MakeHuman used then (AGPL3); MakeHuman has since released these assets as CC0. Nothing from the package's other, user-made clothes was used.

Changes: 28 invented people put together from them, recoloured, the badge on the shirts painted out, everything that clothes cover cut away from the bodies and their pictures, tied to a small skeleton. They are not based on anybody real. The wigs are five of the hair models, stretched to the Human's round head and dyed.

**How they move**: the **Carnegie Mellon University Graphics Lab Motion Capture Database**, http://mocap.cs.cmu.edu, free for use in research and commercial projects (`licenses/cmu-motion-capture.txt`), in Bruce Hahne's BVH edition from https://github.com/una-dinosauria/cmu-mocap, commit `09a07f54f3bbb58797325f009282d0b2048a2871`. *The data used in this project was obtained from mocap.cs.cmu.edu. The database was created with funding from NSF EIA-0196217.* Changes: 55 clips moved onto another skeleton, cut into loops and stood on the ground. `tools/make_people_moves.py` lists the clip numbers.

## The monster and its water: `expansions/ocean`

**Enormouth**, the module *Deep Ocean Encounter* 1.0.0, made for The Human Simulator and supplied by the project creator on 25 December 2026. Everything in it that comes from others is **CC0 1.0** (`licenses/enormouth-CC0-1.0.txt`); no credit is required, and it is given anyway:

| What | From | Made by |
|---|---|---|
| The body and its skin | Bronze Whale Statue, https://polyhaven.com/a/bronze_whale_statue | Tina (Poly Haven) |
| How it swims | Animated Fish, https://quaternius.itch.io/lowpoly-animated-fish | Quaternius |
| The rocks on its back | Rock Moss Set 01, https://polyhaven.com/a/rock_moss_set_01 | Kless Gyzen (Poly Haven) |
| The pole on its head | Modular Wooden Pier, https://polyhaven.com/a/modular_wooden_pier | Rico Cilliers (Poly Haven) |
| The lantern | Lantern 01, https://polyhaven.com/a/Lantern_01 | Rajil Jose Macatangay (Poly Haven) |
| The lifebuoy round its fin | Lifebuoy, https://polyhaven.com/a/lifebuoy | Hank Kaamura (Poly Haven) |
| Spray, mist and bubbles | Particle Pack, https://opengameart.org/content/particle-pack-80-sprites | Kenney, who names the makers of its filter templates: Indigo Ray, Craig Nisbet, Zoltan Erdokovy, Heliagon, ThreeDee, Killst4r and Tim2501 |
| Foam | Caustic Lighting, https://opengameart.org/content/caustic-lighting | Davis3D |
| Foam | Caustic textures, https://opengameart.org/content/caustic-textures | Calinou |

What was changed in each is in `expansions/ocean/ATTRIBUTION.md`. The mouth, the skeleton, the movements, the shaders, the staging and the code of the module were made for this project. Changed in the module for this game: the name of one enum in `scripts/ocean_encounter.gd`, because this game has something else called `Quality`, and the import settings of its pictures, which the engine wrote anew. Nothing of the module's test beach is included.

The game uses parts of it again: the pole and the lantern, smaller, as the *Dinner Light*; the lifebuoy for the line of buoys; the whole creature, much smaller, for Nibble; the two foam pictures for the skin and the lake inside.

## The landfill and the sewage works: `assets/landfill`

**67 photographed models and 18 surfaces by Poly Haven**, https://polyhaven.com, **CC0 1.0**. Each one with its maker, its page and the SHA-256 of every file that was fetched: `licenses/landfill-poly-haven-CC0.txt`. Made by: Adam Nekola, Alexander Shulha, Amal Kumar, Aron Łyczek, Benny Weimer, Bhargav Kubal, Blemonade, Charles Nderitu, Charlotte Baglioni, Dario Barresi, Dimitrios Savva, Ethan Place, Fabi_G, Fran Calvente, Gabriel Radić, Galo Benivegna, GurJas Studios, James Ray Cock, Jenelle van Heerden, John Hutcheson, Jorge Camacho, Kirill Sannikov, Kosan Aziz, Kuutti Siitonen, Luca B, Maximilian Schuster, Monsta3D, MP, Mutanzom3D, Niklas, Pacific Penguin, PierreB3D, Plat251, Rahul Chaudhary, Rico Cilliers, Rob Tuytel, Rohit Seervi, Satyaki Mandal, Sean Buckley, Sergej Majboroda, Serhii Khromov, Tom Phillips, Ulan Cabanilla, Vibrant Nordic.
Changes: taken apart, made plainer in three steps, dirtied, joined into heaps, pictures made smaller and put together on common sheets.

Everything else there was made for this game by the scripts in `tools/landfill`, without outside artwork: the shape of the land, the hills, the works with their tanks, pipes, eggs and machines, the log flume, the toilets, every kind of poop, the hats, the goo, foam, stink and flame shaders, and the painted signs (letters: Fredoka, see below). The twelve noises `assets/sounds/dump_*` were worked out from noise, pulses, filters and echoes by `tools/landfill/sounds.py`: no recording and no generator was used, and none of them is music.

## Letters

**Fredoka**, © 2016 The Fredoka Project Authors, https://github.com/hafontia/Fredoka-One, **SIL Open Font License 1.1** (`licenses/fredoka-OFL-1.1.txt`), from npm `@fontsource-variable/fredoka` 5.3.1.

## Made for this game by script

The Human, clothes, scarf, gnome, goats, horns, birds, the turtles and their things, the drains and the long pipe, the inside of the monster with its bulbs, tablets and the dangly thing, the Captain's beard, toys, home, paddock, decks, promenade, pier, parcels, race rings, towers and the shape of the land: functional stand-ins, no outside artwork beyond the textures credited above. Sky, sea, grass, wheat, wool, mud, fire, butterflies, fireflies, the lighthouse beam, damp brick, water below ground, ripples, the walls, the lake and the bulbs inside the monster, the light under the sea, turtle skin and shell, leaves, tongue, face, cloth, goat hair, feathers and the rooms behind windows are shaders written for this project. The noises of the monster and of its inside (`assets/sounds`) were worked out from noise, pulses, filters and echoes by `tools/make_sounds.py`: no recording and no generator was used, and none of them is music.

The game runs on the **Godot Engine** 4.8 (MIT, https://godotengine.org/license). It is not in the source archive. The Mac app and the Windows game contain Godot's official, unchanged program for each system; its licence and those of the libraries in it are `licenses/godot-MIT.txt` and `licenses/godot-third-party.txt`.

## New Nibbling: `expansions/muse_city`, `expansions/city_dress`, `assets/city_dress`

In the game the city is called New Nibbling since 0.23.0. It was made as the expansion *Muse City*, and its credits, its licence and its folder keep that name.

**199 photographed models and 71 surfaces by Poly Haven**, https://polyhaven.com, and **23 models, leaf scans and surfaces by ambientCG** (Lennart Demes), https://ambientcg.com, all **CC0 1.0**. Each one with its maker, its page and the SHA-256 of every file that was fetched: `licenses/city-dress-CC0.txt`. Made by: Adam Nekola, Adrian C, Alexander Shulha, Amal Kumar, Anzor Lezhava, Aron Łyczek, Arrangemonk, Balen, Benny Weimer, Bhargav Kubal, Blemonade, Caspian Fortune, Charles Nderitu, Charlotte Baglioni, colormass, DaDrood, Dairon Sanchez, Dario Barresi, Derek Wight, Dimitrios Savva, Ethan Place, Ethan Simon-Law, Fabi_G, Fernando Quinn, Flo Tasser, Fran Calvente, Gabriel Radić, Galo Benivegna, Gonçalo Felício, Greg Zaal, GurJas Studios, Hank Kaamura, James Ray Cock, Jan Martens, Jenelle van Heerden, Jiří Ptáček, JN_3DPRINTINGNERD, Joe Seabuhr, John Hutcheson, John Malcolm, Jorge Camacho, Joseph Burgan, Josh Dean, Jurita Burger, Kirill Sannikov, Kuutti Siitonen, L, Luca B, Luis José Fernández Rodríguez, Mateusz Sadek, Maximilian Schuster, Miroslav Turura, MP, Mutanzom3D, Nazar Borodavka, Oday Abuzaeed, Oliver Harries, Pacific Penguin, ParzivalCG, Patrik Pangerl, PeterM, PierreB3D, Plat251, Rahul Chaudhary, Rajil Jose Macatangay, Raunox, Rico Cilliers, Riley Queen, Rob Tuytel, Satyaki Mandal, Savva Zakharov, Sean Buckley, Sebastian Platen, Sergej Majboroda, Serhii Khromov, Sofia Pahaoja, Stephan Seeliger, Sơn Nguyễn, Thomas Paul Mouilleron, Timothy3D, Tina, Ulan Cabanilla, Yann Kervran.
Changes: taken apart, made plainer in three steps, recoloured, joined into stalls, windows, yards and heaps, pictures made smaller and put together as the pages of common books.

From works credited above it uses as well:

- **Amazon Lumberyard Bistro** (**CC BY 4.0**): 25 of its pictures of brick, stone, plaster, wood, roofing, paving, metal, cloth and frosted glass, and the reliefs that belong to them, as the 26 materials of the houses. Changes, made while the game loads: each is brought to one size, evened out by its own average colour and given other colours. Its street lamp with the flower baskets, café chair and table, bin, box hedge and flowers stand in the streets, the hedge and flowers in other sizes; its blossoms also fill tubs, baskets and window boxes.
- **EZ-Tree** (**MIT**): oaks, ashes, aspens, pines and bushes in the streets, in the park and along the shore.
- **Poly Haven** and **ambientCG** (**CC0**): the ground of the lawns, tufts of grass, ferns and pebbles.
- **0 A.D.** by Wildfire Games (**CC BY-SA 3.0**): the lavender in the flower beds, not changed but for its size.
- **MakeHuman** (**CC0**) and the **Carnegie Mellon University Motion Capture Database**: the people of the city are the 28 figures of the town and move as they do. Clothes, hair and shoes are given other colours by a shader.

**The letters** on shop signs, boards and posters were painted with 18 typefaces: Bungee, Bungee Shade, Lobster, Rye, Monoton, Pacifico, Abril Fatface, Limelight, Alfa Slab One, Titan One, Caveat Brush, Bebas Neue, Playball, Shrikhand and Black Ops One (**SIL Open Font License 1.1**), Permanent Marker, Luckiest Guy and Special Elite (**Apache License 2.0**). Their makers and both licences: `licenses/city-sign-fonts.txt`.

Everything else was made for this game by its own scripts, without outside artwork: the plan of the city, its shore, streets, squares and park (`tools/city_dress`), the blocks, houses, shop fronts, towers and cars (`expansions/muse_city/scripts/city_*.gd`), the set pieces, prints and posters, the twelve shops one can walk into and what moves in them, the piano, the rocket, the cheeses, the birds, the hats, the woven canvas of the awnings (`tools/city_dress/awning.py`), the plates between the quarters, and the shaders (`shaders/city*.gdshader*`). All shops, their names and their jokes are invented. The 49 noises `assets/sounds/city_*` were worked out from noise, pulses, filters and echoes by `tools/city_dress/sounds.py`: no recording and no generator was used, and none of them is music.

## The Unplace: `assets/unplace`, `assets/music/unplace`, `assets/sounds/un_*`

**57 photographed models, surfaces and skies by Poly Haven**, https://polyhaven.com, and **14 surfaces by ambientCG** (Lennart Demes), https://ambientcg.com, all **CC0 1.0**. Each one with its maker, its page and the SHA-256 of every file that was fetched: `licenses/unplace-CC0.txt`. Made by: Caspian Fortune, colormass, Dario Barresi, Dimitrios Savva, Fernando Quinn, Gabriel Radić, Greg Zaal, James Ray Cock, Jarod Guest, Jenelle van Heerden, Jorge Camacho, Jurita Burger, Kirill Sannikov, Kuutti Siitonen, Maximilian Schuster, Miroslav Turura, Monsta3D, PeterM, Rico Cilliers, Riley Queen, Rob Tuytel, Serhii Khromov, Tina, Yann Kervran.
Changes: rounded where they stand as large as a house, recoloured, made plainer in steps for the distance, taken apart, pictures made smaller and put together as the pages of one book.

**Beginners, Please**, the music of The Unplace (`assets/music/unplace/beginners_please.wav`), was written for this game on 28 December 2026 as a program, `tools/unplace/score.py`, by Claude (Anthropic) at David VanWormer's request. No recording, sample, SoundFont, music service or existing melody was used. How it was made, how to make it again, checksums and rights: `licenses/unplace-score.md`. It has nothing to do with *Sun Silence of the Spin Trail*, which is not changed.

The 56 noises `assets/sounds/un_*` were worked out from pulses, noise, filters and echoes by `tools/unplace/sounds.py`: no recording, nobody's voice and no generator was used, and none of them is music.

The letters on its boards are Alfa Slab One and Limelight (**SIL Open Font License 1.1**, `licenses/city-sign-fonts.txt`).

Everything else there was made for this game by the scripts in `tools/unplace`, without outside artwork: the shape of the land, the faces, the moon, the aunts, the hedges, the sculpted rocks, the signs, the door, the painted sky, the hats, the shaders (`shaders/un_*`), and all names, words and stories. No film, television programme, video, character, story or melody was copied or used as a pattern.

## The drive to New Nibbling: `assets/drive`, `expansions/drive`, and `board_*`, `road_*`, `yet_*` in `assets/signs`

Nothing was fetched for it.

- **THE CREATOR IS ALWAYS WATCHING** shows David VanWormer's own picture from linuxdave.com, used with his approval. It belongs to him, and nothing in this file gives anybody else a licence to it. It was cropped, toned like print, weathered and lettered; his face is not changed.
- **The travel poster of The Unplace** (`poster_unplace`, small and torn, on a wall in the city) shows a view out of the game itself. A chandelier that was in the way of the lettering was taken out of the picture.
- **Steel, concrete, timber and asphalt** are the surfaces of the landfill (Poly Haven, **CC0 1.0**, above). All shapes were made by the scripts in `tools/drive`.
- **The advertisements for the shops of Otto's friends** (`board_*` but for the creator's, `roof_*`, `shop_*`, `hang_*`, `poster_*` and `badge_*` in `assets/signs`) show the illustrations of the six friends that David supplied for this game, used with his approval. They belong to their owners, and nothing in this file gives anybody else a licence to them. They were cut out, turned and lit; the faces are not changed. Everything round them (hats, sweets, scissors, gears, patterns, print and paper) was drawn by the scripts in `tools/ads`, with letters from the 18 typefaces named above.
- **The passenger of the Tall Story** and the cap are from **0 A.D.** by Wildfire Games (**CC BY-SA 3.0**), not changed but for their size. The boat and its life ring were made by script.
- **The letters:** Fredoka, Alfa Slab One, Titan One, Bebas Neue, Shrikhand and Black Ops One (**SIL Open Font License 1.1**), Luckiest Guy and Permanent Marker (**Apache License 2.0**), all of them named above.
- **The 11 noises `bridge_*`** were worked out by `tools/drive/sounds.py`: no recording and no generator was used, and none of them is music.

## Otto's friends, and things that fall over (0.26.0): `assets/friends`, `assets/city_dress/loose`, `assets/city/helicopter`, and new noises

- **The six friends as figures** (`assets/friends`): Otto, Ciaran, Dax, Roland, Billy's Turtle and OTTO-BOT, with their clothes, hair and the things they hold. Modelled and painted for this game by the scripts in `tools/friends`, after the illustrations of them that David supplied. No photograph, no outside model, no outside texture and no generator was used. Who they are and what they look like belongs to them and their families: nothing in this file gives anybody a licence to use them elsewhere. They move with the movements of the people credited above.
- **Things that fall over** (`assets/city_dress/loose`): the pieces of New Nibbling credited above, taken apart into what they consist of by `tools/city_dress/loosen.py`, on the same terms. The fronts, furniture and rubbish that are new in `assets/city_dress/pieces` were made by `tools/city_dress/pieces_friends.py`, `pieces_fronts.py` and `pieces_rubbish.py`.
- **The helicopters** THE WHISK, GULL ENOUGH and MAYBE (`assets/city/helicopter`): made for this game by the scripts in `tools/city_heli`, without outside artwork. How they fly goes back to the Muse City expansion (MIT, see below).
- **Dents, smoke, fire and the round orange cloud** are shaders and shapes of this game (`shaders`, `expansions/muse_city/scripts/burst.gd`, `car_skin.gd`, `car_harm.gd`).
- **The 47 new noises** (`crash_*`, `car_*`, `cap_roll`, `heli_*`, `daze_birds`, `thud_soft`, `tree_shake`, `loose_*` and `post_ring` in `assets/sounds`) were worked out from pulses, noise, filters and echoes by `tools/crash/sounds.py` and `tools/city_dress/loose_sounds.py`: no recording, nobody's voice and no generator was used, and none of them is music.

## Muse City, wardrobe and friendly visitors (0.18.0)

Muse City original procedural geometry, helicopter and textures: Muse City expansion contributors, MIT notice retained in `licenses/muse-city-MIT.txt`. Author-provided attribution: `expansions/muse_city/ATTRIBUTION.md`; city uses also the already licensed Amazon Lumberyard Bistro (CC BY 4.0), EZ-Tree (MIT) and Poly Haven (CC0) materials credited above. The local wardrobe icons, patterns, skinned trousers, house palette and fictional visitor costume geometry were created for The Human Simulator; color variants reuse already credited assets. No photographic likenesses or additional protected music are included.

## Tidecrown and Briarstride (0.18.0)

The Grok giants expansion consists of original game-specific procedural models, PBR textures, particle sprites, encounter scripts and creature/environment effects. Its source provenance and deterministic regeneration instructions are in `expansions/giants/PROVENANCE.md` and `tools/generate_giants_assets.py`. No external assets or new soundtrack tracks; the existing David and Otto song remains unchanged.

## Designer menu icons (0.18.0)

Microsoft Fluent Emoji 3D artwork, copyright Microsoft Corporation, MIT license (`licenses/Microsoft-Fluent-Emoji-MIT.txt`). Source: https://github.com/microsoft/fluentui-emoji, pinned commit 1ffb34c752ecf5d402f04cfb4b392c77f57c54bc. Transparent crop and proportional resize to 64px canvas; two bright original Person pictograms composited for the two-player icon. Per-asset provenance: `assets/ui/fluent-emoji-sources.json`.
