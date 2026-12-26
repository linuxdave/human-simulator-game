"""What one bumps into on the jungle island.   python3 make_jungle_collision.py <project folder>   ->  adds jungle/* to data/collision.json
"own" means: the shape itself, without its leaves. The big buildings are few, so that they can afford it."""
import json, os, sys
F = os.path.join(sys.argv[1], 'data/collision.json'); C = json.load(open(F))
for n in ('stupa', 'palace', 'temple', 'lighthouse', 'hut', 'lookout', 'outpost', 'gate', 'wreck', 'rope_bridge', 'ashoka', 'tent', 'steps'): C['jungle/' + n] = [{'kind': 'own'}]
C['jungle/obelisk'] = [{'kind': 'box', 'size': [1.5, 9, 1.5], 'at': [0, 4.5, 0]}]
C['jungle/sarcophagus'] = [{'kind': 'box', 'size': [1.28, 1.9, 2.39], 'at': [0, -0.1, 0]}]
C['jungle/campfire'] = [{'kind': 'cyl', 'r': 0.9, 'h': 0.35, 'at': [0, 0.17, 0]}]
C['jungle/column'] = [{'kind': 'box', 'size': [0.9, 0.86, 5.3], 'at': [0, 0.42, 0]}]
json.dump(C, open(F, 'w'), separators=(',', ':')); print(sum(k.startswith('jungle/') for k in C), 'jungle shapes')
