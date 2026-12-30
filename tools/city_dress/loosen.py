"""What can be knocked over in New Nibbling, taken apart into what it is made of: a cafe is a table, two chairs, two cups and a slice of cake.
Every piece is built once more by the very code that made it (pieces_*.py), only that this time everybody remembers what belongs to what; then the finished piece (.godot/city_build/pieces/<name>.bin) is cut up along those lines, so that its parts look exactly as they did when they still stood together, down to the shadows in the corners.
Each part gets a weight, a sort (how it sounds and flies: see Rumble.SORTS), a solid shape and its place. tools/city_dress/pack_loose.tscn makes assets/city_dress/loose/<name>.res and data/city_dress/loose.json of it.
Blender -b --factory-startup -P tools/city_dress/loosen.py [-- name name* ...]"""
import importlib, json, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bench
EVERY, MODS = {}, []
class Kept(dict):		# each set of pieces begins by forgetting the others
	def clear(s): EVERY.update(s); super().clear()
bench.ALL = Kept()
from bench import *
from mathutils.kdtree import KDTree
for _m in ('pieces_street', 'pieces_window', 'pieces_food', 'pieces_shore', 'pieces_place', 'pieces_alley', 'pieces_yard', 'pieces_play', 'pieces_rubbish'):
	MODS.append(importlib.import_module(_m))
bench.ALL.clear()
OUT = os.path.join(MADE, 'loose'); os.makedirs(OUT, exist_ok=True)

