#!/usr/bin/env python3
"""
Original procedural 3D GLB, PBR texture, and audio asset generator
for The Human Simulator v0.18.0 - Giants Expansion (res://expansions/giants/).

Generates 100% original, royalty-free, family-friendly assets with zero third-party
copyrighted content:
  - assets/models/pelagic_leviathan.glb   (~82m articulated colossal ocean creature)
  - assets/models/forest_guardian.glb     (~17.5m articulated night forest guardian)
  - assets/textures/*.png                 (1024x1024 PBR albedo/normal/roughness/emission + VFX)
  - assets/audio/*.wav                    (procedural ambient & encounter SFX)
"""

import json
import math
import os
import struct
import sys
import argparse
import wave
import numpy as np
from PIL import Image

BASE_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "project", "expansions", "giants", "assets"))
TEX_DIR = os.path.join(BASE_DIR, "textures")
MOD_DIR = os.path.join(BASE_DIR, "models")
AUD_DIR = os.path.join(BASE_DIR, "audio")


def ensure_dirs():
    for d in (TEX_DIR, MOD_DIR, AUD_DIR):
        os.makedirs(d, exist_ok=True)


# ---------------------------------------------------------------------------
# Procedural Noise & PBR Texture Synthesis
# ---------------------------------------------------------------------------

def tileable_value_noise(h, w, grid_y, grid_x, seed):
    rng = np.random.default_rng(seed)
    grid = rng.random((grid_y, grid_x), dtype=np.float32)
    y = np.linspace(0, grid_y, h, endpoint=False, dtype=np.float32)
    x = np.linspace(0, grid_x, w, endpoint=False, dtype=np.float32)
    yi = np.floor(y).astype(np.int32)
    xi = np.floor(x).astype(np.int32)
    yf = y - yi
    xf = x - xi
    # Smoothstep
    u = yf * yf * (3.0 - 2.0 * yf)
    v = xf * xf * (3.0 - 2.0 * xf)
    y0 = yi % grid_y
    y1 = (yi + 1) % grid_y
    x0 = xi % grid_x
    x1 = (xi + 1) % grid_x
    c00 = grid[np.ix_(y0, x0)]
    c10 = grid[np.ix_(y1, x0)]
    c01 = grid[np.ix_(y0, x1)]
    c11 = grid[np.ix_(y1, x1)]
    u2 = u[:, None]
    v2 = v[None, :]
    return (c00 * (1 - u2) + c10 * u2) * (1 - v2) + (c01 * (1 - u2) + c11 * u2) * v2


def fbm(h, w, octaves, base_grid, seed):
    out = np.zeros((h, w), dtype=np.float32)
    amp = 0.5
    total_amp = 0.0
    for i in range(octaves):
        g = base_grid * (2 ** i)
        out += amp * tileable_value_noise(h, w, g, g, seed + i * 31)
        total_amp += amp
        amp *= 0.5
    return out / total_amp


def height_to_normal(height, strength=3.0):
    dx = (np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)) * strength
    dy = (np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)) * strength
    dz = np.ones_like(height)
    length = np.sqrt(dx * dx + dy * dy + dz * dz) + 1e-6
    nx = (-dx / length) * 0.5 + 0.5
    ny = (-dy / length) * 0.5 + 0.5
    nz = (dz / length) * 0.5 + 0.5
    rgb = np.stack([nx, ny, nz], axis=-1)
    return (np.clip(rgb, 0.0, 1.0) * 255).astype(np.uint8)


def save_png(arr, path):
    Image.fromarray(arr).save(path, format="PNG", optimize=True)


