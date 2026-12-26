"""Trees, plants, buildings, a wreck and hats for the jungle island, all from 0 A.D. by Wildfire Games (CC BY-SA 3.0).
   python3 make_jungle.py <project folder> <0 A.D. art folder>      ->  assets/jungle, assets/jungle_hats
The tools are those of make_farm.py."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); sys.argv = [sys.argv[0], sys.argv[1], sys.argv[2], '-']
src = open(os.path.join(HERE, 'make_farm.py')).read().split('SOUP = {}')[0].replace("'farm_'", "'jungle_'").replace("'farm_ao_'", "'jungle_ao_'").replace("if v.get('file') and os.path", "if v.get('file') and v.find('mesh') is None and os.path").replace("LEAF = r'gaia/(", "LEAF = r'gaia/(palm|banana|bamboo|banyan_leaves|teak\\.|plant_|shrub|ferns|giantcane|reeds|tree_baobab\\.|tree_baobab_dead|tree_carob|poplar_a|").replace("assets/farm'), '0 A.D. by Wildfire Games, http://www.wildfiregames.com, and Windmill by ahedov, both CC", "assets/jungle'), '0 A.D. by Wildfire Games, http://www.wildfiregames.com, CC"); src = src.replace('leaf = bool(re.search(LEAF, k))', "leaf = bool(re.search(LEAF, k)) and 'trunk' not in k"); exec(src); SOUP = {}; P.thrifty = True
MR, FA, PR = ST + 'mauryas/', FL, SP + 'mauryas/'
# trees and plants: name, actor, size
for n, a, k, r in (('palm', 'palm_tropical', .47, 0), ('palm_tall', 'palm_tropical_tall', .50, 0), ('palm_areca', 'palm_areca', .42, 0), ('palm_royal', 'palm_royal', .50, 0), ('banana', 'banana', .40, 0), ('bamboo_a', 'bamboo', .50, 1), ('bamboo_b', 'bamboo_02', .52, 1), ('banyan', 'banyan', .66, 1), ('baobab', 'baobab_new', .50, 1), ('teak', 'teak', .50, 1), ('fig', 'fig', .52, 1)): put(n, gather(TR + a + '.xml'), k, round_leaves=bool(r))
for n, a, k in (('bush_big', 'bush_tropic_a', .42), ('bush_small', 'bush_tropic_b', .42), ('plant_a', 'plant_tropic_a', .42), ('plant_low', 'plant_tropic_large', .42), ('shrub_palm', 'shrub_tropic_palm', .44), ('shrub_a', 'shrub_tropic_plant_a', .40), ('shrub_b', 'shrub_tropic_plant_b', .40), ('shrub_flower', 'shrub_tropic_plant_flower', .42), ('ferns', 'ferns', .40), ('cane', 'reeds_giant', .42), ('reeds', 'reeds_pond_lush_a', .36), ('fan', 'shrub_fanpalm', .46)): put(n, gather(FL + a + '.xml'), k)
# buildings
def swing(parts, k, left=82, right=94):
    """the gate stands open: no bar, and both doors turned about their hinges"""
    T = TURN[:3, :3]
    for q in parts:
        f = q['p'] @ T.T * k; ids = {}; r = np.array([ids.setdefault(tuple(np.round(a, 3)), len(ids)) for a in f]); par = list(range(len(ids)))
        def top(a):
            while par[a] != a: par[a] = par[par[a]]; a = par[a]
            return a
        for a, b, c in r[q['t']]: par[top(a)] = top(b); par[top(b)] = top(c)
        lab = np.array([top(a) for a in r]); gone = np.zeros(len(f), bool); p, n = q['p'].copy(), q['n'].copy()
        for l in set(lab.tolist()):
            w = lab == l; lo, hi = f[w].min(0), f[w].max(0)
            if max(abs(lo[2]), abs(hi[2])) > 0.5 or max(abs(lo[0]), abs(hi[0])) > 3.14 or hi[1] > 5.8: continue
            if lo[0] < -1 and hi[0] > 1: gone |= w; continue
            s = -1 if lo[0] + hi[0] < 0 else 1; a = math.radians(left if s < 0 else -right); R = np.array([[math.cos(a), 0, math.sin(a)], [0, 1, 0], [-math.sin(a), 0, math.cos(a)]]); h = np.array([2.98 * s, 0, 0]); p[w] = ((f[w] - h) @ R.T + h) / k @ T; n[w] = n[w] @ T.T @ R.T @ T
        q['p'], q['n'] = p, n; q['t'] = q['t'][~gone[q['t']].any(1)]
    return parts
for n, a, k in (('temple', MR + 'temple', .64), ('palace', MR + 'palace', .58), ('stupa', MR + 'big_stupa', .44), ('hut', MR + 'house', .60), ('lookout', MR + 'wooden_tower', .66), ('outpost', MR + 'outpost', .60), ('gate', MR + 'wall_gate', .44), ('lighthouse', ST + 'ptolemies/lighthouse', .56), ('tent', ST + 'tent_kush', .50), ('ashoka', PR + 'ashoka_pillar', .50)): put(n, swing(gather(a + '.xml'), k) if n == 'gate' else gather(a + '.xml'), k)
for n, a, k in (('wreck', 'shipwreck_sail_boat', .74), ('obelisk', 'obelisk', .52), ('rope_bridge', 'broken_rope_bridge_long', .50), ('column', 'column_doric_fallen', .46), ('campfire', 'campfire', .42), ('sarcophagus', 'ptol_statues_sphynx_base', .50)): put(n, gather(EY + a + '.xml'), k)
def steps(tex, wide=20.0, n=21, rise=0.34, deep=0.46, cheek=1.3):
    """stone steps down into the water, cut from the temple's own masonry; the middle of the top edge is at 0, 0, 0 and they go down to the south"""
    r = np.random.default_rng(5); V, N_, UV, T = [], [], [], []; M = 1 / 1024 * 70.6      # picture units a metre, so that the stones are as large as the temple's
    def quad(a, b, c, d, nrm, uv):
        k = len(V); V.extend([a, b, c, d]); N_.extend([nrm] * 4); UV.extend(uv); T.extend([[k, k + 1, k + 2], [k, k + 2, k + 3]])
    def slab(x0, x1, z0, z1, y, joint=2.0):      # looked at from above: smooth stone, a new piece every two metres
        m = max(1, round((x1 - x0) / joint)); e = np.linspace(x0, x1, m + 1)
        for a, b in zip(e[:-1], e[1:]):
            du, dv = (z1 - z0) * M, (b - a) * M; u, v = r.uniform(410 / 1024, max(412 / 1024, 612 / 1024 - du)), r.uniform(6 / 1024, max(8 / 1024, 408 / 1024 - dv)); quad([a, y, z0], [a, y, z1], [b, y, z1], [b, y, z0], [0, 1, 0], [[u, v], [u + du, v], [u + du, v + dv], [u, v + dv]])
    def wall(a, b, y0, y1, row=0):      # from a to b along the ground, looked at from the right-hand side; whole rows of bricks
        a, b = np.array(a, float), np.array(b, float); L = np.linalg.norm(b - a); d = (b - a) / L; nrm = [-d[1], 0, d[0]]; u0 = r.uniform(0, 1); y = y1
        while y > y0 + 1e-6:
            h = min(rise, y - y0); v = (745 + 24 * (row % 5)) / 1024; row += 1; w = v + h / rise * 24 / 1024
            quad([a[0], y, a[1]], [a[0], y - h, a[1]], [b[0], y - h, b[1]], [b[0], y, b[1]], nrm, [[u0, v], [u0, w], [u0 + L * M, w], [u0 + L * M, v]]); y -= h
    X = wide / 2; slab(-X, X, -1.3, 0, 0)
    for i in range(n): wall([-X, i * deep], [X, i * deep], -(i + 1) * rise, -i * rise, i); slab(-X, X, i * deep, (i + 1) * deep, -(i + 1) * rise)
    wall([-X, n * deep], [X, n * deep], -n * rise - 2.4, -n * rise)
    for s in (-1, 1):      # three big blocks go down along each side
        for j, (z0, z1, top) in enumerate(((-1.3, 1.5, 0.62), (1.5, 4.6, -1.35), (4.6, n * deep + 0.3, -3.6))):
            a, b = sorted((s * X, s * (X + cheek))); lo = top - (2.2 if j == 0 else 3.4); slab(a - 0.06, b + 0.06, z0, z1 + 0.06, top, 9); wall([a, z1], [b, z1], lo, top); wall([a, z0], [a, z1], lo, top); wall([b, z1], [b, z0], lo, top); wall([b, z0], [a, z0], lo, top)
    p, m = np.array(V, float), TURN[:3, :3]; uv = np.array(UV); return [{'mesh': 'steps', 'tex': tex, 'p': p @ m, 'n': np.array(N_, float) @ m, 'u': np.c_[uv[:, 0], 1 - uv[:, 1]], 'u2': np.zeros((len(p), 2)), 't': np.array(T), 'top': False}]