# ---- what things weigh (kilograms), what sort they are, and how they are solid -----------------------------------------------------------------------------
# weight, sort, shape. shape: None: one hull; [heights]: cut there, in the thing's own frame, a hull for each layer; {'cut': heights, 'four': layers, 'skip': layers}: and of those layers only the four corners are solid, or nothing at all; 'cyl' / 'cylz' / 'cylx': a cylinder round y / z / x; 'ball'
ITEMS_ = {
	'cafe_table': (13, 'iron', [0.10, 0.70]), 'round_table_b': (20, 'wood', [0.10, 0.70]), 'long_table': (34, 'wood', [0.70]), 'long_bench': (14, 'wood', None), 'cafe_chair': (5, 'iron', [0.47]), 'iron_chair': (7, 'iron', [0.46]), 'chair_school': (5, 'wood', [0.44]), 'chair_p': (3, 'soft', [0.42]), 'chair_w': (5, 'wood', [0.44]), 'chair_g': (7, 'wood', [0.44]), 'armchair': (22, 'soft', [0.42]), 'rocking': (9, 'wood', [0.44]), 'lounge': (14, 'wood', [0.4]),
	'stool_a': (4, 'iron', None), 'stool_b': (4, 'wood', None), 'stool_c': (4, 'wood', None), 'stool_round': (7, 'iron', None), 'wine_barrel': (34, 'barrel', 'cyl'), 'barrel_a': (30, 'barrel', 'cyl'), 'barrel_broken': (8, 'wood', None), 'crate': (6, 'crate', None), 'basket_b': (1.6, 'crate', None), 'basket_c': (1.6, 'crate', None), 'sack': (24, 'soft', None), 'bag': (5, 'bag', None), 'soil_bag': (18, 'soft', None),
	'tyre': (8, 'rubber', 'cylz'), 'bucket': (1.4, 'tin', None), 'trolley': (12, 'iron', None), 'broom': (0.9, 'wood', None), 'cans': (6, 'bin', None), 'boots': (1.2, 'rubber', None), 'suitcase': (4, 'wood', None), 'toolbox': (6, 'tin', None), 'tool_chest': (9, 'tin', None), 'tool_cart': (24, 'iron', None), 'hose': (3, 'rubber', None), 'dustpan': (0.4, 'tin', None), 'ladder_a': (8, 'wood', None), 'ladder_b': (8, 'wood', None), 'ladder_long': (9, 'wood', None),
	'teacup': (0.25, 'china', None), 'teapot': (0.7, 'china', None), 'goblet': (0.3, 'china', None), 'jug': (0.9, 'china', None), 'jug_metal': (0.8, 'tin', None), 'vase_a': (0.7, 'china', None), 'vase_c': (0.5, 'china', None), 'bowl': (0.4, 'wood', None), 'cake_slice': (0.15, 'fruit', None), 'choc_cake': (0.9, 'soft', None), 'croissant': (0.08, 'fruit', None), 'cheese_box': (0.4, 'wood', None), 'candle_b': (0.4, 'tin', None), 'candles_a': (1.0, 'tin', None), 'cookie_a': (0.04, 'fruit', None), 'bun': (0.08, 'fruit', None),
	'books_a': (1.4, 'book', None), 'books_b': (1.6, 'book', None), 'notebook': (0.4, 'book', None), 'spectacles': (0.04, 'china', None), 'chess_board': (0.8, 'wood', None), 'chess_white': (0.4, 'wood', None), 'chess_black': (0.4, 'wood', None), 'frame_a': (1.0, 'wood', None), 'frame_b': (1.6, 'wood', None), 'mirror': (6, 'wood', None), 'football': (0.45, 'ball', 'ball'), 'baseball': (0.15, 'ball', 'ball'), 'duck': (0.3, 'duck', None), 'horse': (3, 'wood', None),
	'apple': (0.2, 'fruit', 'ball'), 'apple_b': (0.2, 'fruit', 'ball'), 'apple_c': (0.2, 'fruit', 'ball'), 'lemon': (0.12, 'fruit', None), 'lime': (0.1, 'fruit', 'ball'), 'pear': (0.2, 'fruit', None), 'nashi': (0.25, 'fruit', 'ball'), 'onion': (0.15, 'fruit', 'ball'), 'mango': (0.35, 'fruit', None), 'melon': (3.0, 'fruit', 'ball'), 'bananas': (0.7, 'fruit', None), 'kiwi': (0.1, 'fruit', 'ball'), 'pumpkin': (5, 'fruit', None), 'loaf_f': (0.5, 'fruit', None),
	'pot_clay': (3, 'pot', None), 'pot_ceramic': (5, 'pot', None), 'planter_b': (62, 'stone', None), 'plant_bush': (3, 'plant', None), 'plant_small': (2, 'plant', None), 'plant_tall': (5, 'plant', None), 'pachira': (6, 'plant', None), 'bloom_ball': (1.4, 'plant', None), 'bloom_row': (1.4, 'plant', None), 'bloom_bowl': (1.2, 'plant', None), 'shrub_a': (2, 'plant', None), 'shrub_b': (2, 'plant', None), 'shrub_c': (2, 'plant', None), 'can_water': (1.2, 'tin', None),
	'gazania_a': (0.3, 'plant', None), 'gazania_b': (0.3, 'plant', None), 'gazania_c': (0.3, 'plant', None), 'periwinkle_b': (0.3, 'plant', None), 'heather_a': (0.3, 'plant', None), 'heather_b': (0.3, 'plant', None), 'nettle': (0.3, 'plant', None), 'empodium_a': (0.3, 'plant', None), 'weed_a': (0.3, 'plant', None), 'weed_b': (0.3, 'plant', None),
	'rat': (0.4, 'runs', None), 'cat_stone': (4, 'runs', None), 'hydrant': (64, 'iron', None), 'hydrant_old': (64, 'iron', None), 'clock_tall': (32, 'wood', None), 'clock_mantel': (3, 'wood', None), 'clock_alarm': (0.4, 'bell', None), 'boombox': (4, 'tin', None), 'camera_old': (4, 'tin', None), 'till': (9, 'bell', None), 'lifebuoy': (3, 'soft', None), 'life_jacket': (1, 'soft', None), 'ukulele': (0.6, 'wood', None), 'chest': (22, 'wood', None), 'drawers': (22, 'wood', None), 'cabinet_low': (24, 'wood', None),
	'loaf_a': (0.5, 'fruit', None), 'loaf_b': (0.5, 'fruit', None), 'foot': (16, 'iron', None), 'chalkboard': (11, 'board', None), 'periwinkle_a': (0.4, 'plant', None), 'anthurium_a': (0.8, 'plant', None), 'anthurium_b': (0.8, 'plant', None), 'dandelion_a': (0.2, 'plant', None), 'dandelion_b': (0.2, 'plant', None), 'chess_king': (9, 'wood', None), 'frame_c': (2, 'wood', None), 'bull_head': (2, 'wood', None), 'griffin': (15, 'stone', None), 'lantern_oil': (1.4, 'tin', None), 'lantern_wood': (2, 'wood', None), 'sofa': (42, 'soft', [0.42]), 'cushion': (0.7, 'soft', None),
	'radio': (6, 'tin', None), 'gnome': (3, 'pot', None), 'shelf_worn': (16, 'wood', None), 'hat_fisher': (0.15, 'soft', None), 'projector': (6, 'tin', None), 'tv': (12, 'wood', None), 'brass_vase_a': (1.4, 'bong', None), 'brass_pot_a': (1.4, 'bong', None),
	# from the market, and from before the shops
	'counter': (55, 'wood', {'cut': [0.845], 'skip': (1,)}), 'awning': (15, 'sail', {'cut': [2.0], 'four': (0,)}), 'sign': (5, 'board', None), 'wheel': (4, 'barrel', 'cylx'), 'cheese': (2.2, 'cheese', 'cyl'), 'round': (42, 'cheese', 'cyl'), 'ice': (24, 'stone', None), 'baguette': (0.25, 'fruit', None), 'tarp': (3, 'sail', None), 'cup_p': (0.05, 'card', None), 'tub': (1.1, 'tin', None), 'scoop': (0.12, 'soft', None), 'sausage': (0.12, 'fruit', None), 'dog': (0.25, 'soft', None), 'sauce': (0.4, 'tin', None), 'pretzel': (0.12, 'fruit', None), 'rack': (0.8, 'wood', None), 'glass': (0.3, 'china', None),
	'loaf_c': (0.3, 'fruit', None), 'loaf_d': (0.3, 'fruit', None), 'loaf_e': (0.4, 'fruit', None), 'pastry_a': (0.1, 'fruit', None), 'pastry_b': (0.1, 'fruit', None), 'pastry_c': (0.1, 'fruit', None), 'cookie_b': (0.04, 'fruit', None), 'carrot_cake': (0.9, 'soft', None), 'wicker_a': (0.6, 'crate', None), 'elephant': (0.4, 'wood', None), 'brass_vase_b': (1.4, 'bong', None), 'brass_vase_d': (0.8, 'bong', None), 'microscope': (3, 'iron', None), 'magnifier': (0.3, 'tin', None), 'lantern_diya': (0.6, 'tin', None), 'camera_film': (0.1, 'card', None), 'binoculars': (0.8, 'tin', None), 'bust': (22, 'stone', None), 'chess_knight': (0.1, 'wood', None), 'calathea_b': (3, 'plant', None), 'megaphone': (1.0, 'tin', None),
	'barber': (60, 'iron', [0.5]), 'coffee_cart': (130, 'iron', None), 'bale': (9, 'soft', None), 'gas': (14, 'bong', 'cyl'), 'hat': (0.9, 'soft', None), 'notes': (0.1, 'sheet', None), 'coin': (0.02, 'tin', None), 'easel': (4, 'wood', [0.7]), 'bike': (13, 'bell', None), 'box_power': (6, 'tin', None),
	# what comes out of a bin (pieces_rubbish.py)
	'envelope': (0.03, 'sheet', None), 'postcard': (0.03, 'sheet', None), 'parcel': (0.7, 'card', None),
	'peel': (0.09, 'soft', None), 'core': (0.07, 'fruit', None), 'wad': (0.03, 'paper', 'ball'), 'cup': (0.05, 'card', None), 'sock': (0.08, 'soft', None), 'chips': (0.12, 'card', None), 'icecone': (0.16, 'soft', None), 'egg': (0.02, 'china', None), 'cassette': (0.1, 'card', None), 'pizza': (0.14, 'soft', None),
	# what the helpers of the workbench put together
	'carton': (1.2, 'card', None), 'wheelie': (13, 'bin', None), 'lid': (2.2, 'lid', None), 'pallet': (15, 'wood', None), 'cone': (3.2, 'cone', [0.045]), 'paper_box': (31, 'box', [0.27]), 'full': (4, 'crate', None), 'box_of': (1.5, 'crate', None), 'crumb': (0.05, 'paper', None), 'card': (0.5, 'card', None), 'plank': (4, 'wood', None), 'board': (3, 'wood', None), 'pot': (5, 'pot', None), 'zinc': (0.8, 'tin', None), 'fish': (0.6, 'soft', None), 'bottle': (0.5, 'china', None), 'paper': (0.4, 'book', None), 'body': (12, 'wood', None),
}
DIRS = [(math.cos(math.radians(e)) * math.sin(2 * math.pi * (i + 0.25 * (j % 2)) / 16), math.sin(math.radians(e)), math.cos(math.radians(e)) * math.cos(2 * math.pi * (i + 0.25 * (j % 2)) / 16)) for j, e in enumerate((-72, -36, -4, 4, 36, 72)) for i in range(16)] + [(0, 1, 0), (0, -1, 0)]; DIRS = np.array(DIRS)