def generate_textures():
    size = 1024
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32) / size

    # --- 1. Pelagic Leviathan PBR Maps ---
    base_n = fbm(size, size, 5, 8, 101)
    fine_n = fbm(size, size, 4, 32, 202)
    # add_loft maps U (xx) around circumference: xx in [0..0.5] is dorsal (sin(th)>=0), [0.5..1.0] is ventral belly!
    pleats = 0.5 + 0.5 * np.sin(xx * 2.0 * math.pi * 26.0 + base_n * 1.4)
    belly_mask = np.clip((np.sin(xx * 2.0 * math.pi) * -1.0 - 0.10) / 0.45, 0.0, 1.0)
    dorsal_mask = np.clip((np.sin(xx * 2.0 * math.pi) - 0.10) / 0.55, 0.0, 1.0)
    speckle = np.clip((fine_n - 0.66) * 4.5, 0.0, 1.0) * dorsal_mask

    # Deep abyssal teal-indigo dorsal -> pale oceanic silver-mist belly
    r = (0.07 + 0.06 * base_n) * (1 - belly_mask) + (0.48 + 0.10 * pleats) * belly_mask + 0.24 * speckle
    g = (0.15 + 0.09 * base_n) * (1 - belly_mask) + (0.58 + 0.10 * pleats) * belly_mask + 0.26 * speckle
    b = (0.24 + 0.12 * base_n) * (1 - belly_mask) + (0.64 + 0.08 * pleats) * belly_mask + 0.22 * speckle
    lev_albedo = (np.clip(np.stack([r, g, b], axis=-1), 0.0, 1.0) * 255).astype(np.uint8)
    save_png(lev_albedo, os.path.join(TEX_DIR, "leviathan_albedo.png"))

    lev_height = base_n * 0.45 + fine_n * 0.25 + pleats * 0.35 * belly_mask + speckle * 0.45
    save_png(height_to_normal(lev_height, strength=4.2), os.path.join(TEX_DIR, "leviathan_normal.png"))

    # Wet glossy ocean skin (low roughness 0.22..0.48, rougher on barnacles)
    lev_rough = np.clip(0.24 + 0.18 * (1.0 - base_n) + 0.42 * speckle, 0.12, 0.92)
    save_png((lev_rough * 255).astype(np.uint8), os.path.join(TEX_DIR, "leviathan_roughness.png"))

    # Bioluminescent constellation dots & flank wave ribbons
    flank_band = np.exp(-((np.sin(xx * 2.0 * math.pi) - 0.08) / 0.28) ** 2)
    dots = np.clip((tileable_value_noise(size, size, 48, 48, 303) - 0.78) * 6.5, 0.0, 1.0)
    wave_ribbon = np.exp(-((np.sin(xx * 2.0 * math.pi) - (0.06 + 0.08 * np.sin(yy * math.pi * 6.0))) / 0.06) ** 2) * np.clip(base_n * 1.3 - 0.25, 0.0, 1.0)
    em_mask = np.clip(dots * flank_band * 1.3 + wave_ribbon * 0.85, 0.0, 1.0)
    em_r = em_mask * 0.18
    em_g = em_mask * 0.88
    em_b = em_mask * 1.00
    lev_em = (np.clip(np.stack([em_r, em_g, em_b], axis=-1), 0.0, 1.0) * 255).astype(np.uint8)
    save_png(lev_em, os.path.join(TEX_DIR, "leviathan_emission.png"))

    # --- 2. Forest Guardian Bark & Moss PBR Maps ---
    # Rich, readable warm cedar/redwood bark with moss accents & golden fissures
    bark_warp = fbm(size, size, 4, 8, 404)
    bark_ridge = np.abs(np.sin((xx * 20.0 + bark_warp * 1.5) * math.pi)) ** 0.62
    bark_fine = fbm(size, size, 5, 16, 505)
    moss_noise = fbm(size, size, 4, 6, 606)
    moss_mask = np.clip((moss_noise - 0.58) * 4.0, 0.0, 1.0)

    # Higher-value warm cedar/amber bark so details read clearly under moonlight
    br = (0.30 + 0.22 * bark_ridge + 0.09 * bark_fine) * (1 - moss_mask) + (0.15 + 0.09 * bark_fine) * moss_mask
    bg = (0.21 + 0.16 * bark_ridge + 0.07 * bark_fine) * (1 - moss_mask) + (0.36 + 0.14 * bark_fine) * moss_mask
    bb = (0.14 + 0.10 * bark_ridge + 0.05 * bark_fine) * (1 - moss_mask) + (0.14 + 0.07 * bark_fine) * moss_mask
    guard_albedo = (np.clip(np.stack([br, bg, bb], axis=-1), 0.0, 1.0) * 255).astype(np.uint8)
    save_png(guard_albedo, os.path.join(TEX_DIR, "guardian_bark_albedo.png"))

    guard_height = bark_ridge * 0.65 + bark_fine * 0.35 + moss_mask * 0.16
    save_png(height_to_normal(guard_height, strength=5.0), os.path.join(TEX_DIR, "guardian_bark_normal.png"))

    guard_rough = np.clip(0.68 + 0.22 * bark_fine - 0.08 * moss_mask, 0.45, 0.95)
    save_png((guard_rough * 255).astype(np.uint8), os.path.join(TEX_DIR, "guardian_bark_roughness.png"))

    # Subtle glowing golden woodland runes nestled in deep bark fissures
    fissure_mask = np.clip((0.24 - bark_ridge) * 4.5, 0.0, 1.0)
    rune_pulse = np.clip((fbm(size, size, 3, 10, 707) - 0.56) * 5.0, 0.0, 1.0)
    gem = fissure_mask * rune_pulse
    g_em = (np.clip(np.stack([gem * 0.92, gem * 0.68, gem * 0.18], axis=-1), 0.0, 1.0) * 255).astype(np.uint8)
    save_png(g_em, os.path.join(TEX_DIR, "guardian_emission.png"))

    # --- 3. VFX Particle Textures (256x256 RGBA) ---
    vsz = 256
    vy, vx = np.mgrid[0:vsz, 0:vsz].astype(np.float32) / vsz * 2.0 - 1.0
    rad = np.sqrt(vx * vx + vy * vy)
    ang = np.arctan2(vy, vx)

    # Foam ring
    ring = np.exp(-((rad - 0.72) / 0.16) ** 2) * (0.75 + 0.25 * np.sin(ang * 12.0 + rad * 8.0))
    ring_a = np.clip(ring, 0.0, 1.0)
    foam = np.zeros((vsz, vsz, 4), dtype=np.uint8)
    foam[..., 0] = 225
    foam[..., 1] = 248
    foam[..., 2] = 255
    foam[..., 3] = (ring_a * 255).astype(np.uint8)
    save_png(foam, os.path.join(TEX_DIR, "foam_ring.png"))

    # Soft sea-spray mist puff (filled radial cloud with wispy organic breakup, NO hollow ring)
    spray_noise = fbm(vsz, vsz, octaves=3, base_grid=4, seed=707)
    soft_core = np.clip(1.0 - (rad / 0.88) ** 2, 0.0, 1.0) ** 1.65
    spray_a = np.clip(soft_core * (0.62 + 0.48 * spray_noise), 0.0, 1.0)
    spray = np.zeros((vsz, vsz, 4), dtype=np.uint8)
    spray[..., 0] = (np.clip(0.84 + 0.14 * soft_core, 0.0, 1.0) * 255).astype(np.uint8)
    spray[..., 1] = (np.clip(0.94 + 0.06 * soft_core, 0.0, 1.0) * 255).astype(np.uint8)
    spray[..., 2] = 255
    spray[..., 3] = (spray_a * 255).astype(np.uint8)
    save_png(spray, os.path.join(TEX_DIR, "spray_mist.png"))

    # Spore glow
    glow = np.clip(np.exp(-(rad / 0.42) ** 2), 0.0, 1.0)
    spore = np.zeros((vsz, vsz, 4), dtype=np.uint8)
    spore[..., 0] = 255
    spore[..., 1] = (np.clip(0.85 + 0.15 * glow, 0, 1) * 255).astype(np.uint8)
    spore[..., 2] = (np.clip(0.35 + 0.55 * glow, 0, 1) * 255).astype(np.uint8)
    spore[..., 3] = (glow * 255).astype(np.uint8)
    save_png(spore, os.path.join(TEX_DIR, "spore_glow.png"))

    # Autumn/woodland leaf
    ly = vy * 1.15
    lx = vx * 1.55
    leaf_w = np.clip(0.68 * np.sin(np.clip((ly + 0.85) / 1.7, 0.0, 1.0) * math.pi), 0.0, 1.0)
    serration = 0.06 * np.sin(ly * 18.0)
    in_leaf = (np.abs(lx) < (leaf_w + serration)) & (ly > -0.85) & (ly < 0.85)
    stem = (np.abs(lx) < 0.045) & (ly >= 0.78) & (ly < 0.96)
    mask = (in_leaf | stem).astype(np.float32)
    vein = np.exp(-((np.abs(lx) / 0.03) ** 2)) * 0.25
    leaf = np.zeros((vsz, vsz, 4), dtype=np.uint8)
    leaf[..., 0] = (np.clip(0.45 + 0.35 * (0.5 - ly * 0.4) + vein, 0, 1) * 255).astype(np.uint8)
    leaf[..., 1] = (np.clip(0.58 + 0.18 * (0.5 + ly * 0.3) + vein, 0, 1) * 255).astype(np.uint8)
    leaf[..., 2] = (np.clip(0.18 + vein * 0.5, 0, 1) * 255).astype(np.uint8)
    leaf[..., 3] = (mask * 255).astype(np.uint8)
    save_png(leaf, os.path.join(TEX_DIR, "leaf_particle.png"))


# ---------------------------------------------------------------------------
# Procedural 3D Mesh Builder & Minimal glTF 2.0 (GLB) Writer
# ---------------------------------------------------------------------------

