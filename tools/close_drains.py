"""Three open ends in the drains. Where a tunnel begins, its two walks lie a hand's breadth higher than the landing in the hall, and nothing closed the step: one looked under the stones into nothing.
And where the last tunnel meets the pump room, the end of the gutter was missing, so that whoever waded along it saw the round room from below. This puts the missing stones there.
They become part of the tunnels' own blocks, and a tunnel is as solid as it is drawn, so they stop a foot as well.
   python3 tools/close_drains.py        works on assets/drains/drains.gltf and its .bin, in place; a second run finds nothing more to do"""
import array, hashlib, json, os
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); PATH = os.path.join(HERE, 'assets', 'drains', 'drains')
WALK, KERB, FLOOR, UV = .85, .70, -.15, 1 / 2.6      # how high a walk is, where the step begins (just inside the landing), the floor of a gutter, and how large the stones are painted
# four corners each, the way round that makes them look at whoever comes: across, up
step = lambda x0, x1, z, way: [(x0, KERB, z), (x1, KERB, z), (x1, WALK, z), (x0, WALK, z)] if way > 0 else [(x1, KERB, z), (x0, KERB, z), (x0, WALK, z), (x1, WALK, z)]
STONES = {
    'tunnel_a': [step(13.8, 14.95, -16.0, 1), step(17.05, 18.2, -16.0, 1)],
    'tunnel_s': [step(20.2, 21.35, 16.0, -1), step(23.45, 24.6, 16.0, -1)],
    'tunnel_c': [[(45.07, FLOOR, -49.05), (45.07, FLOOR, -46.95), (45.07, WALK, -46.95), (45.07, WALK, -49.05)]],
}


def main():
    g = json.load(open(PATH + '.gltf')); blob = open(PATH + '.bin', 'rb').read(); parts = [bytearray(blob[v.get('byteOffset', 0):v.get('byteOffset', 0) + v['byteLength']]) for v in g['bufferViews']]; done = 0
    def add(accessor, kind, values, n):
        a = g['accessors'][accessor]; assert a.get('byteOffset', 0) == 0 and sum(1 for b in g['accessors'] if b['bufferView'] == a['bufferView']) == 1, 'a view of its own'
        new = array.array(kind, values); parts[a['bufferView']] += new.tobytes(); a['count'] += n; g['bufferViews'][a['bufferView']]['byteLength'] = len(parts[a['bufferView']])
        return a
    for m in g['meshes']:
        if m['name'] not in STONES or m.get('extras', {}).get('closed'): continue
        p = next(q for q in m['primitives'] if g['materials'][q['material']]['name'] == 'drain_block'); at = p['attributes']; assert g['accessors'][p['indices']]['componentType'] == 5123 and set(at) == {'POSITION', 'NORMAL', 'TEXCOORD_0', 'COLOR_0'}
        for q in STONES[m['name']]:
            n0 = g['accessors'][at['POSITION']]['count']; u = [q[1][i] - q[0][i] for i in range(3)]; v = [q[3][i] - q[0][i] for i in range(3)]; n = [u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]]; long = sum(c * c for c in n) ** .5; n = [c / long for c in n]
            a = add(at['POSITION'], 'f', [c for w in q for c in w], 4); a['min'] = [min(a['min'][i], *(w[i] for w in q)) for i in range(3)]; a['max'] = [max(a['max'][i], *(w[i] for w in q)) for i in range(3)]
            add(at['NORMAL'], 'f', n * 4, 4); wide = sum(c * c for c in u) ** .5; add(at['TEXCOORD_0'], 'f', [c for s, w in zip((0, wide, wide, 0), q) for c in (s * UV, -w[1] * UV)], 4)
            add(at['COLOR_0'], 'f', [c for w in q for c in ([.55 + .3 * (w[1] - FLOOR)] * 3 + [1.0])], 4); add(p['indices'], 'H', [n0, n0 + 1, n0 + 2, n0, n0 + 2, n0 + 3], 6); done += 1
        m.setdefault('extras', {})['closed'] = True
    print('%d stones put in' % done)
    if not done: return
    out = bytearray()
    for v, b in zip(g['bufferViews'], parts):
        while len(out) % 4: out.append(0)
        v['byteOffset'] = len(out); out += b
    while len(out) % 4: out.append(0)
    g['buffers'][0]['byteLength'] = len(out); g['asset'].setdefault('extras', {})['bin_md5'] = hashlib.md5(bytes(out)).hexdigest()
    open(PATH + '.bin', 'wb').write(bytes(out)); open(PATH + '.gltf', 'w').write(json.dumps(g, ensure_ascii=False))


main()