# ---- the kinds ---------------------------------------------------------------------------------------------------------------------------------------------
# speed: slower than this (metres a second) a car only leans on it. points: for the bowling. out: what comes out of it, and how much of it. same: {part: the part it belongs to}. each: what every loose bit of it is called that nobody else has named.
# weight / sort / shape: {part: other than usual}. stay: what stays where it is. most: no more parts than this, the lowest stay with what they lie in
# nth: {running number of a bit that nobody has named: the part it belongs to} (-list says which is which). own_m: whatever was built in a place of its own is a part of that name. keep: (pail, n): of the plants that follow a pail only every nth is loose. turn: {part: (yaw, pitch, roll) it lies in}, for a shape 'cyl'. open: what nobody has to look into from below
KINDS = {}
def kind(which, **k):
	k.setdefault('speed', 1.2); k.setdefault('points', 10)
	for n in which.split():
		for q in ([x for x in EVERY if x.startswith(n[:-1])] if n.endswith('*') else [n]): KINDS[q] = k
CLOTH_ = {'cloth_round#1': 'cafe_table#1'}
kind('cafe_a cafe_b cafe_c cafe_d cafe_e', points=20, same=CLOTH_); kind('cafe_barrel', points=20); kind('cafe_long', points=40, speed=3.0)
kind('cafe_umbrella', points=35, weight={'body': 7, 'foot': 16}, sort={'body': 'sail', 'foot': 'iron'}, shape={'body': [2.02]}, names={'lathe#1': 'foot#1'})
kind('crates_a crates_b crates_high', points=15); kind('barrels yard_kegs', points=20, speed=2.5); kind('tyres lean_tyres', points=15); kind('pallets', points=15, speed=2.5); kind('quay_pots quay_crates', points=15)
kind('bags_*', points=15); kind('cans_row', points=25, out=['rubbish', 10]); kind('wheelies wheelie_pair', points=25, out=['rubbish', 16], speed=1.8)
kind('cartons', points=15, each='card', same={'card#10': 'card#1'}); kind('lean_cartons', points=15, each='card', same={'card#9': 'card#1'}); kind('pizza_tower', points=25, each='card', weight={'card': 0.22}, sort={'card': 'pizza'})
kind('lean_planks', points=10, each='plank', same={'plank#7': 'plank#6', 'board#1': 'plank#6'}); kind('lean_milk', points=20, each='bottle', same={'bottle#8': 'bottle#7'}); kind('lean_tools lean_pots lean_moved lean_bags', points=15); kind('lean_library', points=20, each='paper', most=24)
kind('cones', points=5, speed=0.6); kind('aboard_*', points=10, weight={'body': 7}, sort={'body': 'board'}); kind('chalk_stand', points=10)
kind('tub_flowers', points=15, speed=3.0, weight={'body': 38}, sort={'body': 'stone'}); kind('tub_bush', points=15, speed=3.0, weight={'body': 30}, sort={'body': 'pot'}); kind('tub_palm', points=20, speed=3.0, same={'body': 'wine_barrel#1'})
kind('trough', points=15, speed=3.5, weight={'body': 46}, sort={'body': 'wood'}); kind('trough_herbs', points=15, speed=4.0, same={'body': 'planter_b#1'}, most=12)
kind('papers_a papers_b papers_c', points=25, speed=3.5, out=['news', 9], same={'body': 'paper_box#1'})
kind('hydrant_a hydrant_b', points=30, speed=5.0, out=['water', 1], stay=('body',), same={'duck#1': 'body'})
kind('bench_long', points=20, speed=4.0, weight={'body': 44}, sort={'body': 'wood'}, shape={'body': [0.47]})
kind('sign_post post_round_*', points=15, speed=3.0, weight={'body': 18}, sort={'body': 'pole'}); kind('stand_*', points=15, speed=3.0, weight={'body': 24}, sort={'body': 'pole'}, shape={'body': [1.38]})
kind('blade_* arm_*', points=0, speed=3.0, weight={'body': 3.5}, sort={'body': 'tin'})		# they hang on a sign_post and go where that goes
kind('show_fruit', points=40, speed=1.5, most=64); kind('show_flowers', points=40, speed=1.5, weight={'body': 14}, most=48, keep=('zinc', 3)); kind('show_books', points=30, speed=2.0, weight={'body': 26}, shape={'body': [0.60]}, out=['news', 6])
kind('rubbish', own=True, points=0, errors=[0.0, 0.004, 0.014]); kind('letters', own=True, points=0, errors=[0.0, 0.004, 0.014], often={'envelope': 4, 'postcard': 3, 'parcel': 1})
kind('show_hats', points=30, weight={'body': 6}, sort={'body': 'wood'}, shape={'body': [0.45]})
kind('show_magic show_ice show_camera show_shoes show_sweets show_toys show_skate show_records show_tools show_antique show_clocks show_cinema show_sails show_sofa', points=30, speed=2.0)