class MeshBuilder:
    def __init__(self):
        self.positions = []
        self.normals = []
        self.uvs = []
        self.indices = []

    def add_loft(self, rings, closed_v=False, cap_start=True, cap_end=True):
        """
        rings: list of rings, each ring is a list of (x, y, z) tuples of equal length N.
        Generates smooth shaded lofted geometry with UVs and optional end caps.
        """
        n_rings = len(rings)
        n_seg = len(rings[0])
        base_idx = len(self.positions)

        verts = np.zeros((n_rings, n_seg, 3), dtype=np.float32)
        for i, r in enumerate(rings):
            verts[i] = np.array(r, dtype=np.float32)

        # Compute vertex normals by averaging face normals
        norms = np.zeros_like(verts)
        tris = []
        for i in range(n_rings - 1):
            for j in range(n_seg):
                jn = (j + 1) % n_seg
                i00 = i * n_seg + j
                i10 = (i + 1) * n_seg + j
                i11 = (i + 1) * n_seg + jn
                i01 = i * n_seg + jn
                tris.append((i00, i10, i11))
                tris.append((i00, i11, i01))

        flat_v = verts.reshape(-1, 3)
        flat_n = np.zeros_like(flat_v)
        for a, b, c in tris:
            e1 = flat_v[b] - flat_v[a]
            e2 = flat_v[c] - flat_v[a]
            fn = np.cross(e1, e2)
            flat_n[a] += fn
            flat_n[b] += fn
            flat_n[c] += fn
        lens = np.linalg.norm(flat_n, axis=1, keepdims=True) + 1e-8
        flat_n /= lens

        for i in range(n_rings):
            v_coord = i / max(1, n_rings - 1)
            for j in range(n_seg):
                u_coord = j / max(1, n_seg)
                idx = i * n_seg + j
                self.positions.append(tuple(flat_v[idx]))
                self.normals.append(tuple(flat_n[idx]))
                self.uvs.append((u_coord, v_coord))

        for a, b, c in tris:
            self.indices.extend([base_idx + a, base_idx + b, base_idx + c])

        if cap_start:
            center = verts[0].mean(axis=0)
            c_idx = len(self.positions)
            # Estimate outward normal
            n_dir = flat_v[0] - flat_v[n_seg]
            n_dir = n_dir / (np.linalg.norm(n_dir) + 1e-8)
            self.positions.append(tuple(center))
            self.normals.append(tuple(n_dir))
            self.uvs.append((0.5, 0.0))
            for j in range(n_seg):
                jn = (j + 1) % n_seg
                self.indices.extend([c_idx, base_idx + jn, base_idx + j])

        if cap_end:
            center = verts[-1].mean(axis=0)
            c_idx = len(self.positions)
            last_row = base_idx + (n_rings - 1) * n_seg
            n_dir = flat_v[-1] - flat_v[-1 - n_seg]
            n_dir = n_dir / (np.linalg.norm(n_dir) + 1e-8)
            self.positions.append(tuple(center))
            self.normals.append(tuple(n_dir))
            self.uvs.append((0.5, 1.0))
            for j in range(n_seg):
                jn = (j + 1) % n_seg
                self.indices.extend([c_idx, last_row + j, last_row + jn])

    def add_sphere(self, center, rx, ry, rz, rings=10, segs=16):
        cx, cy, cz = center
        ring_list = []
        for i in range(1, rings):
            phi = math.pi * i / rings
            y = cy + ry * math.cos(phi)
            sr = math.sin(phi)
            ring = []
            for j in range(segs):
                th = 2.0 * math.pi * j / segs
                ring.append((cx + rx * sr * math.cos(th), y, cz + rz * sr * math.sin(th)))
            ring_list.append(ring)
        self.add_loft(ring_list, cap_start=True, cap_end=True)

    def add_tube_along_curve(self, points, radii, segs=12, twist=0.0, cap_start=True, cap_end=True):
        """Extrude a circular/organic tube along a 3D polyline."""
        pts = [np.array(p, dtype=np.float32) for p in points]
        rings = []
        prev_up = np.array([0.0, 1.0, 0.0], dtype=np.float32)
        for i, p in enumerate(pts):
            if i == 0:
                tang = pts[1] - pts[0]
            elif i == len(pts) - 1:
                tang = pts[-1] - pts[-2]
            else:
                tang = pts[i + 1] - pts[i - 1]
            tang = tang / (np.linalg.norm(tang) + 1e-8)
            if abs(np.dot(tang, prev_up)) > 0.95:
                prev_up = np.array([1.0, 0.0, 0.0], dtype=np.float32)
            right = np.cross(tang, prev_up)
            right = right / (np.linalg.norm(right) + 1e-8)
            up = np.cross(right, tang)
            up = up / (np.linalg.norm(up) + 1e-8)
            prev_up = up

            rad = radii[i]
            rx, ry = (rad, rad) if isinstance(rad, (int, float)) else rad
            ring = []
            for j in range(segs):
                th = 2.0 * math.pi * j / segs + twist * (i / max(1, len(pts) - 1))
                offset = right * (rx * math.cos(th)) + up * (ry * math.sin(th))
                ring.append(tuple(p + offset))
            rings.append(ring)
        self.add_loft(rings, cap_start=cap_start, cap_end=cap_end)

    def to_arrays(self):
        pos = np.array(self.positions, dtype=np.float32)
        nor = np.array(self.normals, dtype=np.float32)
        uv = np.array(self.uvs, dtype=np.float32)
        idx = np.array(self.indices, dtype=np.uint32)
        return pos, nor, uv, idx


