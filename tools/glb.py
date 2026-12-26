"""Small helpers to read plain glTF binaries and to write packs (one glTF, many named meshes, shared materials and pictures)."""
import io, json, os, re, struct
import numpy as np
from PIL import Image
CT = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
WIDTH = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}


class Glb:
    def __init__(self, path):
        b = open(path, 'rb').read(); self.dir = os.path.dirname(path)
        if b[:4] == b'glTF':
            n = struct.unpack('<I', b[12:16])[0]; self.g = json.loads(b[20:20 + n]); self.bin = [b[28 + n:]]
        else: self.g = json.loads(b); self.bin = [open(os.path.join(self.dir, x['uri']), 'rb').read() for x in self.g['buffers']]
        self.N = self.g['nodes']; self.W = {}
        for r in self.g['scenes'][self.g.get('scene', 0)]['nodes']: self.walk(r, np.eye(4))

    def walk(self, i, P):
        self.W[i] = P @ local(self.N[i])
        for c in self.N[i].get('children', []): self.walk(c, self.W[i])

    def read(self, i):
        a = self.g['accessors'][i]; v = self.g['bufferViews'][a['bufferView']]; t = np.dtype(CT[a['componentType']]); w = WIDTH[a['type']]
        off = v.get('byteOffset', 0) + a.get('byteOffset', 0); st = v.get('byteStride', 0) or t.itemsize * w; raw = np.frombuffer(self.bin[v['buffer']], np.uint8, st * (a['count'] - 1) + t.itemsize * w, off)
        out = raw.view(t).reshape(a['count'], w) if st == t.itemsize * w else np.lib.stride_tricks.as_strided(raw, (a['count'], t.itemsize * w), (st, 1)).copy().view(t).reshape(a['count'], w)
        return out.astype(np.float32) / np.iinfo(t).max if a.get('normalized') else out

    def picture(self, tex):
        t = self.g['textures'][tex]; s = t.get('source', t.get('extensions', {}).get('EXT_texture_webp', {}).get('source')); im = self.g['images'][s]
        if 'uri' in im: return Image.open(os.path.join(self.dir, im['uri'])), im.get('name') or im['uri']
        v = self.g['bufferViews'][im['bufferView']]; o = v.get('byteOffset', 0); return Image.open(io.BytesIO(self.bin[v['buffer']][o:o + v['byteLength']])), im.get('name', f'image{s}')

    def bake(self, mesh, M=np.eye(4)):
        """{material: (positions, normals, uvs, indices)} of a mesh, moved by M"""
        out = {}; R = M[:3, :3]; flip = np.linalg.det(R) < 0; NR = np.linalg.inv(R).T
        for p in self.g['meshes'][mesh]['primitives']:
            a = p['attributes']; pos = self.read(a['POSITION']).astype(float) @ R.T + M[:3, 3]; nor = self.read(a['NORMAL']).astype(float) @ NR.T; nor /= np.maximum(np.linalg.norm(nor, axis=1, keepdims=True), 1e-9)
            uv = self.read(a['TEXCOORD_0']).astype(float) if 'TEXCOORD_0' in a else np.zeros((len(pos), 2)); idx = self.read(p['indices']).reshape(-1).astype(np.int64) if 'indices' in p else np.arange(len(pos))
            if flip: idx = idx.reshape(-1, 3)[:, ::-1].reshape(-1)
            m = p.get('material', -1)
            if m in out: q = out[m]; out[m] = (np.r_[q[0], pos], np.r_[q[1], nor], np.r_[q[2], uv], np.r_[q[3], idx + len(q[0])])
            else: out[m] = (pos, nor, uv, idx)
        return out


def local(n):
    if 'matrix' in n: return np.array(n['matrix'], float).reshape(4, 4).T
    return trs(n.get('translation', [0, 0, 0]), n.get('rotation', [0, 0, 0, 1]), n.get('scale', [1, 1, 1]))


def trs(t, q, s):
    x, y, z, w = q; m = np.eye(4)
    m[:3, :3] = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]) * np.array(s); m[:3, 3] = t; return m


def snap(a, bits): return np.round(np.asarray(a, np.float64) * 2 ** bits) / 2 ** bits      # tidy numbers: half a millimetre is plenty, and zips to a third