put('steps', steps(next(q['tex'] for q in gather(MR + 'temple.xml') if q['tex']['baseTex'].endswith('maur_struct.png') or 'maur_struct.' in q['tex']['baseTex'])), 1.0)
P.save('jungle'); JUNGLE = P
P = Pack(os.path.join(OUT, 'assets/jungle_hats'), '0 A.D. by Wildfire Games, http://www.wildfiregames.com, CC BY-SA 3.0 (http://creativecommons.org/licenses/by-sa/3.0/); changed: size'); TURN = np.eye(4)
for n, a in (('crown', 'helmets/pers_crown'), ('turban', 'heads/maur_hero_big_turban'), ('rice_hat', 'helmets/han_ricehat')):
    q = gather('props/units/' + a + '.xml', skip=r'decal|feather'); m, leaf = material(q[0]['tex']); P.mats[m]['doubleSided'] = True; lo = min(x['p'][:, 1].min() for x in q); put(n, q, 1.0, sink=float(lo))
P.save('jungle_hats'); print(len(JUNGLE.nodes), 'models', len(JUNGLE.images), 'pictures', len(JUNGLE.blob) // 1024, 'kB')
np.savez(os.path.join(os.environ.get('TMPDIR', '/tmp'), 'jungle_soup.npz'), **{k: v for k, v in SOUP.items() if v is not None})