class GLBExporter:
    def __init__(self):
        self.bin_chunks = []
        self.bin_len = 0
        self.buffer_views = []
        self.accessors = []
        self.images = []
        self.textures = []
        self.materials = []
        self.meshes = []
        self.nodes = []
        self.root_nodes = []

    def _append_bytes(self, data: bytes, target=None):
        # 4-byte align
        pad = (4 - (self.bin_len % 4)) % 4
        if pad:
            self.bin_chunks.append(bytes(pad))
            self.bin_len += pad
        offset = self.bin_len
        self.bin_chunks.append(data)
        self.bin_len += len(data)
        bv = {"buffer": 0, "byteOffset": offset, "byteLength": len(data)}
        if target is not None:
            bv["target"] = target
        bv_idx = len(self.buffer_views)
        self.buffer_views.append(bv)
        return bv_idx

    def add_image_file(self, png_path):
        with open(png_path, "rb") as f:
            raw = f.read()
        bv_idx = self._append_bytes(raw)
        img_idx = len(self.images)
        self.images.append({"bufferView": bv_idx, "mimeType": "image/png"})
        tex_idx = len(self.textures)
        self.textures.append({"source": img_idx})
        return tex_idx

    def add_material(self, name, base_color=(1, 1, 1, 1), metallic=0.0, roughness=0.5,
                     albedo_tex=None, normal_tex=None, roughness_tex=None,
                     emissive_factor=(0, 0, 0), emissive_tex=None, double_sided=False):
        pbr = {
            "baseColorFactor": list(base_color),
            "metallicFactor": float(metallic),
            "roughnessFactor": float(roughness),
        }
        if albedo_tex is not None:
            pbr["baseColorTexture"] = {"index": albedo_tex}
        if roughness_tex is not None:
            pbr["metallicRoughnessTexture"] = {"index": roughness_tex}
        mat = {"name": name, "pbrMetallicRoughness": pbr, "doubleSided": double_sided}
        if normal_tex is not None:
            mat["normalTexture"] = {"index": normal_tex, "scale": 1.0}
        if emissive_tex is not None:
            mat["emissiveTexture"] = {"index": emissive_tex}
            mat["emissiveFactor"] = list(emissive_factor)
        elif any(c > 0 for c in emissive_factor):
            mat["emissiveFactor"] = list(emissive_factor)
        idx = len(self.materials)
        self.materials.append(mat)
        return idx

    def add_mesh(self, name, primitives):
        """primitives: list of (MeshBuilder, material_idx)"""
        gltf_prims = []
        for mb, mat_idx in primitives:
            pos, nor, uv, idx = mb.to_arrays()
            pos_bv = self._append_bytes(pos.tobytes(), target=34962)
            nor_bv = self._append_bytes(nor.tobytes(), target=34962)
            uv_bv = self._append_bytes(uv.tobytes(), target=34962)
            idx_bv = self._append_bytes(idx.tobytes(), target=34963)

            pos_acc = len(self.accessors)
            self.accessors.append({
                "bufferView": pos_bv, "componentType": 5126, "count": len(pos),
                "type": "VEC3",
                "min": pos.min(axis=0).tolist(),
                "max": pos.max(axis=0).tolist(),
            })
            nor_acc = len(self.accessors)
            self.accessors.append({
                "bufferView": nor_bv, "componentType": 5126, "count": len(nor), "type": "VEC3"
            })
            uv_acc = len(self.accessors)
            self.accessors.append({
                "bufferView": uv_bv, "componentType": 5126, "count": len(uv), "type": "VEC2"
            })
            idx_acc = len(self.accessors)
            self.accessors.append({
                "bufferView": idx_bv, "componentType": 5125, "count": len(idx), "type": "SCALAR"
            })
            gltf_prims.append({
                "attributes": {"POSITION": pos_acc, "NORMAL": nor_acc, "TEXCOORD_0": uv_acc},
                "indices": idx_acc,
                "material": mat_idx,
            })
        mesh_idx = len(self.meshes)
        self.meshes.append({"name": name, "primitives": gltf_prims})
        return mesh_idx

    def add_node(self, name, mesh=None, translation=None, children=None, is_root=False):
        node = {"name": name}
        if mesh is not None:
            node["mesh"] = mesh
        if translation is not None:
            node["translation"] = [float(x) for x in translation]
        if children:
            node["children"] = list(children)
        idx = len(self.nodes)
        self.nodes.append(node)
        if is_root:
            self.root_nodes.append(idx)
        return idx

    def write_glb(self, out_path):
        # Pad binary buffer to 4-byte boundary
        pad = (4 - (self.bin_len % 4)) % 4
        if pad:
            self.bin_chunks.append(bytes(pad))
            self.bin_len += pad
        bin_data = b"".join(self.bin_chunks)

        gltf = {
            "asset": {
                "version": "2.0",
                "generator": "HumanSimulatorGiants-ProceduralSculptor-1.0",
            },
            "scene": 0,
            "scenes": [{"name": "Scene", "nodes": self.root_nodes}],
            "nodes": self.nodes,
            "meshes": self.meshes,
            "materials": self.materials,
            "buffers": [{"byteLength": len(bin_data)}],
            "bufferViews": self.buffer_views,
            "accessors": self.accessors,
        }
        if self.images:
            gltf["images"] = self.images
            gltf["textures"] = self.textures

        json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
        j_pad = (4 - (len(json_bytes) % 4)) % 4
        json_bytes += b" " * j_pad

        total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_data)
        with open(out_path, "wb") as f:
            f.write(struct.pack("<III", 0x46546C67, 2, total_len))
            f.write(struct.pack("<II", len(json_bytes), 0x4E4F534A))
            f.write(json_bytes)
            f.write(struct.pack("<II", len(bin_data), 0x004E4942))
            f.write(bin_data)


# ---------------------------------------------------------------------------
# 1. Pelagic Baleen Leviathan (~82m Colossal Ocean Creature)
# ---------------------------------------------------------------------------

