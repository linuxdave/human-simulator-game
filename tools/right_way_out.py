"""Some posts, rails, pipes and vaults came turned inside out: one looked through their near side at the inside of their far side.
This finds every closed piece of a pack's models whose surface faces inwards and turns it round: the order of its corners, and its normals. Nothing else in the .bin changes, not even its length.
The .gltf gets the new check sum of its .bin written into it: Godot only looks at the .gltf to see whether a model has to be imported again.
   python3 tools/right_way_out.py [--look] level drains farm        works on assets/<pack>/<pack>.gltf and its .bin, in place; a second run finds nothing more to do. --look only counts"""
import array, hashlib, json, os, re, sys
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ARCHES = {'drains/rib', 'drains/wall_tunnel'}      # stone arches that lean on a wall or a vault and have no back, so that their volume says nothing. They stand across z, and their flat sides tell which way round they are
KIND = {5121: 'B', 5123: 'H', 5125: 'I', 5126: 'f'}; WIDE = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}


def pieces(pos, idx):
    """The connected pieces of a surface: [signed volume, area, number of open edges, its triangles, its corners, its box]"""
    weld = {}; same = [0] * (len(pos) // 3)
    for i in range(len(same)): same[i] = weld.setdefault((round(pos[i * 3] * 2000), round(pos[i * 3 + 1] * 2000), round(pos[i * 3 + 2] * 2000)), i)
    up = list(range(len(same)))
    def root(i):
        while up[i] != i: up[i] = up[up[i]]; i = up[i]
        return i
    edges = {}
    for t in range(0, len(idx), 3):
        a, b, c = same[idx[t]], same[idx[t + 1]], same[idx[t + 2]]
        if a == b or b == c or a == c: continue
        for p, q in ((a, b), (b, c), (c, a)):
            edges[(p, q)] = edges.get((p, q), 0) + 1; p, q = root(p), root(q)
            if p != q: up[p] = q
    out = {}
    for t in range(0, len(idx), 3):
        i, j, k = idx[t], idx[t + 1], idx[t + 2]; e = out.setdefault(root(same[i]), [0.0, 0.0, 0, [], set(), None]); p, q, r = pos[i * 3:i * 3 + 3], pos[j * 3:j * 3 + 3], pos[k * 3:k * 3 + 3]
        e[0] += (p[0] * (q[1] * r[2] - q[2] * r[1]) + p[1] * (q[2] * r[0] - q[0] * r[2]) + p[2] * (q[0] * r[1] - q[1] * r[0])) / 6.0
        u = [q[n] - p[n] for n in range(3)]; v = [r[n] - p[n] for n in range(3)]; e[1] += ((u[1] * v[2] - u[2] * v[1]) ** 2 + (u[2] * v[0] - u[0] * v[2]) ** 2 + (u[0] * v[1] - u[1] * v[0]) ** 2) ** 0.5 / 2
        e[3].append(t); e[4].update((i, j, k))
    for (p, q), n in edges.items():
        if edges.get((q, p), 0) != n: out[root(p)][2] += 1
    return out.values()


def inward(pos, idx, tris):
    """Whether the flat sides of an arch look at each other"""
    z = [pos[i * 3 + 2] for t in tris for i in idx[t:t + 3]]; mid = (min(z) + max(z)) / 2; much = 0.0
    for t in tris:
        p, q, r = (pos[i * 3:i * 3 + 3] for i in idx[t:t + 3]); much += ((q[0] - p[0]) * (r[1] - p[1]) - (q[1] - p[1]) * (r[0] - p[0])) / 2 * ((p[2] + q[2] + r[2]) / 3 - mid)
    return much < -1e-3


def main(packs, look):
    for pack in packs:
        path = os.path.join(HERE, 'assets', pack, pack); g = json.load(open(path + '.gltf')); blob = bytearray(open(path + '.bin', 'rb').read()); turned = 0
        def where(i):
            a = g['accessors'][i]; v = g['bufferViews'][a['bufferView']]; assert 'byteStride' not in v or v['byteStride'] == WIDE[a['type']] * array.array(KIND[a['componentType']]).itemsize, 'mixed buffers'
            o = v.get('byteOffset', 0) + a.get('byteOffset', 0); k = KIND[a['componentType']]; x = array.array(k); n = a['count'] * WIDE[a['type']] * x.itemsize; x.frombytes(bytes(blob[o:o + n])); return x, o, n
        for m in g['meshes']:
            done = []
            for p in m['primitives']:
                mat = g['materials'][p['material']] if 'material' in p else {}
                if mat.get('doubleSided') or p.get('mode', 4) != 4 or 'targets' in p or 'indices' not in p: continue
                pos, _, _ = where(p['attributes']['POSITION']); idx, io, il = where(p['indices']); nor, no, nl = where(p['attributes']['NORMAL']); tan = where(p['attributes']['TANGENT']) if 'TANGENT' in p['attributes'] else None; hit = False
                for volume, area, open_, tris, corners, _ in pieces(pos, idx):
                    if not (inward(pos, idx, tris) if open_ and '%s/%s' % (pack, m.get('name')) in ARCHES else not open_ and volume <= -1e-5): continue
                    hit = True; done.append((area, mat.get('name', '?')))
                    for t in tris: idx[t + 1], idx[t + 2] = idx[t + 2], idx[t + 1]
                    for i in corners:
                        for n in range(3): nor[i * 3 + n] = -nor[i * 3 + n]
                        if tan: tan[0][i * 4 + 3] = -tan[0][i * 4 + 3]
                if hit:
                    blob[io:io + il] = idx.tobytes(); blob[no:no + nl] = nor.tobytes()
                    if tan: blob[tan[1]:tan[1] + tan[2]] = tan[0].tobytes()
            if done: turned += len(done); print('%s/%s: %d pieces turned round, %.1f m2 (%s)' % (pack, m.get('name', '?'), len(done), sum(a for a, _ in done), ', '.join(sorted({n for _, n in done}))))
        print('%s: %d pieces' % (pack, turned))
        if turned and not look:
            open(path + '.bin', 'wb').write(blob); text = open(path + '.gltf').read(); note = '"extras":{"bin_md5":"%s"}' % hashlib.md5(blob).hexdigest()
            text, n = re.subn(r'"extras": ?\{"bin_md5": ?"[0-9a-f]+"\}', note, text, count=1)
            if not n: text, n = re.subn(r'"asset": ?\{', lambda m: m.group(0) + note + ',', text, count=1)
            assert n == 1 and json.loads(text)['meshes'] == g['meshes']; open(path + '.gltf', 'w').write(text)


if __name__ == '__main__': main([a for a in sys.argv[1:] if a != '--look'], '--look' in sys.argv)
