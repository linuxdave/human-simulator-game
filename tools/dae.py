"""Reads the plain COLLADA files of 0 A.D.: shapes, skins, skeletons and movements."""
import re, sys
import numpy as np
import xml.etree.ElementTree as ET


def load(path):
    t = open(path, 'rb').read().decode('utf-8', 'replace'); t = re.sub(r'\sxmlns(:\w+)?="[^"]*"', '', t, count=5); return Dae(ET.fromstring(t))


floats = lambda e: np.array((e.text or '').split(), float)
ints = lambda e: np.array((e.text or '').split(), np.int64)


class Dae:
    def __init__(self, root):
        self.r = root; self.ids = {e.get('id'): e for e in root.iter() if e.get('id')}; a = root.find('.//asset/up_axis'); self.up = a.text.strip() if a is not None else 'Y_UP'; u = root.find('.//asset/unit'); self.unit = float(u.get('meter', 1)) if u is not None else 1.0

    def src(self, ref):
        e = self.ids[ref.lstrip('#')]
        if e.tag == 'vertices': e = self.ids[e.find("input[@semantic='POSITION']").get('source').lstrip('#')]
        acc = e.find('.//accessor'); st = int(acc.get('stride', 1)); arr = e.find('float_array')
        if arr is not None: v = floats(arr); return v.reshape(-1, st) if st > 1 else v
        arr = e.find('Name_array') if e.find('Name_array') is not None else e.find('IDREF_array'); return (arr.text or '').split()

    def shape(self, geom):
        """[(material, positions, normals, uvs, uv2s, triangles, which point each corner came from)]"""
        out = []; m = geom.find('mesh')
        for p in [e for e in m if e.tag in ('triangles', 'polylist', 'polygons')]:
            inp = {}; w = 0
            for i in p.findall('input'): inp.setdefault(i.get('semantic'), []).append((int(i.get('offset')), i.get('source'))); w = max(w, int(i.get('offset')) + 1)
            if int(p.get('count', 0)) == 0: continue
            if p.tag == 'polygons': rows = [ints(q).reshape(-1, w) for q in p.findall('p')]; cnt = np.array([len(q) for q in rows]); idx = np.concatenate(rows)
            else: idx = ints(p.find('p')).reshape(-1, w); cnt = ints(p.find('vcount')) if p.tag == 'polylist' else np.full(len(idx) // 3, 3)
            at = np.r_[0, np.cumsum(cnt)[:-1]]; tri = []
            for a, n in zip(at, cnt): tri += [(a, a + k, a + k + 1) for k in range(1, n - 1)]
            tri = np.array(tri); vtx = inp['VERTEX'][0]; vs = self.ids[vtx[1].lstrip('#')]; pos = self.src(vtx[1]); nrm = None
            if 'NORMAL' in inp: nrm = self.src(inp['NORMAL'][0][1])[idx[:, inp['NORMAL'][0][0]]]
            elif vs.find("input[@semantic='NORMAL']") is not None: nrm = self.src(vs.find("input[@semantic='NORMAL']").get('source'))[idx[:, vtx[0]]]
            uvs = [self.src(s)[idx[:, o]][:, :2] for o, s in inp.get('TEXCOORD', [])]
            if not uvs and vs.find("input[@semantic='TEXCOORD']") is not None: uvs = [self.src(vs.find("input[@semantic='TEXCOORD']").get('source'))[idx[:, vtx[0]]][:, :2]]
            c = idx[:, vtx[0]]; P = pos[c]
            if nrm is None: f = np.cross(P[tri[:, 1]] - P[tri[:, 0]], P[tri[:, 2]] - P[tri[:, 0]]); q = np.zeros_like(pos); [np.add.at(q, c[tri[:, k]], f) for k in range(3)]; nrm = q[c]
            nrm = nrm / np.maximum(np.linalg.norm(nrm, axis=1, keepdims=True), 1e-9); u0 = uvs[0] if uvs else np.zeros((len(P), 2)); u1 = uvs[1] if len(uvs) > 1 else u0
            key = np.round(np.c_[c, nrm * 500, u0 * 8192, u1 * 8192]).astype(np.int64); _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); out.append((p.get('material'), P[first], nrm[first], u0[first], u1[first], inv.reshape(-1)[tri], c[first]))
        return out

    def local(self, n):
        M = np.eye(4)
        for e in n:
            if e.tag == 'matrix': M = M @ floats(e).reshape(4, 4)
            elif e.tag == 'translate': T = np.eye(4); T[:3, 3] = floats(e); M = M @ T
            elif e.tag == 'scale': M = M @ np.diag(np.r_[floats(e), 1])
            elif e.tag == 'rotate': M = M @ turn(*floats(e))
        return M

    def walk(self):
        """every node with its world matrix"""
        out = []
        def go(n, W): W = W @ self.local(n); out.append((n, W)); [go(c, W) for c in n.findall('node')]
        for n in self.r.findall('.//visual_scene/node'): go(n, np.eye(4))
        return out

    def level(self):  # to y up
        return np.array([[1, 0, 0, 0], [0, 0, 1, 0], [0, -1, 0, 0], [0, 0, 0, 1]], float) if self.up.startswith('Z') else np.eye(4)

    def still(self):
        """all shapes in the scene, moved into place, y up: [(node name, material, P, N, UV, UV2, T)]"""
        out = []; A = self.level()
        for n, W in self.walk():
            for g in n.findall('instance_geometry') + n.findall('instance_controller'):
                e = self.ids[g.get('url').lstrip('#')]
                if e.tag == 'controller': e = self.ids[e.find('skin').get('source').lstrip('#')]
                M = A @ W; R = M[:3, :3]; NR = np.linalg.inv(R).T; flip = np.linalg.det(R) < 0
                for mat, P, N, U, U2, T, _ in self.shape(e): q = N @ NR.T; out.append((n.get('name') or n.get('id'), mat, P @ R.T + M[:3, 3], q / np.maximum(np.linalg.norm(q, axis=1, keepdims=True), 1e-9), U, U2, T[:, ::-1] if flip else T))
        return out


def turn(x, y, z, deg):
    a = np.radians(deg); n = np.array([x, y, z], float); n /= max(np.linalg.norm(n), 1e-9); K = np.array([[0, -n[2], n[1]], [n[2], 0, -n[0]], [-n[1], n[0], 0]]); M = np.eye(4); M[:3, :3] = np.eye(3) + np.sin(a) * K + (1 - np.cos(a)) * K @ K; return M