def build_pelagic_leviathan(out_path):
    exp = GLBExporter()
    alb = exp.add_image_file(os.path.join(TEX_DIR, "leviathan_albedo.png"))
    nor = exp.add_image_file(os.path.join(TEX_DIR, "leviathan_normal.png"))
    em = exp.add_image_file(os.path.join(TEX_DIR, "leviathan_emission.png"))

    mat_skin = exp.add_material(
        "LeviathanSkin", base_color=(0.94, 0.97, 1.0, 1.0), metallic=0.05, roughness=0.30,
        albedo_tex=alb, normal_tex=nor, emissive_factor=(0.14, 0.52, 0.68), emissive_tex=em, double_sided=True
    )
    mat_baleen = exp.add_material(
        "LeviathanBaleen", base_color=(0.86, 0.80, 0.66, 1.0), metallic=0.0, roughness=0.58,
        emissive_factor=(0.06, 0.16, 0.20), double_sided=True
    )
    mat_eye = exp.add_material(
        "LeviathanEye", base_color=(1.0, 0.78, 0.24, 1.0), metallic=0.08, roughness=0.08,
        emissive_factor=(0.95, 0.64, 0.12)
    )
    mat_fin = exp.add_material(
        "LeviathanDorsalFin", base_color=(0.12, 0.28, 0.40, 1.0), metallic=0.06, roughness=0.36,
        albedo_tex=alb, normal_tex=nor, emissive_factor=(0.05, 0.26, 0.36), emissive_tex=em, double_sided=True
    )

    # --- Main Body Hull (z from -15m to +18m = 33m core torso, tapering cleanly to match TailSeg1) ---
    body_mb = MeshBuilder()
    body_rings = []
    segs = 32
    for i in range(20):
        t = i / 19.0  # 0 = front shoulder (-15m), 1 = rear pelvis (+18m)
        z = -15.0 + t * 33.0
        # Broad majestic whale profile tapering smoothly to (4.8, 3.8) at z=+18m
        swell = math.sin(math.pi * (0.14 + 0.76 * (1.0 - t)))
        w = 4.6 + 4.4 * (swell ** 0.85) * (1.0 - 0.12 * t)
        h_top = 3.2 + 3.4 * (1.0 - t) ** 0.85
        h_bot = 2.6 + 3.0 * (1.0 - t) ** 0.90
        y_center = 0.55 * math.sin(t * math.pi)
        ring = []
        for j in range(segs):
            th = 2.0 * math.pi * j / segs
            pleat = 0.32 * math.sin(th * 16.0) if math.sin(th) < -0.15 else 0.0
            rx = w + pleat * 0.30
            ry = (h_top if math.sin(th) >= 0 else h_bot) + pleat
            keel = 0.70 * (max(0.0, math.sin(th)) ** 6)
            ring.append((rx * math.cos(th), y_center + ry * math.sin(th) + keel, z))
        body_rings.append(ring)
    body_mb.add_loft(body_rings, cap_start=True, cap_end=True)

    # Sleek, swept-back oceanic dorsal fin + two trailing ridge fins (deep teal, not white cones)
    crest_mb = MeshBuilder()
    for (z0, z1, peak_h, sweep_z, thick) in [
        (-8.0, 2.5, 7.6, 3.4, 1.05),
        (4.0, 11.0, 4.4, 2.2, 0.75),
        (12.0, 17.0, 2.6, 1.4, 0.55),
    ]:
        c_rings = []
        for k in range(10):
            u = k / 9.0
            z = z0 + (z1 - z0) * u
            base_y = 5.4 - (z + 10.0) * 0.08
            # Asymmetric swept-back fin curve (peaks toward rear)
            h = peak_h * (math.sin(u * math.pi) ** 0.75) * (0.65 + 0.55 * u)
            tip_z = z + sweep_z * (h / max(0.1, peak_h))
            hw = thick * (math.sin(u * math.pi) ** 0.55) + 0.14
            ring = [
                (0.0, base_y + h, tip_z),
                (hw * 0.52, base_y + h * 0.52, z + sweep_z * 0.35),
                (hw, base_y - 0.3, z),
                (0.0, base_y - 0.9, z),
                (-hw, base_y - 0.3, z),
                (-hw * 0.52, base_y + h * 0.52, z + sweep_z * 0.35),
            ]
            c_rings.append(ring)
        crest_mb.add_loft(c_rings, cap_start=True, cap_end=True)

    body_mesh = exp.add_mesh("BodyMesh", [(body_mb, mat_skin), (crest_mb, mat_fin)])

    # --- Vaulted Rounded Upper Head & Rostrum (pivots at [0, 0.5, -12.0], extends to local z = -23m -> world z = -35m) ---
    head_mb = MeshBuilder()
    head_rings = []
    for i in range(18):
        t = i / 17.0
        z = -t * 23.0
        # Smoothly rounded whale rostrum closing cleanly at snout tip
        taper = math.sqrt(max(0.015, 1.0 - (t ** 1.65)))
        w = 8.4 * taper
        h_top = 5.6 * taper
        arch_y = 1.2 * (1.0 - t)
        ring = []
        for j in range(26):
            th = 2.0 * math.pi * j / 26
            if math.sin(th) >= 0:
                y = arch_y + h_top * math.sin(th)
            else:
                y = arch_y + 0.45 * taper * math.sin(th)
            ring.append((w * math.cos(th), y, z))
        head_rings.append(ring)
    head_mb.add_loft(head_rings, cap_start=True, cap_end=True)

    # Smooth Continuous Baleen Curtain (family-friendly whale baleen recessed inside upper palate, NOT spiky teeth)
    baleen_mb = MeshBuilder()
    for side in (-1.0, 1.0):
        b_rings = []
        for i in range(14):
            t = 0.06 + 0.80 * (i / 13.0)
            z = -t * 22.0
            taper = math.sqrt(max(0.04, 1.0 - (t ** 1.65)))
            x_out = side * (7.2 * taper)
            x_in = side * (6.2 * taper)
            y_top = 1.15 * (1.0 - t) + 0.1
            y_bot = y_top - (1.85 * taper + 0.25)
            flute = 0.12 * math.sin(i * 2.4)
            ring = [
                (x_out, y_top, z),
                (x_out - side * 0.25 + side * flute, y_bot, z),
                (x_in, y_bot + 0.15, z),
                (x_in, y_top + 0.15, z),
            ]
            b_rings.append(ring)
        baleen_mb.add_loft(b_rings, cap_start=True, cap_end=True)

    # Expressive Glowing Amber Eyes nestled into sculpted brow sockets
    eye_mb = MeshBuilder()
    eye_mb.add_sphere((-7.85, 2.35, -4.4), 1.15, 1.18, 1.35, rings=10, segs=14)
    eye_mb.add_sphere((7.85, 2.35, -4.4), 1.15, 1.18, 1.35, rings=10, segs=14)

    head_mesh = exp.add_mesh("HeadMesh", [(head_mb, mat_skin), (baleen_mb, mat_baleen), (eye_mb, mat_eye)])

    # --- Sculpted Curved Lower Jaw (rounded whale mandible, hinges cleanly inside throat) ---
    jaw_mb = MeshBuilder()
    jaw_rings = []
    for i in range(16):
        t = i / 15.0
        z = -t * 21.5
        taper = math.sqrt(max(0.02, 1.0 - (t ** 1.65)))
        w = 7.7 * taper
        depth = 4.2 * taper
        ring = []
        for j in range(24):
            th = 2.0 * math.pi * j / 24
            if math.sin(th) <= 0:
                pleat = 0.30 * math.sin(th * 14.0) * taper
                y = (depth + pleat) * math.sin(th)
            else:
                y = -0.35 * taper + 0.45 * taper * math.sin(th)
            ring.append((w * math.cos(th), y, z))
        jaw_rings.append(ring)
    jaw_mb.add_loft(jaw_rings, cap_start=True, cap_end=True)
    jaw_mesh = exp.add_mesh("LowerJawMesh", [(jaw_mb, mat_skin)])

    # --- Massive Sweeping Humpback-Style Pectoral Flippers (23m each, embedded into shoulder hull) ---
    def make_pectoral(side):
        mb = MeshBuilder()
        p_rings = []
        for i in range(14):
            t = i / 13.0
            # Start 2.0m inside hull so shoulder join is 100% seamless
            x = side * (-2.0 + t * 24.0)
            z = t * 9.5 + 2.4 * math.sin(t * math.pi)
            y = -t * 2.2 + 1.1 * math.sin(t * math.pi)
            chord = 5.8 * (1.0 - 0.80 * (t ** 1.25)) * (0.78 + 0.32 * math.sin(t * math.pi))
            thick = 1.45 * (1.0 - 0.84 * t)
            scallop = 0.38 * math.sin(t * math.pi * 6.0)
            ring = []
            for j in range(14):
                th = 2.0 * math.pi * j / 14
                dz = (chord + (scallop if math.cos(th) < 0 else 0.0)) * math.cos(th)
                dy = thick * math.sin(th)
                ring.append((x, y + dy, z + dz))
            p_rings.append(ring)
        mb.add_loft(p_rings, cap_start=True, cap_end=True)
        return exp.add_mesh(f"Pectoral{'R' if side > 0 else 'L'}Mesh", [(mb, mat_skin)])

    pec_l_mesh = make_pectoral(-1.0)
    pec_r_mesh = make_pectoral(1.0)

    # --- Seamless Overlapping Articulated Tail Segments + Colossal 28m Crescent Fluke ---
    # TailSeg1 starts 2.5m inside rear torso (world z=15.0..30.5)
    t1_mb = MeshBuilder()
    t1_mb.add_tube_along_curve(
        [(0, 0.1, -1.5), (0, 0.15, 4.0), (0, 0.1, 10.0), (0, 0.0, 15.5)],
        [(5.2, 4.1), (4.2, 3.4), (3.3, 2.7), (2.5, 2.1)], segs=22
    )
    t1_mesh = exp.add_mesh("TailSeg1Mesh", [(t1_mb, mat_skin)])

    # TailSeg2 overlaps TailSeg1 by 2.0m (world z=28.5..42.5)
    t2_mb = MeshBuilder()
    t2_mb.add_tube_along_curve(
        [(0, 0.0, -1.8), (0, 0.0, 3.8), (0, -0.05, 8.8), (0, 0.0, 13.8)],
        [(2.65, 2.25), (2.15, 1.85), (1.70, 1.48), (1.35, 1.15)], segs=18
    )
    t2_mesh = exp.add_mesh("TailSeg2Mesh", [(t2_mb, mat_skin)])

    # TailFluke: thick central peduncle collar + 28m twin-lobed crescent fluke (world z=40..49m -> ~84m total!)
    fluke_mb = MeshBuilder()
    fluke_mb.add_tube_along_curve(
        [(0, 0, -2.0), (0, 0, 0.8), (0, 0, 3.2)],
        [(1.55, 1.30), (1.65, 1.10), (0.95, 0.55)], segs=14
    )
    for side in (-1.0, 1.0):
        f_rings = []
        for i in range(13):
            t = i / 12.0
            x = side * (t * 14.5)
            z = t * 6.2 - 1.4 * math.sin(t * math.pi)
            chord = 5.8 * (1.0 - 0.82 * (t ** 1.18)) * (0.85 + 0.28 * math.sin(t * math.pi))
            thick = 1.05 * (1.0 - 0.86 * t)
            ring = []
            for j in range(12):
                th = 2.0 * math.pi * j / 12
                ring.append((x, thick * math.sin(th), z + chord * math.cos(th)))
            f_rings.append(ring)
        fluke_mb.add_loft(f_rings, cap_start=True, cap_end=True)
    fluke_mesh = exp.add_mesh("TailFlukeMesh", [(fluke_mb, mat_fin)])

    # Clean named hierarchy with overlapping joints so tail NEVER looks detached
    n_fluke = exp.add_node("TailFluke", mesh=fluke_mesh, translation=[0, 0, 12.8])
    n_t2 = exp.add_node("TailSeg2", mesh=t2_mesh, translation=[0, 0, 14.2], children=[n_fluke])
    n_t1 = exp.add_node("TailSeg1", mesh=t1_mesh, translation=[0, 0.15, 16.0], children=[n_t2])
    n_jaw = exp.add_node("LowerJaw", mesh=jaw_mesh, translation=[0, -1.9, -11.5])
    n_head = exp.add_node("HeadUpper", mesh=head_mesh, translation=[0, 0.5, -11.8])
    n_pec_l = exp.add_node("PectoralLeft", mesh=pec_l_mesh, translation=[-7.0, -2.0, -6.0])
    n_pec_r = exp.add_node("PectoralRight", mesh=pec_r_mesh, translation=[7.0, -2.0, -6.0])
    exp.add_node(
        "PelagicLeviathan", mesh=body_mesh,
        children=[n_head, n_jaw, n_pec_l, n_pec_r, n_t1],
        is_root=True
    )

    exp.write_glb(out_path)