# A letter box is full of other people's letters. One of the two wears a hat that somebody has knitted.
def nth(*rows): return {i: name for a, b, name in rows for i in range(a, b + 1)}
def twos(a, n, name, each=2): return {a + i * each + j: '%s#%d' % (name, i + 1) for i in range(n) for j in range(each)}
kind('post_a', points=30, speed=5.0, weight={'body': 85}, sort={'body': 'box'}, out=['post', 14], nth=twos(17, 4, 'envelope')); kind('post_b', points=30, speed=5.0, weight={'body': 85}, sort={'body': 'box'}, out=['post', 14], nth=nth((16, 41, 'hat#1')))
# The market. A stall is a counter, a roof on four poles, a sign, and everything that lay in good order
ROOF = {'cut': [2.08], 'skip': (0,)}; CART = {'cut': [0.99], 'four': (1,)}
def stall_(name, wire, **k): k['nth'] = {**nth((1, 9, 'sign#1'), (wire, wire + 12, 'awning#1')), **k.get('nth', {})}; k['same'] = {'counter#2': 'counter#1', 'body': 'awning#1', **k.get('same', {})}; k.setdefault('most', 44); kind(name, points=50, speed=4.0, **k)
stall_('stall_cheese', 28, nth={i: 'counter#1' if i % 3 == 0 else 'card#1' for i in range(10, 28)}, same={**{'cheese#%d' % i: 'cheese#12' for i in range(13, 18)}, **{'rat#%d' % i: 'rat#1' for i in range(2, 7)}}, weight={'cheese#12': 22}); stall_('stall_fish', 14, nth=nth((10, 11, 'ice#1'), (12, 13, 'card#1'))); stall_('stall_flowers', 12, nth=nth((10, 11, 'card#1')), keep=('zinc', 4))
stall_('stall_odds', 10); stall_('stall_bread', 18, nth={**{10 + i: 'baguette#%d' % (i + 1) for i in range(6)}, **nth((16, 17, 'card#1'))}); kind('stall_closed', points=40, speed=4.0, nth=nth((1, 1, 'tarp#1'), (2, 3, 'sign#1')))
def cart_(name, wire, **k): k['nth'] = {**nth((wire, wire + 14, 'awning#1')), **k.get('nth', {})}; k['shape'] = {'body': CART, 'awning': ROOF, **k.get('shape', {})}; k['weight'] = {'body': 70, 'awning': 5, **k.get('weight', {})}; k['sort'] = {'body': 'crate', **k.get('sort', {})}; kind(name, points=40, speed=4.0, **k)
cart_('cart_coffee', 21, nth={15 + i: 'cup_p#%d' % (i + 1) for i in range(6)}); cart_('cart_ice', 41, nth={**twos(15, 6, 'tub'), **twos(27, 5, 'scoop'), **nth((37, 40, 'giant#1'))}, weight={'giant': 6}, sort={'giant': 'soft'}, shape={'giant': [3.08]})
cart_('cart_dogs', 41, nth={**{16 + i: 'sausage#%d' % (i + 1) for i in range(7)}, **twos(23, 4, 'dog', 4), 39: 'sauce#1', 40: 'sauce#2'}); cart_('cart_pretzel', 29, nth={**{15 + i: 'pretzel#%d' % (i + 1) for i in range(6)}, **nth((21, 26, 'rack#1')), 23: 'pretzel#7', 25: 'pretzel#8', 27: 'pretzel#9', 28: 'giant#1'}, weight={'giant': 5}, sort={'giant': 'soft'})
cart_('cart_juice', 30, nth={**twos(15, 6, 'glass'), **nth((27, 29, 'giant#1'))}, weight={'giant': 4}, sort={'giant': 'ball'}); kind('coffee_van', points=30, speed=5.0)
# A piano, out for some air; fish on barrels; two great cheeses, ready for the hill; straw for whoever misses the bend; gas for the big stove; where the cats of the quarter eat
kind('show_music', points=50, speed=5.0, weight={'body': 140}, sort={'body': 'piano'}, shape={'body': [0.64]}, nth={7: 'notes#1'}); kind('show_fish', points=30, speed=2.5, nth={1: 'wine_barrel#1', 2: 'wine_barrel#2'})
kind('cheese_wheels', points=40, speed=2.5, nth=nth((1, 2, 'round#1'), (3, 4, 'round#2'), (5, 5, 'plank#1'), (6, 11, 'board#1')), turn={'round#1': (12, 82, 0), 'round#2': (-14, 82, 0)}); kind('bales', points=20, speed=2.0, out=['straw', 1], nth={**twos(1, 5, 'bale', 3), **nth((16, 17, 'board#1'))})
kind('lean_gas', points=20, speed=2.0, nth={**nth((1, 2, 'gas#1'), (4, 5, 'gas#2'), (7, 8, 'gas#3'))}, stay=('body', 'box_power#1')); kind('lean_diner', points=15, nth={**twos(1, 3, 'bowl'), 7: 'cushion#1', 8: 'crumb#1', 9: 'crumb#2', 10: 'crumb#1'}, stay=('body',), sort={'bowl': 'tin'})
kind('busker', points=30, nth={**{2 + i: 'coin#%d' % (i + 1) for i in range(14)}, **nth((16, 18, 'board#1'))}, stay=('body',)); kind('easels', points=30, own_m='easel', stay=('body',)); kind('show_bikes', points=30, own_m='bike'); kind('show_barber', points=30, speed=3.0, nth=nth((1, 8, 'board#1'))); kind('barber_pole', points=15, speed=3.0, weight={'body': 16}, sort={'body': 'pole'})


