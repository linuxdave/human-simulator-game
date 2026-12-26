"""A stand-in turtle for Lower Nibbling: upright, elderly, in no hurry. Smooth blobs melted together and tied to a small skeleton. Not final art.   python3 make_turtle.py <project folder>"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); exec(open(os.path.join(HERE, 'make_characters.py')).read().split("# ---- the Human's bones")[0].replace("'assets/characters'", "'assets/turtle'"))
BONES = [('body', -1, (0, .62, 0)), ('neck', 0, (0, 1.00, .07)), ('head', 1, (0, 1.17, .17)), ('lids', 2, (0, 1.305, .315)), ('jaw', 2, (0, 1.205, .26)), ('tail', 0, (0, .38, -.24))]
for s, x in (('L', 1), ('R', -1)): k = len(BONES); BONES += [('arm' + s, 0, (x * .285, .925, .07)), ('fore' + s, k, (x * .405, .735, .11)), ('hand' + s, k + 1, (x * .445, .545, .17)), ('leg' + s, 0, (x * .155, .40, .01)), ('foot' + s, k + 3, (x * .170, .10, .02))]
IDX = {b[0]: i for i, b in enumerate(BONES)}; J = np.array([b[2] for b in BONES], float); sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
EYE = (.083, 1.305, .335)
def parts(p):
    o = {'belly': (ball(p, A3(0, .71, .015), A3(.315, .420, .235)), None), 'neck': cone(p, A3(0, .95, .05), A3(0, 1.20, .185), .118, .092)}
    head = melt(ball(p, A3(0, 1.265, .235), A3(.160, .148, .172)), ball(p, A3(0, 1.205, .375), A3(.112, .080, .090)), .06); head = melt(head, ball(p, A3(0, 1.375, .235), A3(.105, .055, .110)), .05); o['head'] = (head, None); o['tail'] = cone(p, A3(0, .40, -.20), A3(0, .27, -.42), .070, .014)
    for s, x in (('L', 1), ('R', -1)):
        a, b, c = J[IDX['arm' + s]], J[IDX['fore' + s]], J[IDX['hand' + s]]; d1, t1 = cone(p, a, b, .080, .062); d2, t2 = cone(p, b, c, .062, .056); o['arm' + s] = (melt(d1, d2, .02), np.where(d1 < d2, t1 * .5, .5 + t2 * .5)); h = ball(p, c + A3(x * .005, -.035, .015), A3(.062, .078, .060))
        for k in (-1, 0, 1): h = melt(h, cone(p, c + A3(x * .004 + k * .026, -.075, .035), c + A3(x * .006 + k * .034, -.128, .052), .026, .020)[0], .015)
        o['hand' + s] = (melt(h, cone(p, c + A3(-x * .035, -.02, .045), c + A3(-x * .066, -.055, .080), .025, .020)[0], .02), None)
        a, b = J[IDX['leg' + s]], J[IDX['foot' + s]]; d1, t1 = cone(p, a, b, .125, .098); f = ball(p, A3(x * .175, .060, .065), A3(.112, .068, .150))
        for k in (-1, 0, 1): f = melt(f, ball(p, A3(x * .175 + k * .062, .040, .185 - abs(k) * .014), A3(.036, .034, .040)), .02)
        o['leg' + s] = (d1, t1); o['foot' + s] = (np.maximum(f, .004 - p[:, 1]), None)
    return o
def skin(p):
    q = parts(p); d = melt(q['belly'][0], q['neck'][0], .07); d = melt(d, q['head'][0], .035); d = melt(d, q['tail'][0], .04)
    for s in 'LR': d = melt(d, melt(q['arm' + s][0], q['hand' + s][0], .03), .05); d = melt(d, melt(q['leg' + s][0], q['foot' + s][0], .05), .055)
    # a wide old smile, two nostrils, and room for the eyes
    x, y, z = p.T; curve = 1.182 + 1.45 * x * x - .30 * np.clip(np.abs(x) - .10, 0, 1); groove = np.maximum(np.hypot(y - curve, 0 * y) - .0065, np.maximum(np.abs(x) - .150, .245 - z)); d = np.where(z > .2, carve(d, groove, .010), d)
    nos = np.minimum(ball(p, A3(.026, 1.248, .452), .0095), ball(p, A3(-.026, 1.248, .452), .0095)); d = carve(d, nos, .006); return carve(d, np.minimum(ball(p, A3(*EYE), .056), ball(p, A3(-EYE[0], *EYE[1:]), .056)), .010)
def shell(p):      # a dome on the back with a thick lip all round
    q = p - A3(0, .70, -.055); dome = ball(q, A3(0, 0, 0), A3(.405, .500, .345)); back = np.maximum(dome, q[:, 2] - .075); a = np.arctan2(q[:, 1] / .50, q[:, 0] / .405); rim = np.hypot(np.hypot(q[:, 0] - .405 * np.cos(a), q[:, 1] - .500 * np.sin(a)), q[:, 2] - .055 - .02 * np.cos(2 * a)) - .046
    return melt(back, rim, .035)
def plate(p):      # the pale front
    q = p - A3(0, .70, .03); d = np.maximum(ball(q, A3(0, 0, 0), A3(.295, .400, .252)), .10 - q[:, 2]); x, y = q[:, 0], q[:, 1]
    for g in (np.abs(x) - .004, *[np.abs(y - c - .25 * np.abs(x)) - .004 for c in (-.24, -.09, .06, .20)]): d = carve(d, np.maximum(g, .16 - q[:, 2]), .008)
    return d
eyes = lambda p: np.minimum(ball(p, A3(*EYE), .0535), ball(p, A3(-EYE[0], *EYE[1:]), .0535))
def lids(p):      # two half cups over the eyes; they turn to close
    d = np.full(len(p), 9.)
    for s in (1, -1): q = p - A3(s * EYE[0], *EYE[1:]); r = np.linalg.norm(q, axis=1); d = np.minimum(d, np.maximum(np.abs(r - .0590) - .0042, -.012 - q[:, 1] - .25 * q[:, 2]))
    return d
def weights(p, sharp=.020):
    q = parts(p); W = np.zeros((len(p), len(BONES))); tot = np.zeros(len(p))
    def add(d, rows): w = np.exp(-np.maximum(d, -.03) / sharp); tot[:] += w; [W.__setitem__((slice(None), IDX[b]), W[:, IDX[b]] + w * v) for b, v in rows]
    one = np.ones(len(p)); add(q['belly'][0], [('body', one)]); t = q['neck'][1]; a, b = sm(-.02, .5, t), sm(.55, 1.0, t); add(q['neck'][0], [('body', 1 - a), ('neck', a * (1 - b)), ('head', a * b)]); j = sm(.012, -.012, p[:, 1] - (1.182 + 1.45 * p[:, 0] ** 2)) * sm(.24, .30, p[:, 2]); add(q['head'][0], [('head', 1 - j), ('jaw', j)]); add(q['tail'][0], [('body', 1 - sm(0, .4, q['tail'][1])), ('tail', sm(0, .4, q['tail'][1]))])
    for s in 'LR':
        d, t = q['arm' + s]; r, e, g = sm(-.05, .20, t), sm(.36, .64, t), sm(.90, 1.0, t); add(d, [('body', (1 - r) * .5), ('arm' + s, (1 - e) * (1 - (1 - r) * .5)), ('fore' + s, e * (1 - g)), ('hand' + s, e * g)]); add(q['hand' + s][0], [('hand' + s, one)])
        d, t = q['leg' + s]; r, e = sm(-.05, .25, t), sm(.55, .95, t); add(d, [('body', (1 - r) * .5), ('leg' + s, (1 - e) * (1 - (1 - r) * .5)), ('foot' + s, e)]); add(q['foot' + s][0], [('foot' + s, one)])
    return W / tot[:, None]
def noise(p, f, seed):
    r = np.random.default_rng(seed); s = np.zeros(len(p))
    for k in range(6): d = r.normal(size=3); d /= np.linalg.norm(d); s += np.sin(p @ d * f * (1 + .35 * k) + r.uniform(0, 6.28))
    return s / 6
def paint(p, n):      # red: pale underneath; green: spots; blue: how wrinkled
    q = parts(p); under = np.clip(sm(.2, -.7, n[:, 1]) * .7 + sm(.03, .0, np.abs(q['neck'][0])) * sm(.0, .6, n[:, 2]) * .5, 0, 1); cheek = sm(.09, .03, np.linalg.norm((p - A3(0, 1.19, .40)) * A3(.8, 1.3, 1), axis=1)); wr = np.clip(.35 + .9 * (np.abs(q['neck'][0]) < .02) + .5 * np.maximum(np.abs(q['armL'][0]) < .02, np.abs(q['armR'][0]) < .02), 0, 1)
    return np.stack([np.maximum(under, cheek * .6), sm(.15, .45, noise(p, 34, 3)), wr, np.ones(len(p))], 1)
P = Pack(OUT, 'Functional stand-in made for The Human Simulator; not final art'); inv = np.tile(np.eye(4), (len(BONES), 1, 1)); inv[:, :3, 3] = -J; m = lambda n, c, r=.6: P.material(n, lambda: {'name': n, 'pbrMetallicRoughness': {'baseColorFactor': [*c, 1], 'metallicFactor': 0, 'roughnessFactor': r}})
for name, f, lo, hi, step, tris, rigid in (('skin', skin, (-.60, -.01, -.48), (.60, 1.46, .52), .0115, 9000, None), ('shell', shell, (-.50, .12, -.45), (.50, 1.26, .12), .0115, 4200, 'body'), ('plate', plate, (-.34, .26, .08), (.34, 1.14, .32), .0085, 2600, 'body'), ('eyes', eyes, (-.15, 1.24, .27), (.15, 1.37, .40), .0055, 1600, 'head'), ('lids', lids, (-.155, 1.23, .26), (.155, 1.38, .41), .0032, 2400, 'lids')):
    v, n, t = surface(f, np.array(lo), np.array(hi), step, tris); w = weights(v) if rigid is None else np.eye(len(BONES))[[IDX[rigid]] * len(v)]; j = np.argsort(-w, 1)[:, :4]; ww = np.take_along_axis(w, j, 1); ww /= ww.sum(1, keepdims=True); c = paint(v, n) if name in ('skin', 'lids') else np.ones((len(v), 4)); uv = v[:, :2]; uv2 = np.c_[v[:, 2], np.zeros(len(v))]
    if name == 'eyes': x = np.sign(v[:, 0]); uv = np.c_[(v[:, 0] - x * EYE[0]) / .0535, (v[:, 1] - EYE[1]) / .0535]; uv2 = np.c_[(v[:, 2] - EYE[2]) / .0535, x]
    t = np.asarray(t).reshape(-1); prim = {'attributes': {'POSITION': P.acc(v.astype('<f4'), 'VEC3', 34962, box=True), 'NORMAL': P.acc(n.astype('<f4'), 'VEC3', 34962), 'TEXCOORD_0': P.acc(uv.astype('<f4'), 'VEC2', 34962), 'TEXCOORD_1': P.acc(uv2.astype('<f4'), 'VEC2', 34962), 'COLOR_0': P.acc(c.astype('<f4'), 'VEC4', 34962), 'JOINTS_0': P.acc(j.astype('<u1'), 'VEC4', 34962, 5121), 'WEIGHTS_0': P.acc(ww.astype('<f4'), 'VEC4', 34962)}, 'indices': P.acc(t.astype('<u2'), 'SCALAR', 34963, 5123), 'material': m(name, (.4, .5, .25))}
    P.nodes.append({'name': 'm_' + name, 'mesh': len(P.meshes), 'skin': 0}); P.meshes.append({'name': 'm_' + name, 'primitives': [prim]}); P.info[name] = {'tris': len(t) // 3}; print(name, len(v), 'points', len(t) // 3, 'tris')
base = len(P.nodes); first = list(range(base))
for i, (n, par, pos) in enumerate(BONES): kids = [base + k for k, b in enumerate(BONES) if b[1] == i]; P.nodes.append({'name': n, 'translation': (J[i] - (J[par] if par >= 0 else 0)).tolist(), **({'children': kids} if kids else {})})
P.accs.append({'bufferView': P.view(inv.transpose(0, 2, 1).astype('<f4').reshape(-1, 16)), 'componentType': 5126, 'count': len(BONES), 'type': 'MAT4'}); ibm = len(P.accs) - 1; P.nodes.append({'name': 'turtle', 'children': first + [base]})
P.save('turtle'); f = os.path.join(OUT, 'turtle.gltf'); d = json.load(open(f)); d['skins'] = [{'inverseBindMatrices': ibm, 'skeleton': base, 'joints': [base + i for i in range(len(BONES))]}]; d['scenes'] = [{'nodes': [len(P.nodes) - 1]}]; json.dump(d, open(f, 'w')); print('turtle.bin', os.path.getsize(os.path.join(OUT, 'turtle.bin')) // 1024, 'kB')
# spectacles, and a bow tie, in the turtle's own space
OUT = OUT.replace('assets/turtle', 'assets/turtle_things'); P = Pack(OUT, 'Functional stand-in made for The Human Simulator; not final art'); g = P.material('gold', lambda: {'name': 'gold', 'pbrMetallicRoughness': {'baseColorFactor': [.85, .62, .25, 1], 'metallicFactor': 1, 'roughnessFactor': .25}})
def wire(p):
    d = np.full(len(p), 9.)
    for s in (1, -1): q = p - A3(s * .087, 1.278, .420); d = np.minimum(d, np.hypot(np.hypot(q[:, 0], q[:, 1]) - .064, q[:, 2] - .10 * q[:, 0] ** 2) - .0058); d = np.minimum(d, cone(p, A3(s * .151, 1.290, .418), A3(s * .172, 1.330, .215), .0052, .0045)[0])
    return np.minimum(d, cone(p, A3(.025, 1.293, .424), A3(-.025, 1.293, .424), .0056, .0056)[0])
v, n, t = surface(wire, np.array((-.20, 1.19, .19)), np.array((.20, 1.36, .45)), .0036, 5200); P.mesh('glasses', [(v, n, v[:, :2], np.asarray(t).reshape(-1), g)])
bow = lambda p: melt(np.minimum(ball(p, A3(.062, .985, .285), A3(.058, .042, .024)), ball(p, A3(-.062, .985, .285), A3(.058, .042, .024))), ball(p, A3(0, .985, .292), .024), .014)
v, n, t = surface(bow, np.array((-.15, .92, .24)), np.array((.15, 1.05, .34)), .005, 1800); P.mesh('bow', [(v, n, v[:, :2], np.asarray(t).reshape(-1), P.material('bow_red', lambda: {'name': 'bow_red', 'pbrMetallicRoughness': {'baseColorFactor': [.55, .05, .07, 1], 'metallicFactor': 0, 'roughnessFactor': .7}}))])
v, n, t = surface(shell, np.array((-.50, .12, -.45)), np.array((.50, 1.26, .12)), .013, 3000); m_ = P.material('shell', lambda: {'name': 'shell', 'pbrMetallicRoughness': {'baseColorFactor': [.4, .25, .1, 1], 'metallicFactor': 0, 'roughnessFactor': .4}}); P.mesh('shell', [(v, n, v[:, :2], np.asarray(t).reshape(-1), m_, None, np.c_[v[:, 2], np.zeros(len(v))])]); P.save('turtle_things')