# ---------------------------------------------------------------------------
# 2. Giant Night Forest Guardian (~17.5m Towering Woodland Spirit)
# ---------------------------------------------------------------------------

def build_forest_guardian(out_path):
    exp = GLBExporter()
    alb = exp.add_image_file(os.path.join(TEX_DIR, "guardian_bark_albedo.png"))
    nor = exp.add_image_file(os.path.join(TEX_DIR, "guardian_bark_normal.png"))
    em = exp.add_image_file(os.path.join(TEX_DIR, "guardian_emission.png"))

    mat_bark = exp.add_material(
        "GuardianBark", base_color=(0.98, 0.95, 0.90, 1.0), metallic=0.02, roughness=0.78,
        albedo_tex=alb, normal_tex=nor, emissive_factor=(0.35, 0.25, 0.08), emissive_tex=em, double_sided=True
    )
    mat_dark_bark = exp.add_material(
        "GuardianDarkWood", base_color=(0.14, 0.10, 0.08, 1.0), metallic=0.0, roughness=0.88,
        normal_tex=nor, double_sided=True
    )
    # Matte natural woodland moss (NO mint-green neon emission!)
    mat_moss = exp.add_material(
        "GuardianCanopyMoss", base_color=(0.16, 0.34, 0.14, 1.0), metallic=0.0, roughness=0.94,
        double_sided=True
    )
    # Warm golden-amber lantern/eye/heartwood glow
    mat_glow = exp.add_material(
        "GuardianLanternGlow", base_color=(1.0, 0.86, 0.36, 1.0), metallic=0.04, roughness=0.16,
        emissive_factor=(1.0, 0.76, 0.18)
    )
    # Rich carved walnut-cedar woodland spirit mask (high contrast against glowing amber eyes)
    mat_mask = exp.add_material(
        "GuardianCarvedMask", base_color=(0.40, 0.29, 0.20, 1.0), metallic=0.0, roughness=0.68,
        normal_tex=nor, double_sided=True
    )

    # --- Sculpted Gnarled Cedar Torso, Pelvis & Layered Bark Shoulder Mantle (Torso pivot at y = 6.4m) ---
    torso_mb = MeshBuilder()
    torso_mb.add_tube_along_curve(
        [(0, -1.1, 0.0), (0, 0.3, 0.05), (0, 1.9, 0.12), (0, 3.8, -0.08), (0, 5.4, -0.18), (0, 6.7, -0.12)],
        [(2.35, 1.75), (1.85, 1.40), (1.50, 1.18), (2.35, 1.65), (2.95, 1.95), (1.55, 1.25)],
        segs=20, twist=0.35
    )
    # Braided root-skirt wrapping seamlessly over pelvis and hip sockets
    for k in range(10):
        ang = 2.0 * math.pi * k / 10.0
        torso_mb.add_tube_along_curve(
            [
                (1.35 * math.cos(ang), 0.7, 1.05 * math.sin(ang)),
                (1.90 * math.cos(ang), -0.45, 1.40 * math.sin(ang)),
                (2.05 * math.cos(ang), -1.75, 1.50 * math.sin(ang)),
            ],
            [0.42, 0.32, 0.14], segs=8
        )
    # Sculpted wooden rib-branches framing the FRONT (-Z) glowing heartwood core
    for side in (-1.0, 1.0):
        for rib_y in (2.5, 3.6, 4.7):
            torso_mb.add_tube_along_curve(
                [
                    (side * 0.65, rib_y, 1.25),
                    (side * 2.25, rib_y + 0.25, 0.0),
                    (side * 1.55, rib_y + 0.15, -1.45),
                    (side * 0.78, rib_y - 0.10, -1.72),
                ],
                [0.34, 0.40, 0.32, 0.20], segs=8
            )
    # Layered curved bark shoulder pauldrons (organic overlapping plates, NOT smooth egg blobs!)
    for side in (-1.0, 1.0):
        for p_i, (y_off, z_off, r_scale) in enumerate([(0.35, 0.1, 1.0), (-0.25, -0.25, 0.85), (0.05, 0.55, 0.80)]):
            torso_mb.add_tube_along_curve(
                [
                    (side * 1.6, 5.8 + y_off, z_off),
                    (side * 2.6, 5.65 + y_off, z_off - 0.15),
                    (side * 3.35, 5.05 + y_off, z_off - 0.25),
                ],
                [0.62 * r_scale, 0.55 * r_scale, 0.28 * r_scale], segs=9
            )

    # Organic irregular matte dark-moss tufts draped along upper shoulders & collar
    moss_mb = MeshBuilder()
    for (mx, my, mz, rx, ry, rz) in [
        (-2.2, 6.25, 0.15, 0.85, 0.45, 0.75), (-2.95, 5.95, -0.15, 0.68, 0.38, 0.65),
        (-1.6, 6.45, 0.45, 0.72, 0.42, 0.65),
        (2.2, 6.25, 0.15, 0.85, 0.45, 0.75), (2.95, 5.95, -0.15, 0.68, 0.38, 0.65),
        (1.6, 6.45, 0.45, 0.72, 0.42, 0.65),
        (0.0, 6.15, 1.25, 1.35, 0.70, 0.85),
    ]:
        moss_mb.add_sphere((mx, my, mz), rx, ry, rz, rings=7, segs=10)

    # Bright warm amber heartwood core clearly visible on the FRONT (-Z) chest
    heart_mb = MeshBuilder()
    heart_mb.add_sphere((0.0, 3.7, -1.62), 0.82, 1.25, 0.58, rings=10, segs=14)

    torso_mesh = exp.add_mesh("TorsoMesh", [(torso_mb, mat_bark), (moss_mb, mat_moss), (heart_mb, mat_glow)])

    # --- Expressive Carved Wooden Woodland Spirit Mask & Antler Crown (faces -Z, pivots at y = 13.0m) ---
    # Back cranium in bark
    cranium_mb = MeshBuilder()
    cranium_mb.add_sphere((0.0, 0.55, 0.15), 1.32, 1.48, 1.28, rings=10, segs=16)

    # Front sculpted heart-shaped carved spirit mask facing -Z
    mask_mb = MeshBuilder()
    mask_rings = []
    for i in range(11):
        t = i / 10.0  # 0 = top crown (y=+1.85), 1 = tapered chin (y=-0.95)
        y = 1.85 - t * 2.80
        # Broad forehead & cheekbones, graceful tapered chin
        w = 1.45 * math.sin(math.pi * (0.15 + 0.75 * t)) * (1.15 - 0.35 * t)
        z_front = -1.22 - 0.28 * math.sin(t * math.pi)
        z_back = -0.35
        ring = [
            (0.0, y, z_front - 0.18),
            (w * 0.55, y, z_front - 0.05),
            (w, y, z_front + 0.30),
            (w * 0.80, y, z_back),
            (0.0, y, z_back + 0.15),
            (-w * 0.80, y, z_back),
            (-w, y, z_front + 0.30),
            (-w * 0.55, y, z_front - 0.05),
        ]
        mask_rings.append(ring)
    mask_mb.add_loft(mask_rings, cap_start=True, cap_end=True)

    # Carved nose bridge & expressive brow arches on front (-Z)
    mask_mb.add_tube_along_curve(
        [(0.0, 1.15, -1.48), (0.0, 0.45, -1.68), (0.0, -0.05, -1.58)],
        [0.24, 0.22, 0.16], segs=8
    )
    mask_mb.add_tube_along_curve(
        [(-1.15, 1.15, -1.18), (-0.55, 1.38, -1.42), (0.0, 1.25, -1.50), (0.55, 1.38, -1.42), (1.15, 1.15, -1.18)],
        [0.18, 0.24, 0.22, 0.24, 0.18], segs=8
    )

    # Deep dark recessed eye sockets + subtle carved gentle smile hollow on -Z face
    socket_mb = MeshBuilder()
    socket_mb.add_sphere((-0.62, 0.72, -1.36), 0.44, 0.34, 0.22, rings=8, segs=12)
    socket_mb.add_sphere((0.62, 0.72, -1.36), 0.44, 0.34, 0.22, rings=8, segs=12)
    socket_mb.add_tube_along_curve(
        [(-0.46, -0.32, -1.36), (0.0, -0.44, -1.46), (0.46, -0.32, -1.36)],
        [0.09, 0.11, 0.09], segs=6
    )

    # Large, unmistakable glowing golden-amber spirit eyes protruding cleanly from sockets (-Z)
    eye_mb = MeshBuilder()
    eye_mb.add_sphere((-0.62, 0.72, -1.56), 0.30, 0.24, 0.22, rings=8, segs=12)
    eye_mb.add_sphere((0.62, 0.72, -1.56), 0.30, 0.24, 0.22, rings=8, segs=12)
    # Small glowing forehead spirit diamond rune & cheek marks
    eye_mb.add_sphere((0.0, 1.48, -1.48), 0.13, 0.20, 0.10, rings=6, segs=8)

    # Grand Branching Stag Antlers reaching +4.6m above head -> ~17.6m total height!
    antler_mb = MeshBuilder()
    antler_moss_mb = MeshBuilder()
    antler_lantern_mb = MeshBuilder()
    for side in (-1.0, 1.0):
        main_pts = [
            (side * 0.62, 1.55, -0.10),
            (side * 1.75, 2.55, 0.15),
            (side * 2.85, 3.65, -0.15),
            (side * 2.40, 4.75, -0.55),
        ]
        antler_mb.add_tube_along_curve(main_pts, [0.26, 0.20, 0.15, 0.06], segs=8)
        # Forward brow tine
        antler_mb.add_tube_along_curve(
            [(side * 1.30, 2.15, 0.05), (side * 1.05, 3.15, -0.95), (side * 0.90, 3.85, -1.30)],
            [0.16, 0.11, 0.05], segs=7
        )
        # Outer sweeping tine
        antler_mb.add_tube_along_curve(
            [(side * 2.35, 3.15, 0.0), (side * 3.55, 3.85, 0.05), (side * 3.95, 4.55, -0.15)],
            [0.15, 0.10, 0.04], segs=7
        )
        # Rear crown tine
        antler_mb.add_tube_along_curve(
            [(side * 2.65, 3.70, -0.15), (side * 1.95, 4.45, 0.45)],
            [0.12, 0.05], segs=7
        )
        # Subtle natural dark-moss foliage tufts on antler forks
        antler_moss_mb.add_sphere((side * 1.85, 2.60, 0.10), 0.34, 0.26, 0.34, rings=6, segs=8)
        antler_moss_mb.add_sphere((side * 2.80, 3.60, -0.15), 0.30, 0.24, 0.30, rings=6, segs=8)
        # Delicate warm golden firefly-lantern pods hanging from outer tines
        antler_lantern_mb.add_sphere((side * 3.55, 3.45, 0.05), 0.20, 0.30, 0.20, rings=7, segs=10)
        antler_lantern_mb.add_sphere((side * 1.05, 2.80, -0.95), 0.18, 0.26, 0.18, rings=7, segs=10)

    head_mesh = exp.add_mesh(
        "HeadMesh",
        [
            (cranium_mb, mat_bark),
            (mask_mb, mat_mask),
            (socket_mb, mat_dark_bark),
            (eye_mb, mat_glow),
            (antler_mb, mat_bark),
            (antler_moss_mb, mat_moss),
            (antler_lantern_mb, mat_glow),
        ]
    )

    # --- Long Crooked Willow-Bough Arms + Hanging Firefly Lanterns ---
    def make_arm(side):
        arm_mb = MeshBuilder()
        # Start slightly inside shoulder socket for seamless overlap
        arm_mb.add_tube_along_curve(
            [(-side * 0.35, 0.25, 0.0), (side * 0.80, -2.1, -0.30), (side * 1.05, -4.3, -0.75), (side * 0.72, -6.5, -1.35)],
            [0.72, 0.54, 0.42, 0.30], segs=12, twist=0.55
        )
        # Three gnarled finger-branches
        for ang in (-0.42, 0.0, 0.42):
            arm_mb.add_tube_along_curve(
                [
                    (side * 0.72, -6.5, -1.35),
                    (side * (0.72 + 0.36 * math.cos(ang)), -7.35, -1.55 + 0.36 * math.sin(ang)),
                    (side * (0.62 + 0.46 * math.cos(ang)), -8.0, -1.70 + 0.40 * math.sin(ang)),
                ],
                [0.15, 0.10, 0.04], segs=6
            )
        lan_mb = MeshBuilder()
        lan_mb.add_sphere((side * 0.74, -7.25, -1.45), 0.34, 0.46, 0.34, rings=8, segs=10)
        return exp.add_mesh(f"Arm{'R' if side > 0 else 'L'}Mesh", [(arm_mb, mat_bark), (lan_mb, mat_glow)])

    arm_l_mesh = make_arm(-1.0)
    arm_r_mesh = make_arm(1.0)

    # --- Thick Articulated Root-Strider Legs (seamlessly anchored into pelvis at y=6.4m down to y=0.0m) ---
    def make_leg(side):
        leg_mb = MeshBuilder()
        leg_mb.add_tube_along_curve(
            [(-side * 0.65, 0.85, 0.0), (-side * 0.05, -0.45, -0.15), (side * 0.18, -2.2, -0.40), (side * 0.14, -4.3, 0.18), (side * 0.10, -6.12, -0.15)],
            [0.58, 0.78, 0.64, 0.54, 0.64], segs=14, twist=0.45
        )
        # Splayed root-toes planted cleanly at y = -6.4m (world y = 0.0m)
        for ang in (-0.85, 0.0, 0.85, math.pi):
            leg_mb.add_tube_along_curve(
                [
                    (side * 0.1, -5.95, -0.15),
                    (side * 0.1 + 0.85 * math.sin(ang), -6.26, -0.15 - 0.90 * math.cos(ang)),
                    (side * 0.1 + 1.38 * math.sin(ang), -6.40, -0.15 - 1.42 * math.cos(ang)),
                ],
                [0.30, 0.20, 0.08], segs=7
            )
        return exp.add_mesh(f"Leg{'R' if side > 0 else 'L'}Mesh", [(leg_mb, mat_bark)])

    leg_l_mesh = make_leg(-1.0)
    leg_r_mesh = make_leg(1.0)

    # Hierarchy (front faces -Z cleanly!)
    n_head = exp.add_node("Head", mesh=head_mesh, translation=[0, 6.65, -0.15])
    n_arm_l = exp.add_node("ArmLeft", mesh=arm_l_mesh, translation=[-2.65, 5.25, -0.10])
    n_arm_r = exp.add_node("ArmRight", mesh=arm_r_mesh, translation=[2.65, 5.25, -0.10])
    n_torso = exp.add_node("Torso", mesh=torso_mesh, translation=[0, 6.4, 0], children=[n_head, n_arm_l, n_arm_r])
    n_leg_l = exp.add_node("LegLeft", mesh=leg_l_mesh, translation=[-1.32, 6.4, 0.0])
    n_leg_r = exp.add_node("LegRight", mesh=leg_r_mesh, translation=[1.32, 6.4, 0.0])
    exp.add_node("ForestGuardian", children=[n_torso, n_leg_l, n_leg_r], is_root=True)

    exp.write_glb(out_path)