# ---- who belongs to whom -----------------------------------------------------------------------------------------------------------------------------------
Whole = bench.Piece
class Apart(Whole):
	"""A piece that remembers which of its corners came from what."""
	def __init__(p, name, *a, **k): super().__init__(name, *a, **k); p.heads, p.tags, p.now, p.used, p.each, p.prim = [], [], None, {}, Apart.rule.get('each'), {}; p.hollow = []; p.lidded = set(); p.boards = 0; p.count = 0; p.ms = []
	def fresh(p, what): n = p.used.get(what, 0) + 1; p.used[what] = n; return '%s#%d' % (what, n)
	def tag(p):
		if p.now: return p.now
		own = p.rule.get('own_m')		# what was built in a place of its own is a thing of its own: a bicycle, an easel
		if own and np.abs(p.M - np.eye(4)).max() > 1e-6:
			for i, m in enumerate(p.ms):
				if np.abs(m - p.M).max() < 1e-6: return '%s#%d' % (own, i + 1)
			p.ms.append(p.M.copy()); return '%s#%d' % (own, len(p.ms))
		return p.fresh(p.each) if p.each else 'body'
	def add(p, g, M=None, tint=None):
		t = p.named
		if t is None and p.now is None: p.count += 1; t = p.rule.get('nth', {}).get(p.count)
		t = t or p.tag(); p.heads.append((len(p.g.p), t))
		if '-list' in sys.argv: q = (g.p if M is None else (np.hstack([g.p, np.ones((len(g.p), 1))]) @ np.asarray(M).T)[:, :3]); q = (np.hstack([q, np.ones((len(q), 1))]) @ p.M.T)[:, :3]; print('  %3s %-14s mid %s size %s' % (p.count if p.now is None and p.named is None else '', t, np.round((q.min(0) + q.max(0)) / 2, 2), np.round(np.ptp(q, axis=0), 2)))
		return super().add(g, M, tint)
	named = None
	def lathe(p, *a, **k):		# some of them have a name of their own (KINDS names)
		n = p.prim.get('lathe', 0) + 1; p.prim['lathe'] = n; p.named = p.rule.get('names', {}).get('lathe#%d' % n) if not p.now else None
		try: return super().lathe(*a, **k)
		finally: p.named = None
	pail, stuck = None, 0
	def thing(p, name, *a, **k):
		t = None
		if p.pail and not p.now and ITEMS_.get(name, (0, ''))[1] == 'plant': p.stuck += 1; t = p.pail if p.stuck % p.rule['keep'][1] != 1 else None		# most of a bunch stays in its pail, and one flower jumps out
		p.tags.append(t or p.now or (p.fresh(p.each) if p.each and p.each == 'crumb' else p.fresh(name))); return super().thing(name, *a, **k)
	def under(p, what, f, *a, **k):
		if p.now or p.each == 'crumb': return f(p, *a, **k)
		p.now = p.fresh(what)
		if what == p.rule.get('keep', ('',))[0]: p.pail, p.stuck = p.now, 0
		try: return f(p, *a, **k)
		finally: p.now = None
	def board(p, *a, **k):
		p.boards += 1
		try: return Whole.board(p, *a, **k) if p.now or not (p.each or p.rule.get('own_m')) else p.under('board', Whole.board, *a, **k)
		finally: p.boards -= 1
	def box(p, *a, **k):		# the one box of a bin on wheels is its lid
		p.named = p.now.replace('wheelie', 'lid') if p.now and p.now.startswith('wheelie') and not p.boards and p.now not in p.lidded else None; p.lidded.add(p.now)
		try: return super().box(*a, **k)
		finally: p.named = None
	def taper(p, bottom, top, h, at=(0, 0, 0), page='paint', tint=(1, 1, 1), yaw=0, pitch=0, roll=0, k=0.7, gloss=1.0, lid=True, solid=False):
		if p.now and p.now.startswith('wheelie'): p.hollow.append((p.now, p.M @ mat(at, yaw, pitch, roll), bottom, top, h, tint))
		return super().taper(bottom, top, h, at, page, tint, yaw, pitch, roll, k, gloss, lid, solid)
	def pile(p, names, at, wide, deep, n, layers=1, *a, **k):
		"""What lies on top may roll away; what lies under it stays in its box."""
		box = p.now; i = len(p.tags); p.now = None; r = Whole.pile(p, names, at, wide, deep, n, layers, *a, **k); p.now = box; top = max(int(n * (1 - 0.30 * (layers - 1))), 1)
		for j in range(i, len(p.tags) - top): p.tags[j] = box or 'body'
		return r
	def done(p): Apart.last = p
def wrap(name, what):
	for m in MODS:
		f = getattr(m, name, None)
		if f is None or getattr(f, 'wrapped', False): continue
		def g(p, *a, _f=f, **k): return p.under(what, _f, *a, **k)
		g.wrapped = True; setattr(m, name, g)
for _n, _w in (('carton', 'carton'), ('cone', 'cone'), ('wheelie', 'wheelie'), ('pallet', 'pallet'), ('paper_box', 'paper_box'), ('full', 'full'), ('box_of', 'box_of'), ('cloth_round', 'cloth_round'), ('pot', 'pot'), ('zinc', 'zinc'), ('fish', 'fish'), ('awning', 'awning'), ('counter', 'counter'), ('_steps', 'counter'), ('cheese', 'cheese'), ('wheel', 'wheel')): wrap(_n, _w)
for _n in MODS[-1].NAMES:		# the rubbish: each a thing of its own
	_f = getattr(MODS[-1], _n); setattr(MODS[-1], _n, (lambda p, *a, _f=_f, _n=_n, **k: p.under(_n, _f, *a, **k)))
for _m in MODS:
	_f = getattr(_m, 'crumbs', None)
	if _f is None or getattr(_f, 'wrapped', False): continue
	def _g(p, *a, _f=_f, **k):
		old, p.each = p.each, 'crumb'
		try: return _f(p, *a, **k)
		finally: p.each = old
	_g.wrapped = True; _m.crumbs = _g
class Together(Whole):		# the same, when it is only to be made
	def under(p, what, f, *a, **k): return f(p, *a, **k)
bench.Piece = Apart


