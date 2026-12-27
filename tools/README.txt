How the packs were made. You do not need any of this to play or to change the game.

Python 3 (numpy, scipy, Pillow, shapely) and Node 22. Every script starts with the folder of the original downloads; change that line to yours. See ATTRIBUTION.md for where each source comes from and which version.

 1  import_bistro.py       street, buildings, furniture        -> assets/town
 2  import_nature.py       rocks, ferns, ruins, fish, helmets  -> assets/nature, assets/things
 3  node/trees.mjs, then pack_trees.py                         -> assets/trees
 4  make_things.py         things to wear and to throw         -> assets/things
 5  make_characters.py     stand-in Human, gnome, toys         -> assets/characters, gnome, toys
 6  make_world.py          land, plants, where everything stands -> data/terrain, data/districts
 7  make_level.py          home, decks, promenade, towers      -> assets/level
 8  make_collision.py      what is solid                       -> data/collision.json
 9  make_goat.py, make_scooter.py                            -> assets/goat, goat_things, vehicles
10  make_occluders.py      what hides the things behind it     -> data/occluders.json (before 11 to 14)
11  town_leaves.py         thinner copies of leaves            -> assets/town
12  node/far.mjs           plainer copies of large models      -> assets/town, assets/level (npm meshoptimizer 1.3.0)
13  town_windows.py        rooms behind the windows            -> assets/town
14  town_backs.py          windows for blank walls             -> assets/town (gcc, for raster.c)
15  make_people.py, make_people_cast.py                    -> assets/people, assets/hats
16  make_people_moves.py   how they move                   -> assets/people/moves.gltf
17  dae.py, make_farm.py, make_animals.py, make_ship.py    -> assets/farm, farm_hats, animals, ship, ship_wheel
18  make_wigs.py                                           -> assets/wigs
19  make_mooring.py, then make_farm_collision.py           -> data/terrain/mooring.*, data/districts/mooring.json, data/collision.json
20  make_jungle.py, make_animals.py (again)                 -> assets/jungle, jungle_hats, animals
21  make_sweltering.py, then make_jungle_collision.py      -> data/terrain/sweltering.*, data/districts/sweltering.json, data/sweltering.json, data/collision.json
22  make_drains.py         cistern, tunnels, pipe, lamps       -> assets/drains, data/districts/drains.json, data/drains.json, data/slide.json, data/collision.json
23  make_lost.py           lost property (runs make_things.py's first half) -> assets/lost
24  make_turtle.py         stand-in turtles and their things   -> assets/turtle, assets/turtle_things
25  make_prizes.py         the laurels                         -> assets/prizes
26  make_shoal.py          small fish, after make_animals.py (whale, shark) -> assets/sea
27  make_ring.py           the sand behind the house           -> assets/terrain/control.png (after 6)
28  make_imports.py        import settings for every picture and model
29  make_credits.py        ATTRIBUTION.md                      -> data/credits.txt
30  make_belly.py          the inside of the monster           -> assets/belly, data/belly_bulbs.json
31  make_sounds.py         its noises                          -> assets/sounds (needs ffmpeg)
32  share_pictures.py      keeps one of each picture that is there more than once -> assets/*/*.gltf

Edited by hand afterwards, so running 6 or 8 again would lose it: three pines (and one taken
out, with a bush, for the ring), two cliffs and the paddock in districts/headland.json (one cliff closes the gap beside the great pipe); the parked
scooter taken out of districts/old_town.json; "clear" and "pen" in world_plan.json; level/goat_pen
in collision.json. After 8, run make_farm_collision, make_jungle_collision and make_drains again.

After all of these, on what they made (README.md, "Cliffs, caves and walls"):
33  right_way_out.py       turns what came inside out          -> assets/level, drains, farm
34  close_drains.py        three open ends in the tunnels      -> assets/drains (a second run changes nothing, for both)
35  thick_rocks, town_walls, farm_shapes, close_cliffs, dig_caves, castle_hill, settle
    (.tscn, in Godot, one after the other)                 -> assets/rocks, assets/walls, assets/terrain/control.png, data/terrain/height.i16, data/districts, data/collision.json
36  inner_sides, cut_roots (.tscn, in Godot)               -> assets/walls, assets/jungle/textures
37  paint_signs.tscn       every painted sign              -> assets/signs, tools/signs_painted.json
38  tests/map_bake.tscn    the map in the corner           -> assets/map/world_atlas.png (last of all)

find_godot.bat (Windows) and find_godot.sh (Mac, Linux) are used by Play.bat, Export.bat and export_windows.sh. The folder export holds what goes beside the finished game.

lint_else.py finds a GDScript trap: an "else" that belongs to the wrong "if" on a one-line statement.

Since 0.15.0 the pictures are stored more tightly than these scripts write them (WebP, or smaller JPEGs; see TEST_REPORT.md). A script that is run again writes PNG and JPEG as before, and the .gltf then names those.