# ---------------------------------------------------------------------------
# 3. Original Procedural WAV Audio Synthesis
# ---------------------------------------------------------------------------

def save_wav(samples, path, sr=22050):
    samples = np.clip(samples, -1.0, 1.0)
    pcm = (samples * 32767.0).astype(np.int16)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        wf.writeframes(pcm.tobytes())


def generate_audio():
    sr = 22050
    rng = np.random.default_rng(1337)

    # 1. Leviathan deep haunting whale-song call (4.0s)
    t = np.linspace(0, 4.0, int(sr * 4.0), endpoint=False)
    env = np.sin(math.pi * (t / 4.0)) ** 1.4
    freq = 62.0 + 18.0 * np.sin(t * 1.1) - 10.0 * (t / 4.0)
    phase = 2.0 * math.pi * np.cumsum(freq) / sr
    sig = (
        0.55 * np.sin(phase)
        + 0.25 * np.sin(2.0 * phase + 0.4)
        + 0.12 * np.sin(3.0 * phase)
        + 0.08 * np.sin(0.5 * phase)
    ) * env
    save_wav(sig * 0.8, os.path.join(AUD_DIR, "leviathan_call.wav"), sr)

    # 2. Leviathan gulp & joyful geyser splash (2.8s)
    t = np.linspace(0, 2.8, int(sr * 2.8), endpoint=False)
    noise = rng.standard_normal(len(t))
    # Simple moving-average lowpass for water whoosh
    kernel = np.ones(18) / 18.0
    whoosh = np.convolve(noise, kernel, mode="same")
    env_w = np.exp(-((t - 1.1) / 0.75) ** 2)
    sub = np.sin(2.0 * math.pi * (48.0 + 35.0 * np.exp(-t * 1.5)) * t) * np.exp(-t * 1.1)
    save_wav((whoosh * env_w * 0.85 + sub * 0.45) * 0.85, os.path.join(AUD_DIR, "leviathan_gulp_splash.wav"), sr)

    # 3. Forest Guardian heavy mossy footstep + timber creak (0.9s)
    t = np.linspace(0, 0.9, int(sr * 0.9), endpoint=False)
    thud_f = 58.0 * np.exp(-t * 4.5) + 26.0
    thud = np.sin(2.0 * math.pi * np.cumsum(thud_f) / sr) * np.exp(-t * 5.2)
    creak = np.sin(2.0 * math.pi * (190.0 + 30.0 * np.sin(t * 24.0)) * t) * np.exp(-((t - 0.25) / 0.15) ** 2) * 0.18
    leaf_rustle = np.convolve(rng.standard_normal(len(t)), np.ones(8) / 8.0, mode="same") * np.exp(-t * 4.0) * 0.22
    save_wav((thud * 0.75 + creak + leaf_rustle) * 0.85, os.path.join(AUD_DIR, "guardian_footstep.wav"), sr)

    # 4. Forest Guardian playful leaf-whirlwind & woodland chime (2.4s)
    t = np.linspace(0, 2.4, int(sr * 2.4), endpoint=False)
    breeze = np.convolve(rng.standard_normal(len(t)), np.ones(14) / 14.0, mode="same") * np.sin(math.pi * t / 2.4) * 0.45
    chime = np.zeros_like(t)
    for start, note_hz in [(0.15, 392.0), (0.38, 493.88), (0.62, 587.33), (0.90, 783.99), (1.22, 659.25)]:
        mask = t >= start
        dt = t[mask] - start
        chime[mask] += np.sin(2.0 * math.pi * note_hz * dt) * np.exp(-dt * 3.8) * 0.26
    save_wav((breeze + chime) * 0.85, os.path.join(AUD_DIR, "guardian_chime_whoosh.wav"), sr)