# ---- cutting -----------------------------------------------------------------------------------------------------------------------------------------------
OURS = os.path.join(MADE, 'loose_own'); os.makedirs(OURS, exist_ok=True)		# what is only ever seen loose is not one of the city's pieces (pack_pieces.gd)
def read(name):
	"""The finished piece: for each surface its corners, and its triangles in each grade."""
	b = open(os.path.join(OURS if KINDS[name].get('own') else RAW, name + '.bin'), 'rb').read(); h = int.from_bytes(b[:4], 'little'); head = json.loads(b[4:4 + h]); at = 4 + h; S_ = []
	def take(n, w, t='<f4'):
		nonlocal at
		a = np.frombuffer(b, t, n * w, at).reshape(n, w); at += n * w * 4; return a
	for s in head['surfaces']: n = s['vertices']; A = [take(n, w) for w in (3, 3, 4, 2, 2, 4)]; S_.append((s['part'], A, [take(q // 3, 3, '<i4') for q in s['levels']]))
	return head, S_
def nearest(p0, tags, q):
	if not len(q): return np.zeros(0, int)
	t = KDTree(len(p0)); [t.insert(tuple(v), i) for i, v in enumerate(p0)]; t.balance(); return tags[np.array([t.find(tuple(v))[1] for v in q])]
def hull(v, most=30, thin=0.026):
	"""A few corners that say how large something is. Nothing is thinner than paper board, or it would fall through the ground."""
	v = np.asarray(v, float); c = v.mean(0); q = v - c; _, _, ax = np.linalg.svd(q[:: max(len(q) // 3000, 1)], full_matrices=False) if len(q) > 3 else (0, 0, np.eye(3)); r = q @ ax.T; w = np.ptp(r, axis=0); keep_ = np.unique((q @ DIRS.T).argmax(0)); u = v[keep_]
	if w.min() < thin: n = ax[w.argmin()]; m = (u - c) @ n; mid = (m.max() + m.min()) / 2; u = u - np.outer(m - mid, n); u = np.vstack([u - n * thin / 2, u + n * thin / 2])
	pick = [int(u[:, 1].argmin())]; d = np.linalg.norm(u - u[pick[0]], axis=1); size_ = np.linalg.norm(np.ptp(u, axis=0))
	while len(pick) < min(most, len(u)):
		i = int(d.argmax())
		if d[i] < min(size_ * 0.02, max(w.min(), thin) * 0.4): break		# (a pole is long and thin, and still not flat)
		pick.append(i); d = np.minimum(d, np.linalg.norm(u - u[i], axis=1))
	return u[pick]
def shapes(spec, v, M=None, tri=None):
	"""spec: see ITEMS_. v: the corners in the piece's frame. M: how the thing stands in it. tri: its triangles, corner by corner: a pole has corners at its two ends only, so where it is cut through it needs new ones. What comes out is a list for pack_loose.gd: hulls, cylinders and balls."""
	M = np.eye(4) if M is None else M; k = np.linalg.norm(M[:3, 0]); R = M[:3, :3] / k; o = (v - M[:3, 3]) @ R			# in the thing's own frame, but as large as it is here
	out = lambda q: [round(float(x), 4) for x in (q @ R.T + M[:3, 3]).ravel()]
	if spec in ('cyl', 'cylz', 'cylx', 'ball'):
		lo, hi = o.min(0), o.max(0); c = (lo + hi) / 2; s = hi - lo
		if spec == 'ball': return [['ball', *out(c), round(float(s.mean() / 2), 4)]]
		a = {'cylx': 0, 'cyl': 1, 'cylz': 2}[spec]; r = float(np.delete(s, a).mean() / 2); return [['cyl', *out(c), *[round(float(x), 4) for x in R[:, a]], round(r, 4), round(float(s[a]), 4)]]
	if not spec: return [['hull', out(hull(o))]]
	four, none = (spec.get('four', ()), spec.get('skip', ())) if isinstance(spec, dict) else ((), ()); spec = spec['cut'] if isinstance(spec, dict) else spec
	lines = [-1e9, *[h * k for h in spec], 1e9]; got = []; mid = (o.min(0) + o.max(0)) / 2; new = {}
	if tri is not None and len(tri):
		e = (np.asarray(tri, float) - M[:3, 3]) @ R; e = np.concatenate([e[:, [0, 1]], e[:, [1, 2]], e[:, [2, 0]]])
		for h in lines[1:-1]: s = (e[:, 0, 1] - h) * (e[:, 1, 1] - h) < 0; a_, b_ = e[s, 0], e[s, 1]; new[h] = a_ + (b_ - a_) * ((h - a_[:, 1]) / (b_[:, 1] - a_[:, 1]))[:, None]
	for i, (a, b) in enumerate(zip(lines[:-1], lines[1:])):
		q = np.vstack([o[(o[:, 1] >= a - 0.004) & (o[:, 1] <= b + 0.004)], *[new[h] for h in (a, b) if h in new]])
		if i in none: continue
		if i in four:		# only its four poles are there, and nothing between them
			for sx in (-1, 1):
				for sz in (-1, 1):
					w = q[((q[:, 0] - mid[0]) * sx > 0) & ((q[:, 2] - mid[2]) * sz > 0)]
					if len(w) >= 4: got.append(['hull', out(hull(w, 10))])
		elif len(q) >= 4: got.append(['hull', out(hull(q, 22))])
	return got


def inside(M, bottom, top, h, tint, wall=0.016):
	"""What one sees of a bin once its lid has gone: four walls, a floor, a rim, and the dark."""
	(a, b), (c, d) = np.array(bottom) / 2 - wall, np.array(top) / 2 - wall; (C1, D1) = np.array(top) / 2; g = Geo(); y0 = 0.02; ring = lambda x, y, z: np.array([(-x, y, z), (x, y, z), (x, y, -z), (-x, y, -z)], float); B, T, R = ring(a, y0, b), ring(c, h, d), ring(C1, h, D1); t = np.array(tint, float)
	for i in range(4):
		j = (i + 1) % 4; q = np.array([B[i], B[j], T[j], T[i]]); n = np.cross(q[3] - q[0], q[1] - q[0]); n /= np.linalg.norm(n); rows = np.linspace(0, 1, 5); P0 = np.vstack([np.stack([q[0] + (q[3] - q[0]) * u, q[1] + (q[2] - q[1]) * u]) for u in rows]); uv = np.array([(x, -u * h) for u in rows for x in (0.0, 0.5)]) * 0.8 + (i * 0.31, 0); f = []
		for k in range(4): f += [[2 * k, 2 * k + 3, 2 * k + 1], [2 * k, 2 * k + 2, 2 * k + 3]]
		g.put(P0, np.tile(n, (10, 1)), uv, f, P['paint'], t * 0.62, 1.0, np.repeat(0.20 + 0.62 * rows ** 1.6, 2)); g.put([R[i], R[j], T[j], T[i]], np.tile([0, 1.0, 0], (4, 1)), [(0, 0), (0.5, 0), (0.5, 0.02), (0, 0.02)], [[0, 1, 2], [0, 2, 3]], P['paint'], t * 0.9, 1.0, np.full(4, 0.9))
	g.put(B, np.tile([0, 1.0, 0], (4, 1)), B[:, [0, 2]], [[0, 1, 2], [0, 2, 3]], P['earth'], (0.5, 0.45, 0.4), 1.0, np.full(4, 0.2)); return g.moved(M)


def underside(A, tris, low):
	"""What stands on the ground has never needed a bottom. As soon as it rolls one looks right through it: every ring of open edges down there gets one, as dark as earth."""
	p, n = A[0], A[1]; key = {}; w = np.array([key.setdefault(tuple(q), len(key)) for q in np.round(p * 4000).astype(int)]); go = {}
	for t in tris:
		a, b, c = w[t]
		for e in ((a, b), (b, c), (c, a)): go[e] = go.get(e, 0) + 1
	first = {}; [first.setdefault(int(k), i) for i, k in enumerate(w)]; nxt = {}
	for (a, b), m in go.items():
		if a != b and (b, a) not in go: nxt.setdefault(int(a), int(b))
	out = []; used = set(); face = np.cross(p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]]); turn = np.sign((face * n[tris[:, 0]]).sum()) or 1.0
	for a in list(nxt):
		ring = []
		while a in nxt and a not in used: used.add(a); ring.append(a); a = nxt[a]
		if len(ring) < 7 or a != ring[0]: continue
		i = np.array([first[k] for k in ring]); q = p[i]; c = q.mean(0); r = q - c; s = np.roll(r, -1, 0); area = abs((r[:, 0] * s[:, 2] - r[:, 2] * s[:, 0]).sum()) / 2
		if np.ptp(q[:, 1]) > 0.006 or c[1] > low + 0.035 or area < 0.0008: continue
		m = len(q); g = Geo(); t = np.array([[0, j + 1, (j + 1) % m + 1] for j in range(m)]); v = np.vstack([[c], q]); up = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])[:, 1].sum(); t = t if up * -1.0 * turn > 0 else t[:, ::-1]
		g.put(v, np.tile([0, -1.0, 0], (m + 1, 1)), v[:, [0, 2]] * 1.2, t[:, ::-1], int(round(float(np.median(A[4][i, 0])))), np.median(A[5][i, :3], 0) * 0.55 + 0.004, 1.0, np.concatenate([[0.75], np.full(m, 0.55)])); out.append((g, math.sqrt(area / math.pi)))
	return out


def part_of(tag): return tag.split('#')[0]
def cut(name):
	rule = KINDS[name]; Apart.rule = rule
	if rule.get('own'): bench.Piece, bench.RAW = Together, OURS; EVERY[name](); bench.Piece, bench.RAW = Apart, RAW
	EVERY[name](); p = Apart.last; share = p.share; assert not p.most, 'made finer, which nobody has taught me'
	head, S_ = read(name); own = p.g; same = rule.get('same', {}); fix = lambda t: same.get(t, t)
	names = []; idx = {}
	def no(t):
		t = fix(t)
		if t not in idx: idx[t] = len(names); names.append(t)
		return idx[t]
	mine = np.zeros(len(own.p), int); H = p.heads + [(len(own.p), None)]
	for (a, t), (b, _) in zip(H[:-1], H[1:]):
		if b > a: mine[a:b] = no(t)
	T = [no(t) for t in p.tags]; L = []
	for grade in range(3):
		g = Geo(); w = []
		if own.tris(): q = own if grade == 0 else plainer(own, max(int(own.tris() * share[grade - 1]), 40), 40); g.add(q); w.append(mine if grade == 0 else nearest(own.p, mine, q.p))
		for (n, M, tint, least, plain), t in zip(p.things, T):
			if grade <= least: h = thing(n, min(grade + plain, 2)); g.add(h, M, tint); w.append(np.full(len(h.p), t))
		g.w = np.concatenate(w); L.append(g)
	fine = L[0]; count = rule.get('most', 999); pts = [fine.p[np.unique(fine.t[fine.w[fine.t[:, 0]] == i])] for i in range(len(names))]
	if p.slope: raise SystemExit('on a slope: ' + name)
	loose = [i for i in range(len(names)) if len(pts[i])]
	if len(loose) > count:			# too many: the smallest of those that lie lowest stay with the largest thing under them
		big = sorted(loose, key=lambda i: -np.prod(np.ptp(pts[i], axis=0) + 0.02)); keep_ = set(big[:max(count // 4, 1)]); rest = sorted([i for i in loose if i not in keep_], key=lambda i: -pts[i][:, 1].mean()); keep_ |= set(rest[:count - len(keep_)]); to = {}
		for i in loose:
			if i in keep_: continue
			c = pts[i].mean(0); to[i] = min((j for j in big[:max(count // 4, 1)]), key=lambda j: np.linalg.norm(np.maximum(np.maximum(pts[j].min(0) - c, c - pts[j].max(0)), 0)) + 0.1 * np.linalg.norm(pts[j].mean(0) - c))
		for g in L: g.w = np.array([to.get(i, i) for i in range(len(names))])[g.w]
		pts = [fine.p[np.unique(fine.t[fine.w[fine.t[:, 0]] == i])] for i in range(len(names))]
	# the same order in which bench.Piece.done laid the corners down
	W = {}
	for part, a, b in (('book', 0, 1000), ('leaf', 1000, 2000), ('print', 2000, 9000)):
		Q = []
		for g in L: tri = g.t[(g.page[g.t[:, 0]] >= a) & (g.page[g.t[:, 0]] < b)]; u = np.unique(tri); Q.append((g.p[u], g.w[u], len(tri)))
		if Q[0][2]: Q = [q for i, q in enumerate(Q) if i == 0 or 0 < q[2] < Q[i - 1][2] * 0.9]; W[part] = (np.vstack([q[0] for q in Q]), np.concatenate([q[1] for q in Q]))
	assert set(W) == set(s[0] for s in S_), (name, 'surfaces', list(W), [s[0] for s in S_])
	for part, A, _ in S_:
		q = W[part][0]; assert len(q) == len(A[0]), (name, part, 'corners', len(q), len(A[0])); off = float(np.abs(q - A[0]).max()); assert off < 2e-4, (name, part, 'not where it was', off)
	body = []; parts = []; things_ = {}
	for (n, M, *_), t in zip(p.things, T): things_.setdefault(t, (n, M))
	for i, n in enumerate(names):
		v = pts[i]
		if not len(v): continue
		what = part_of(n); it = ITEMS_.get(what); look = lambda key: rule.get(key, {}).get(n, rule.get(key, {}).get(what)); lo, hi = v.min(0), v.max(0); k = 1.0; M = None
		if i in things_ and part_of(n) == things_[i][0]: M = things_[i][1]; k = float(np.linalg.norm(M[:3, 0]))
		if M is None and n in rule.get('turn', {}): M = mat((0, 0, 0), *rule['turn'][n])
		if it is None: vol = float(np.prod(np.maximum(hi - lo, 0.02))); it = (min(max(vol * 90, 0.05), 40), 'wood', None); print('  LOOSE ? %s: nobody knows what %s weighs, %.2f kg' % (name, what, it[0]))
		kg = look('weight') or min(it[0] * k ** 2.4, it[0] + 40); sort = look('sort') or it[1]; form = look('shape') or it[2]; sh = shapes(form, v, M, fine.p[fine.t[fine.w[fine.t[:, 0]] == i]]); c = middle(sh); surf = []
		more = [inside(M_, a_, b_, h_, c_) for t_, M_, a_, b_, h_, c_ in p.hollow if fix(t_) == n]; flat = [(M_, h_) for t_, M_, a_, b_, h_, c_ in p.hollow if fix(t_) == n]
		for part, A, levels in S_:
			w = W[part][1]; mine_ = np.nonzero(w == i)[0]
			if not len(mine_): continue
			ren = np.full(len(w), -1); ren[mine_] = np.arange(len(mine_)); lv = []
			for t in levels: q = t[w[t[:, 0]] == i]; ok = (ren[q] >= 0).all(1); lv.append(ren[q[ok]])
			if not len(lv[0]): continue
			for M_, h_ in flat if part == 'book' else []:		# the bin was closed under its lid
				at_ = (A[0][mine_] - M_[:3, 3]) @ M_[:3, :3]; top_ = (np.abs(at_[:, 1] - h_) < 0.004) & (A[1][mine_] @ M_[:3, 1] > 0.9); lv = [q[~top_[q].all(1)] for q in lv]
			ok_ = [0]; [ok_.append(j) for j in range(1, len(lv)) if 0 < len(lv[j]) < len(lv[ok_[-1]]) * 0.92]; lv = [lv[j] for j in ok_]; u = np.unique(np.concatenate([q.ravel() for q in lv])); r2 = np.full(len(mine_), -1); r2[u] = np.arange(len(u)); B = [a[mine_[u]] for a in A]; lv = [r2[q] for q in lv]
			low_ = [] if part != 'book' or sort in ('sheet', 'paper', 'plant', 'sail', 'runs', 'book') or n in rule.get('open', ()) else underside(B, lv[0], lo[1])
			if low_ and '-list' in sys.argv: print('  bottom of %s: %s' % (n, ', '.join('%.2f' % r for _, r in low_)))
			for q in (more if part == 'book' else []) + [g for g, _ in low_]: q = q.copy(); q.t = q.t[:, ::-1]; e = [q.p, q.n, tangents(q), q.uv, np.stack([q.page, q.gloss], 1), np.hstack([q.c, q.ao[:, None]])]; lv = [np.vstack([l, q.t + len(B[0])]) for l in lv]; B = [np.vstack([x, y]) for x, y in zip(B, e)]
			P0 = B[0] - np.asarray(c, '<f4')
			surf.append({'part': part, 'errors': [rule.get('errors', head['errors'])[j] for j in ok_], 'vertices': len(B[0]), 'levels': [int(q.size) for q in lv]}); body += [P0.astype('<f4').tobytes(), *[a.astype('<f4').tobytes() for a in B[1:]], *[q.astype('<i4').tobytes() for q in lv]]
		if surf: parts.append({'name': n, 'at': [round(float(x), 4) for x in c], 'kg': round(float(kg), 3), 'sort': 'stay' if n in rule.get('stay', ()) else sort, 'shapes': sh, 'surfaces': surf, 'often': rule.get('often', {}).get(what, 2), 'size': [round(float(x), 3) for x in hi - lo]})
	lo, hi = fine.p.min(0), fine.p.max(0); out = {'kind': name, 'errors': head['errors'], 'speed': rule['speed'], 'points': rule['points'], 'out': rule.get('out', []), 'box': [round(float(x), 3) for x in (*lo, *hi)], 'parts': parts}
	j = json.dumps(out).encode(); open(os.path.join(OUT, name + '.bin'), 'wb').write(len(j).to_bytes(4, 'little') + j + b''.join(body)); print('LOOSE %-16s %2d parts, %.0f kg: %s' % (name, len(parts), sum(q['kg'] for q in parts), ', '.join('%s %s' % (q['name'], q['sort']) for q in parts))[:400], flush=True)
def middle(sh):
	"""Where the weight of it is, more or less: the middle of its shapes, the larger the more it counts."""
	c, w = np.zeros(3), 0.0
	for s in sh:
		if s[0] == 'hull': q = np.array(s[1]).reshape(-1, 3); m = q.mean(0) * 0.5 + (q.min(0) + q.max(0)) * 0.25; v = float(np.prod(np.ptp(q, axis=0)))
		elif s[0] == 'ball': m, v = np.array(s[1:4]), s[4] ** 3 * 4
		else: m, v = np.array(s[1:4]), s[7] ** 2 * 3 * s[8]
		c += m * v; w += v
	return c / max(w, 1e-9)


if __name__ == '__main__':
	import traceback
	only = wanted()
	for n in KINDS:
		if only and not any(n == o or o.endswith('*') and n.startswith(o[:-1]) for o in only): continue
		if n not in EVERY: print('LOOSE FAILED %s: nobody makes it' % n); continue
		try: cut(n)
		except Exception: print('LOOSE FAILED %s\n%s' % (n, traceback.format_exc()[-700:]), flush=True)
