"""One piece of rubbish by name, with its pages looked up in the picture book."""
import json, os
import numpy as np
from kit import *
ITEMS = os.path.join(BUILD, 'items'); _pages = None; _seen = {}


def pages():
    global _pages
    if _pages is None: _pages = json.load(open(os.path.join(ITEMS, 'pages.json')))
    return _pages


def piece(name, level=0, tint=None, pale=False):
    key = (name, level)
    if key not in _seen:
        g = load(os.path.join(ITEMS, '%s_%d.npz' % key)); own = pages()['own'].get(name)
        if own is not None: g.page = np.array(own, float)[np.round(g.page).astype(int)]
        _seen[key] = g
    g = _seen[key].copy()
    if pale: g.page[:] = pages()['pale']; g.gloss[:] = 0.8
    if tint is not None: g.c = g.c * np.asarray(tint)
    return g


def size(name): return json.load(open(os.path.join(ITEMS, name + '.json')))['size']


BAGS = {'black': (None, False), 'white': ((0.95, 0.95, 0.96), True), 'blue': ((0.16, 0.36, 0.78), True), 'yellow': ((0.95, 0.76, 0.12), True), 'green': ((0.18, 0.52, 0.24), True), 'pink': ((0.90, 0.42, 0.58), True)}
SINGLE = {'bag': ('bag', None, False), 'bag_white': ('bag', *BAGS['white']), 'bag_blue': ('bag', *BAGS['blue']), 'bag_yellow': ('bag', *BAGS['yellow']), 'bag_green': ('bag', *BAGS['green'])}
SINGLE.update({n: (n, None, False) for n in 'bag_soil sack carton crate basket_b tub tray drum_a drum_b drum_c tyre rim can tin_a tin_b tin_c oil jug bleach cleaner spray canister canister_b daybed sofa_a sofa_b lounge chair_a chair_b chair_c chair_d drawers shelf desk cabinet nightstand tv_a tv_b microwave stove aircon console gnome duck plunger car barrier trolley rack cushion bucket football rat slippery cupboard suitcase banana armchair spade can_bin generator can_water fridge fridge_mint fridge_open washer toilet toilet_pink bathtub mattress wheelie_green wheelie_blue wheelie_brown pizza pizza_shut flat_a flat_b news_a news_b flyer wrapper carrier_a carrier_b carrier_c plank_a plank_b pallet corrugated pipe roll soda_a soda_b soda_c bottle_a bottle_b fishbone cone bike bike_blue cart teddy swirl log'.split()})