class Pack:
    def __init__(self, folder, copyright): self.dir = folder; os.makedirs(os.path.join(folder, 'textures'), exist_ok=True); self.blob = bytearray(); self.views, self.accs, self.meshes, self.nodes, self.mats, self.images, self.by = [], [], [], [], [], [], {}; self.c = copyright; self.info = {}

    def view(self, a, target=None):
        while len(self.blob) % 4: self.blob.append(0)
        v = {'buffer': 0, 'byteOffset': len(self.blob), 'byteLength': a.nbytes}
        if target: v['target'] = target
        self.views.append(v); self.blob.extend(a.tobytes()); return len(self.views) - 1

    def acc(self, a, kind, target=None, comp=5126, box=False):
        e = {'bufferView': self.view(a, target), 'componentType': comp, 'count': len(a), 'type': kind}
        if box: e['min'], e['max'] = np.atleast_1d(a.min(0)).tolist(), np.atleast_1d(a.max(0)).tolist()
        self.accs.append(e); return len(self.accs) - 1

    def image(self, name, im, quality=88, size=None):
        fn = re.sub(r'[^a-z0-9_]+', '_', name.lower()).strip('_'); alpha = im.mode in ('RGBA', 'LA') and im.getchannel('A').getextrema()[0] < 250; fn += '.png' if alpha else '.jpg'
        if fn not in self.images:
            if size and max(im.size) > size: im = im.resize((im.width * size // max(im.size), im.height * size // max(im.size)), Image.LANCZOS)
            if alpha: (im.quantize(256, method=2) if getattr(self, 'thrifty', False) else im).save(os.path.join(self.dir, 'textures', fn))        # thrifty: 256 colours, a third of the size
            else: im.convert('RGB').save(os.path.join(self.dir, 'textures', fn), quality=quality, subsampling=0 if 'normal' in fn or '_nor' in fn else 2)
            self.images.append(fn)
        return {'index': self.images.index(fn)}

    def material(self, key, make):
        if key not in self.by: self.by[key] = len(self.mats); self.mats.append(make())
        return self.by[key]

    def mesh(self, name, parts, extras=None):
        """parts: list of (pos, nor, uv, idx, material index[, colour[, second uv]])"""
        prims, tris, allp = [], 0, []
        for q in parts:
            pos, nor, uv, idx, mat = q[:5]; I = idx.astype('<u4') if len(pos) > 65535 else idx.astype('<u2'); tris += len(I) // 3; allp.append(pos)
            pos, nor, uv = snap(pos, 12), snap(nor, 8), snap(uv, 13); at = {'POSITION': self.acc(pos.astype('<f4'), 'VEC3', 34962, box=True), 'NORMAL': self.acc(nor.astype('<f4'), 'VEC3', 34962), 'TEXCOORD_0': self.acc(uv.astype('<f4'), 'VEC2', 34962)}
            if len(q) > 5 and q[5] is not None: at['COLOR_0'] = self.acc(snap(q[5], 7).astype('<f4'), 'VEC4', 34962)
            if len(q) > 6 and q[6] is not None: at['TEXCOORD_1'] = self.acc(snap(q[6], 13).astype('<f4'), 'VEC2', 34962)
            prims.append({'attributes': at, 'indices': self.acc(I, 'SCALAR', 34963, 5125 if I.dtype == np.dtype('<u4') else 5123), 'material': mat})
        self.nodes.append({'name': name, 'mesh': len(self.meshes)}); self.meshes.append({'name': name, 'primitives': prims}); P = np.concatenate(allp); self.info[name] = {'size': np.round(P.max(0) - P.min(0), 2).tolist(), 'tris': tris}; return tris

    def save(self, name, extra=None):
        doc = {'asset': {'version': '2.0', 'generator': 'The Human Simulator asset tools', 'copyright': self.c}, 'scene': 0, 'scenes': [{'nodes': list(range(len(self.nodes)))}], 'nodes': self.nodes, 'meshes': self.meshes, 'materials': self.mats, 'accessors': self.accs, 'bufferViews': self.views, 'buffers': [{'uri': name + '.bin', 'byteLength': len(self.blob)}], 'samplers': [{'magFilter': 9729, 'minFilter': 9987, 'wrapS': 10497, 'wrapT': 10497}]}
        if self.images: doc['images'] = [{'uri': 'textures/' + i} for i in self.images]; doc['textures'] = [{'source': i, 'sampler': 0} for i in range(len(self.images))]
        open(os.path.join(self.dir, name + '.bin'), 'wb').write(self.blob); json.dump(doc, open(os.path.join(self.dir, name + '.gltf'), 'w')); json.dump({'assets': self.info, **(extra or {})}, open(os.path.join(self.dir, name + '.json'), 'w'), indent=0)