def main():
    global BASE_DIR, TEX_DIR, MOD_DIR, AUD_DIR
    parser = argparse.ArgumentParser(description="Generate procedural GLB, PBR PNG, and WAV assets for res://expansions/giants/")
    parser.add_argument("--output-dir", default=BASE_DIR, help="Target assets directory (default: ../project/expansions/giants/assets)")
    args = parser.parse_args()
    BASE_DIR = os.path.abspath(args.output_dir)
    TEX_DIR = os.path.join(BASE_DIR, "textures")
    MOD_DIR = os.path.join(BASE_DIR, "models")
    AUD_DIR = os.path.join(BASE_DIR, "audio")
    ensure_dirs()
    print("[1/4] Generating 1024x1024 PBR & VFX textures...")
    generate_textures()
    print("[2/4] Sculpting ~82m Pelagic Leviathan GLB...")
    build_pelagic_leviathan(os.path.join(MOD_DIR, "pelagic_leviathan.glb"))
    print("[3/4] Sculpting ~17.5m Forest Guardian GLB...")
    build_forest_guardian(os.path.join(MOD_DIR, "forest_guardian.glb"))
    print("[4/4] Synthesizing procedural WAV audio...")
    generate_audio()
    print("Done! Assets written to:", BASE_DIR)


if __name__ == "__main__":
    main()
