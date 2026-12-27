"""Rubbish that nobody had photographed: modelled here with the workbench of kit.py, in the same three grades as the rest.
Blender -b --factory-startup -P tools/landfill/own.py"""
import math, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from items import GENERAL, ITEMS, keep, plainer
PG = {k: i for i, k in enumerate(GENERAL)}
WHITE, CREAM, MINT, BLACK, STEEL = (0.92, 0.92, 0.90), (0.90, 0.84, 0.66), (0.60, 0.80, 0.72), (0.06, 0.06, 0.065), (0.62, 0.63, 0.65)


def wave(g, f): g.p = f(g.p); return g


def swirl(h=0.24, r=0.12, turns=3.1, sides=14, step=30, seed=1, tip=0.055):
    """The one and only: a soft-serve of the other kind. Stands on the ground, h high."""
    n = int(turns * step); t = np.linspace(0, 1, n + 1); a = t * turns * 2 * math.pi; thick = r * 0.47 * (1 - 0.62 * t) ; way = (r - thick * 0.9) * (1 - t) ** 0.85; y = thick[0] * 0.80 + (h - thick[0] * 0.8 - tip) * t ** 1.05
    q = np.random.default_rng(seed); wob = 1 + 0.06 * np.sin(a * 2.3 + q.random() * 6) + 0.04 * np.sin(a * 5.1); path = np.stack([np.cos(a) * way * wob, y, np.sin(a) * way * wob], 1); end = path[-1]; tail = np.array([end + [math.cos(1.2 * s) * 0.022 * s, tip * s, math.sin(1.2 * s) * 0.03 * s] for s in np.linspace(0.12, 1, 7)]) ; path = np.vstack([path, tail]); rad = np.concatenate([thick, thick[-1] * np.array([0.96, 0.9, 0.78, 0.62, 0.44, 0.25, 0.05])]); start = np.array([0.02, 0.35, 0.68, 0.88, 1.0]); rad[:5] *= start
    g = tube(path, rad, sides, PG['poop'], (1, 1, 1), 1.0, k=2.6, around=2); core = lathe([(0, 0.004), (r * 0.62, 0.004), (r * 0.60, h * 0.3), (r * 0.30, h * 0.62), (0, h * 0.8)], 12, PG['poop'], k=2.6); g.add(core); return g


def log(l=0.22, r=0.035, bend=0.05, seed=2):
    s = np.linspace(-1, 1, 15); q = np.random.default_rng(seed); p = np.stack([s * l / 2, r + 0.004 * np.sin(s * 9), bend * s ** 2 + 0.008 * np.sin(s * 5 + q.random() * 6)], 1); return tube(p, r * np.sqrt(np.clip(1.02 - np.abs(s) ** 5, 0.02, 1)) * (1 + 0.09 * np.sin(s * 8 + 1) + 0.05 * np.sin(s * 17)), 12, PG['poop'], k=2.6, around=2)


def fridge(open_door=False, tint=WHITE, seed=0):
    w, h, d = 0.60, 1.68, 0.60; g = Geo(); e = PG['enamel']; sh = (seed * 0.37, seed * 0.21)
    if not open_door: g.add(box((w, h, d), 0.018, e, tint, k=0.8, shift=sh))
    else:          # a hollow one: five walls and what is left of the inside
        t = 0.05; g.add(box((w, h, t), 0.012, e, tint, k=0.8, at=(0, 0, -d / 2 + t / 2))); g.add(box((t, h, d - t), 0.012, e, tint, k=0.8, at=(-w / 2 + t / 2, 0, t / 2))); g.add(box((t, h, d - t), 0.012, e, tint, k=0.8, at=(w / 2 - t / 2, 0, t / 2))); g.add(box((w, t, d), 0.012, e, tint, k=0.8, at=(0, h / 2 - t / 2, 0))); g.add(box((w, t, d), 0.012, e, tint, k=0.8, at=(0, -h / 2 + t / 2, 0))); g.add(box((w - 0.1, 0.05, d - 0.1), 0.01, e, tint, k=0.8, at=(0, 0.42, 0)))
        for y in (-0.1, -0.42): g.add(box((w - 0.1, 0.014, d - 0.14), 0.004, PG['tin'], (0.8, 0.85, 0.85), at=(0, y, 0)))
        g.add(swirl(0.17, 0.09), mat((0.05, -0.41, 0.02))); g.add(box((0.2, 0.12, 0.16), 0.006, PG['cardboard'], (0.9, 0.7, 0.6), k=1.5), mat((-0.1, -0.02, 0), 20))
    def door(y0, y1): q = box((w - 0.004, y1 - y0 - 0.012, 0.055), 0.016, e, tint, k=0.8, shift=(0.31 + sh[0], 0.17), at=(0, (y0 + y1) / 2, 0)); q.add(tube([(w / 2 - 0.05, (y0 + y1) / 2 - 0.13, 0.03), (w / 2 - 0.05, (y0 + y1) / 2 - 0.12, 0.062), (w / 2 - 0.05, (y0 + y1) / 2 + 0.12, 0.062), (w / 2 - 0.05, (y0 + y1) / 2 + 0.13, 0.03)], 0.011, 8, PG['tin'], (0.9, 0.9, 0.9))); return q
    top = door(0.42, h / 2); low = door(-h / 2 + 0.05, 0.42)
    if open_door: g.add(top, mat((0, 0, d / 2 + 0.02))); g.add(low, mat((-w / 2, 0, d / 2 + 0.03)) @ mat((0, 0, 0), -112) @ mat((w / 2, 0, 0)))
    else: g.add(top, mat((0, 0, d / 2 + 0.024))); g.add(low, mat((0, 0, d / 2 + 0.024)))
    g.add(box((w - 0.14, h * 0.62, 0.03), 0.008, PG['tin'], (0.3, 0.3, 0.3), k=2, at=(0, -0.1, -d / 2 - 0.016))); return g


def washer(tint=WHITE, seed=0):
    w, h, d = 0.60, 0.85, 0.58; e = PG['enamel']; g = box((w, h, d), 0.016, e, tint, k=0.9, shift=(seed * 0.4, 0.3)); z = d / 2
    ring = lathe([(0.145, 0.0), (0.205, 0.0), (0.21, 0.018), (0.195, 0.038), (0.165, 0.044), (0.148, 0.030), (0.140, 0.010), (0.145, 0.0)], 28, PG['tin'], (0.85, 0.85, 0.87)); glass = lathe([(0.15, 0.018), (0.12, 0.052), (0.06, 0.072), (0, 0.078)], 24, PG['plastic'], (0.05, 0.06, 0.07), 0.25)
    for q in (ring, glass): g.add(q, mat((0, -0.06, z + 0.001), 0, 90))
    g.add(box((w - 0.03, 0.11, 0.012), 0.004, PG['plastic'], (0.30, 0.31, 0.33), at=(0, h / 2 - 0.085, z + 0.005))); g.add(box((0.17, 0.075, 0.014), 0.004, e, tint, at=(-0.18, h / 2 - 0.085, z + 0.012)))
    for x in (0.03, 0.13, 0.215): g.add(lathe([(0.026, 0), (0.024, 0.022), (0, 0.024)], 14, PG['plastic'], WHITE, 0.6), mat((x, h / 2 - 0.085, z + 0.010), 0, 90))
    return g


def oval(rx, rz, n=28, p=2.0, front=0.0):
    a = np.linspace(0, 2 * math.pi, n + 1); c, s = np.cos(a), np.sin(a); f = (np.abs(c) ** p + np.abs(s) ** p) ** (-1 / p); return np.stack([c * f * rx, s * f * rz + front * np.maximum(s, 0) * rz], 1)


def loft(rings, page, tint=(1, 1, 1), gloss=1.0, k=1.0, cap0=False, cap1=False):
    """A skin over rings of corners, one above the other: [(n, 3), ...]; its front looks outwards when the rings run counter-clockwise from below."""
    P = np.array(rings, float); g = sheet(P.transpose(1, 0, 2), page, tint, gloss, k=k); m = P.shape[1]
    # the seam: both ends share one normal
    n = g.n.reshape(P.shape[1], P.shape[0], 3); s = n[0] + n[-1]; s /= np.maximum(np.linalg.norm(s, axis=1, keepdims=True), 1e-9); n[0] = n[-1] = s; g.n = n.reshape(-1, 3)
    for on, ring, up in ((cap0, P[0], -1), (cap1, P[-1], 1)):
        if on: c = ring[:-1].mean(0); q = np.vstack([ring[:-1], c]); j = np.arange(m - 1); t = np.stack([j, np.full(m - 1, m - 1), (j + 1) % (m - 1)], 1); t = t if up > 0 else t[:, ::-1]; g.put(q, np.tile([0, up, 0.0], (m, 1)), q[:, [0, 2]] * k, t, page, tint, gloss)
    return g


def lay(xy, y, z0=0.0): return np.stack([xy[:, 0], np.full(len(xy), y), xy[:, 1] + z0], 1)


def toilet(tint=(1, 1, 1), seat=True, lid=True):
    """Stands on the ground, looks to +z."""
    c = PG['china']; g = Geo(); g.add(loft([lay(oval(0.125, 0.20, 28, 2.6), 0, -0.02), lay(oval(0.115, 0.185, 28, 2.6), 0.05, -0.02), lay(oval(0.105, 0.17, 28, 2.4), 0.14, -0.01), lay(oval(0.13, 0.20, 28, 2.2), 0.24, 0.02), lay(oval(0.178, 0.245, 28, 2.1), 0.35, 0.06), lay(oval(0.188, 0.255, 28, 2.1), 0.385, 0.06), lay(oval(0.185, 0.252, 28, 2.1), 0.40, 0.06), lay(oval(0.135, 0.195, 28, 2.1), 0.40, 0.07), lay(oval(0.125, 0.18, 28, 2.1), 0.385, 0.07), lay(oval(0.105, 0.145, 28, 2.0), 0.30, 0.06), lay(oval(0.05, 0.07, 28, 2.0), 0.22, 0.03), lay(oval(0.01, 0.01, 28, 2.0), 0.20, 0.02)], c, tint, k=0.8))
    g.add(lathe([(0, 0), (0.10, 0), (0.10, 0.003)], 16, PG['film'], (0.35, 0.45, 0.35), 0.15), mat((0, 0.285, 0.055), k=(1, 1, 1.35)))
    g.add(box((0.40, 0.34, 0.17), 0.03, c, tint, k=0.8, at=(0, 0.585, -0.245))); g.add(box((0.43, 0.035, 0.195), 0.014, c, tint, k=0.8, at=(0, 0.772, -0.245))); g.add(box((0.24, 0.10, 0.14), 0.03, c, tint, at=(0, 0.375, -0.2))); g.add(box((0.055, 0.016, 0.018), 0.006, PG['tin'], (0.95, 0.95, 0.95), at=(-0.13, 0.69, -0.152)))
    if seat: g.add(loft([lay(oval(0.19, 0.24, 28, 2.1), 0.405, 0.075), lay(oval(0.196, 0.247, 28, 2.1), 0.415, 0.075), lay(oval(0.185, 0.235, 28, 2.1), 0.428, 0.075), lay(oval(0.13, 0.175, 28, 2.1), 0.426, 0.08), lay(oval(0.122, 0.165, 28, 2.1), 0.412, 0.08), lay(oval(0.128, 0.172, 28, 2.1), 0.402, 0.08)], PG['plastic'], (0.95, 0.95, 0.93), 0.6))
    if lid: q = loft([lay(oval(0.185, 0.235, 28, 2.1), 0.0), lay(oval(0.192, 0.242, 28, 2.1), 0.006), lay(oval(0.186, 0.236, 28, 2.1), 0.018), lay(oval(0.02, 0.02, 28, 2.1), 0.026)], PG['plastic'], (0.95, 0.95, 0.93), 0.6, cap0=True); g.add(q, mat((0, 0.42, -0.145), 0, -98) @ mat((0, 0, 0.24)))
    return g


def tub(tint=(1, 1, 1)):
    c = PG['china']; o = lambda k, z=1.0, y=0.0: lay(oval(0.36 * k, 0.76 * k * z, 32, 2.8), y); q = lambda x, z, y: lay(oval(x, z, 32, 2.8), y)
    g = loft([q(0.20, 0.52, 0.10), q(0.27, 0.62, 0.13), q(0.325, 0.71, 0.27), q(0.345, 0.74, 0.50), q(0.375, 0.785, 0.525), q(0.39, 0.80, 0.545), q(0.375, 0.785, 0.565), q(0.335, 0.74, 0.55), q(0.315, 0.705, 0.45), q(0.28, 0.64, 0.24), q(0.20, 0.52, 0.16), q(0.02, 0.05, 0.15)], c, tint, k=0.7, cap0=True)
    for x in (-1, 1):
        for z in (-1, 1): g.add(tube([(x * 0.22, 0.17, z * 0.50), (x * 0.29, 0.13, z * 0.56), (x * 0.30, 0.06, z * 0.58), (x * 0.32, 0.02, z * 0.60)], [0.05, 0.045, 0.028, 0.036], 8, PG['tin'], (0.85, 0.72, 0.42)))
    g.add(tube([(0, 0.55, -0.77), (0, 0.68, -0.77), (0, 0.72, -0.74), (0, 0.70, -0.66)], 0.018, 8, PG['tin'], (0.9, 0.9, 0.9))); return g


def mattress(tint=(1, 1, 1)):
    g = box((0.92, 0.20, 1.90), 0.05, PG['ticking'], tint, k=0.9, cut=0.16)
    def f(p): x, y, z = p.T; b = 0.09 * np.sin(z * 1.9 + 0.5) + 0.04 * np.cos(x * 4) * np.sign(1); dent = 0.018 * (np.cos(x * 14) * np.cos(z * 14)) * np.sign(y) * (np.abs(y) > 0.06); return np.stack([x, y + b + dent, z], 1)
    wave(g, f); n = g.n.copy(); g.n = n; return g


def bin_(tint=(0.10, 0.32, 0.16), open_lid=False):
    """A wheelie bin; stands on the ground, looks to +z."""
    P = PG['plastic']; r = lambda w, d, y, z=0.0: lay(oval(w, d, 24, 7), y, z); g = loft([r(0.215, 0.23, 0.05), r(0.22, 0.235, 0.09), r(0.27, 0.32, 0.90, 0.02), r(0.29, 0.345, 0.905, 0.02), r(0.292, 0.348, 0.955, 0.02), r(0.262, 0.312, 0.955, 0.02), r(0.25, 0.30, 0.80, 0.02), r(0.20, 0.21, 0.10)], P, tint, 0.9, k=1.2, cap0=True, cap1=True)
    lid = loft([r(0.292, 0.348, 0.0), r(0.298, 0.354, 0.012), r(0.29, 0.345, 0.05), r(0.24, 0.29, 0.085), r(0.02, 0.02, 0.095)], P, np.array(tint) * 0.92, 0.9, k=1.2, cap0=True); g.add(lid, mat((0, 0.962, -0.33), 0, -118 if open_lid else 0) @ mat((0, 0, 0.35)))
    g.add(tube([(-0.24, 0.96, -0.36), (0.24, 0.96, -0.36)], 0.016, 8, P, np.array(tint) * 0.8)); g.add(tube([(-0.27, 0.10, -0.25), (0.27, 0.10, -0.25)], 0.012, 6, PG['tin'], STEEL))
    for x in (-1, 1): g.add(lathe([(0.0, -0.025), (0.08, -0.025), (0.098, -0.015), (0.098, 0.015), (0.08, 0.025), (0, 0.025)], 18, P, BLACK, 1.1), mat((x * 0.262, 0.10, -0.25), 0, 0, 90))
    g.add(box((0.24, 0.16, 0.004), 0.001, PG['label'], (0.9, 0.95, 0.9), at=(0, 0.60, 0.268)).moved(mat((0, 0, 0), 0, 0))); return g


def pizza_box(open_lid=True):
    p = PG['pizza']; c = PG['cardboard']; s = 0.34; g = box((s, 0.036, s), 0.003, c, (1.1, 1.05, 0.95), k=2.0)
    top = box((s, 0.004, s), 0.001, c, (1.1, 1.05, 0.95), k=2.0); q = np.array([[-1, 0, -1], [1, 0, -1], [1, 0, 1], [-1, 0, 1]]) * (s / 2 - 0.002); q[:, 1] = 0.0032; top.put(q, np.tile([0, 1.0, 0], (4, 1)), [[0, 0], [1, 0], [1, 1], [0, 1]], [[0, 2, 1], [0, 3, 2]], p)
    g.add(top, mat((0, 0.02, -s / 2)) @ mat((0, 0, 0), 0, -104 if open_lid else 0) @ mat((0, 0, s / 2)))
    if open_lid:          # one slice is always left
        a = np.array([[-0.055, 0.0, -0.12], [0.055, 0, -0.12], [0.0, 0, 0.09]]) + [0.04, 0.024, 0.02]; uv = [[0.21, 0.22], [0.79, 0.22], [0.5, 0.78]]; g.put(a, np.tile([0, 1.0, 0], (3, 1)), uv, [[0, 2, 1]], p); g.add(tube([(-0.02, 0.028, -0.10), (0.10, 0.028, -0.10)], 0.012, 6, PG['cardboard'], (0.9, 0.6, 0.35)))
    return g


def flat_box(seed=3):
    q = np.random.default_rng(seed); u = np.linspace(-0.55, 0.55, 9); v = np.linspace(-0.36, 0.36, 7); U, V = np.meshgrid(u, v, indexing='ij'); H = 0.05 * np.abs(U) ** 1.2 + 0.03 * np.sin(U * 5 + q.random() * 6) * np.cos(V * 6) + np.where(np.abs(U) > 0.28, (np.abs(U) - 0.28) * 0.5 * q.choice([-1, 1]), 0); return sheet(np.stack([V, H, U], 2)[::-1], PG['cardboard'], (1.0, 0.96, 0.9), k=1.4, thick=0.005)


def paper(seed=4, page='newspaper', w=0.30, l=0.42, tint=(1, 1, 1), rough=0.035):
    q = np.random.default_rng(seed); a, b = 7, 9; U, V = np.meshgrid(np.linspace(-0.5, 0.5, a), np.linspace(-0.5, 0.5, b), indexing='ij'); f = q.random(6) * 6.28; H = rough * (np.sin(U * 5 + f[0]) * np.cos(V * 4 + f[1]) + 0.6 * np.sin((U + V) * 9 + f[2]) + 0.4 * np.sin((U - V) * 13 + f[3])); uv = np.stack([U + 0.5, V + 0.5], 2) * [0.9, 1.0]; return sheet(np.stack([U * w * 2, H, V * l], 2)[::-1], PG[page], tint, uv=uv[::-1], both=True)


def carrier(seed=5, tint=(0.9, 0.9, 0.95)):
    """A shopping bag that the wind has had."""
    q = np.random.default_rng(seed); g = ball(0.17, PG['film'], tint, 0.8, k=2.0, rings=8, sides=14, squash=0.75); f = q.random(8) * 6.28
    def w(p): x, y, z = p.T; r = 1 + 0.18 * np.sin(x * 21 + f[0]) * np.cos(z * 19 + f[1]) + 0.14 * np.sin(y * 27 + f[2] + x * 13) + 0.10 * np.sin((x + z) * 41 + f[3]); return p * r[:, None]
    wave(g, w)
    for s in (-1, 1): g.add(tube([(s * 0.05, 0.10, -0.05), (s * 0.07, 0.20, -0.03), (s * 0.05, 0.25, 0.01), (s * 0.03, 0.20, 0.05), (s * 0.04, 0.10, 0.06)], 0.012, 5, PG['film'], tint, 0.8))
    return g


def plank(l=2.1, w=0.16, seed=6): q = np.random.default_rng(seed); return box((w, 0.028, l), 0.003, PG['planks'], (0.95, 0.9, 0.85), k=0.9, shift=(q.random(), q.random()))


def pallet():
    g = Geo(); P = PG['planks']; q = np.random.default_rng(8)
    for x in np.linspace(-0.53, 0.53, 7): g.add(box((0.095, 0.02, 0.80), 0.002, P, np.ones(3) * q.uniform(0.75, 1.05), k=0.9, at=(x, 0.062, 0), shift=(q.random(), 0)))
    for z in (-0.35, 0, 0.35):
        for x in (-0.53, 0, 0.53): g.add(box((0.10, 0.075, 0.09), 0.003, P, (0.85, 0.8, 0.75), k=0.9, at=(x, 0.014, z), shift=(q.random(), 0.3)))
        g.add(box((1.16, 0.018, 0.095), 0.002, P, np.ones(3) * q.uniform(0.75, 1.0), k=0.9, turn=True, at=(0, -0.033, z), shift=(0, q.random())))
    return g


def corrugated(tint=(1, 1, 1), l=1.8, w=0.86, seed=9):
    q = np.random.default_rng(seed); a = 45; U, V = np.meshgrid(np.linspace(-0.5, 0.5, a), np.linspace(-0.5, 0.5, 6), indexing='ij'); H = 0.017 * np.cos(U * 2 * math.pi * 11) + 0.10 * V ** 2 * q.uniform(-1, 1) * 2 + 0.05 * np.sin(U * 4 + 1) * np.sin(V * 5); return sheet(np.stack([U * w, H, V * l], 2)[::-1], PG['rust'], tint, k=0.8, both=True)


def pipe(): return tube([(0, 0, -0.7), (0, 0, 0.42), (0.02, 0.02, 0.52), (0.09, 0.09, 0.60), (0.20, 0.20, 0.62), (0.36, 0.36, 0.62)], 0.055, 12, PG['rust'], (0.9, 0.85, 0.8), caps=False).add(tube([(0, 0, 0.42), (0.02, 0.02, 0.52), (0.09, 0.09, 0.60), (0.20, 0.20, 0.62)][::-1], 0.048, 12, PG['rust'], (0.25, 0.2, 0.2), caps=False)).add(lathe([(0.048, -0.02), (0.09, -0.02), (0.09, 0.02), (0.048, 0.02)], 14, PG['rust'], (0.8, 0.7, 0.6)), mat((0, 0, -0.68), 0, 90))


def roll(used=False): g = lathe([(0.02, -0.05), (0.055, -0.05), (0.055, 0.05), (0.02, 0.05), (0.02, -0.05)], 20, PG['cloth'], (1.15, 1.15, 1.13), k=2); U, V = np.meshgrid(np.linspace(0, 1, 9), [-0.05, 0.05], indexing='ij'); g.add(sheet(np.stack([0.055 + 0.42 * U, V * 1.0, 0.03 * np.sin(U * 9)], 2) @ np.array([[1.0, 0, 0], [0, 1, 0], [0, 0, 1]]), PG['cloth'], (1.15, 1.15, 1.13), k=2, both=True)); return g


def soda(tint=(0.9, 0.2, 0.15)): return lathe([(0, -0.058), (0.024, -0.058), (0.033, -0.048), (0.033, 0.044), (0.026, 0.058), (0.024, 0.055), (0, 0.054)], 14, PG['label'], tint, 0.7, around=1, k=4.3)


def bottle(tint=(0.10, 0.34, 0.14)): return lathe([(0, -0.13), (0.034, -0.13), (0.037, -0.122), (0.037, 0.03), (0.030, 0.06), (0.014, 0.085), (0.013, 0.13), (0, 0.13)], 14, PG['plastic'], tint, 0.25, k=1)


def fishbone():
    """What the cats left."""
    P = PG['china']; t = (1.05, 1.02, 0.92); s = np.linspace(0, 1, 12); sp = np.stack([-0.13 + 0.27 * s, 0.018 * np.sin(s * 3.1), 0 * s], 1); g = tube(sp, 0.007, 6, P, t)
    for i in range(2, 11):
        x, y, _ = sp[i]; l = 0.062 * math.sin((i + 1) / 12 * math.pi) + 0.012
        for z in (-1, 1): g.add(tube([(x, y, 0), (x - 0.012, y + 0.004, z * l * 0.6), (x - 0.03, y, z * l)], [0.005, 0.004, 0.0015], 5, P, t))
    q = box((0.075, 0.02, 0.07), 0.009, P, t, at=(0.17, 0, 0)); q.p[:, 2] *= np.clip(1.25 - (q.p[:, 0] - 0.13) * 11, 0.2, 1.2); g.add(q); g.add(lathe([(0, 0), (0.010, 0), (0.007, 0.012), (0, 0.013)], 8, PG['plastic'], BLACK), mat((0.165, 0.008, 0)))
    for z in (-1, 1): g.add(tube([(-0.13, 0, 0), (-0.17, 0, z * 0.03), (-0.20, 0, z * 0.055)], [0.007, 0.009, 0.002], 6, P, t))
    return g


def cone(): g = box((0.36, 0.035, 0.36), 0.012, PG['plastic'], (0.95, 0.28, 0.05), at=(0, 0.018, 0)); g.add(lathe([(0.135, 0.034), (0.115, 0.14)], 20, PG['plastic'], (0.95, 0.28, 0.05))); g.add(lathe([(0.115, 0.14), (0.085, 0.30)], 20, PG['plastic'], (0.95, 0.95, 0.93))); g.add(lathe([(0.085, 0.30), (0.038, 0.54), (0.03, 0.555), (0, 0.555)], 20, PG['plastic'], (0.95, 0.28, 0.05))); return g


def bike(tint=(0.75, 0.15, 0.12)):
    P, T = PG['rust'], PG['tin']; g = Geo(); r = 0.32
    def wheel(z, bent):
        a = np.linspace(0, 2 * math.pi, 29); rim = np.stack([0.03 * bent * np.sin(2 * a), r + r * np.sin(a), z + r * np.cos(a)], 1); g.add(tube(rim, 0.017, 6, PG['plastic'], BLACK, 1.1, closed=True)); g.add(tube(rim * [1, 1, 1] + np.stack([0 * a, -0.022 * np.sin(a), -0.022 * np.cos(a)], 1), 0.009, 5, T, (0.8, 0.8, 0.8), closed=True)); hub = np.array([0, r, z])
        for i in range(12): b = i * math.pi / 6; e = np.array([0.03 * bent * math.sin(2 * b), r + (r - 0.03) * math.sin(b), z + (r - 0.03) * math.cos(b)]); g.add(tube([hub + [0.02 * (-1) ** i, 0, 0], e], 0.0022, 3, T, (0.8, 0.8, 0.8), caps=False))
        g.add(tube([hub - [0.035, 0, 0], hub + [0.035, 0, 0]], 0.016, 8, T))
    wheel(-0.5, 0.3); wheel(0.52, 1.0); bb = (0, 0.29, -0.06); st = (0, 0.74, -0.24); hd = (0, 0.74, 0.32); hb = (0, 0.62, 0.36)
    for a, b in ((bb, st), (st, hd), (bb, hb), (hb, hd)): g.add(tube([a, b], 0.017, 8, P, tint))
    for s in (-1, 1): g.add(tube([(s * 0.03, r, -0.5), (s * 0.02, 0.30, -0.08)], 0.009, 6, P, tint)); g.add(tube([(s * 0.03, r, -0.5), (s * 0.02, 0.70, -0.23)], 0.009, 6, P, tint)); g.add(tube([(s * 0.04, r, 0.52), (s * 0.035, 0.56, 0.42), (0, 0.62, 0.36)], 0.011, 6, P, tint))
    g.add(tube([st, (0, 0.88, -0.29)], 0.012, 6, T)); q = box((0.13, 0.05, 0.25), 0.02, PG['plastic'], (0.08, 0.07, 0.07), at=(0, 0.90, -0.29)); q.p[:, 0] *= np.where(q.p[:, 2] > -0.27, 0.45, 1); g.add(q); g.add(tube([hd, (0, 0.90, 0.28)], 0.012, 6, T)); g.add(tube([(-0.27, 0.95, 0.14), (-0.25, 0.93, 0.27), (0, 0.90, 0.29), (0.25, 0.93, 0.27), (0.27, 0.95, 0.14)], 0.011, 7, T)); g.add(lathe([(0.02, -0.004), (0.085, -0.004), (0.085, 0.004), (0.02, 0.004)], 20, T, (0.5, 0.45, 0.4)), mat((0.04, 0.29, -0.06), 0, 0, 90))
    for s in (-1, 1): g.add(tube([(s * 0.045, 0.29, -0.06), (s * 0.06, 0.29 + s * 0.12, -0.06 + s * 0.10)], 0.010, 6, T)); g.add(box((0.09, 0.02, 0.06), 0.005, PG['plastic'], BLACK, at=(s * 0.11, 0.29 + s * 0.12, -0.06 + s * 0.10)))
    return g


def cart():
    """A long way from the supermarket."""
    T = PG['tin']; g = Geo(); t = (0.85, 0.86, 0.88); lo = lambda x, z: (x * 0.23, 0.52, -0.30 + z * 0.62); hi = lambda x, z: (x * 0.29, 0.98 - 0.02 * z, -0.42 + z * 0.92); c = [(-1, 0), (1, 0), (1, 1), (-1, 1)]
    for i in range(4): a, b = c[i], c[(i + 1) % 4]; g.add(tube([hi(*a), hi(*b)], 0.010, 6, T, t)); g.add(tube([lo(*a), lo(*b)], 0.006, 5, T, t)); g.add(tube([lo(*a), hi(*a)], 0.006, 5, T, t))
    for i in range(4):
        a, b = np.array(c[i], float), np.array(c[(i + 1) % 4], float); n = 11 if i % 2 else 7
        for j in range(1, n): q = a + (b - a) * j / n; g.add(tube([lo(*q), hi(*q)], 0.0028, 3, T, t, caps=False))
        for j in (0.25, 0.5, 0.75): g.add(tube([np.array(lo(*a)) * (1 - j) + np.array(hi(*a)) * j, np.array(lo(*b)) * (1 - j) + np.array(hi(*b)) * j], 0.0035, 3, T, t, caps=False))
    for j in np.linspace(0.1, 0.9, 7): g.add(tube([lo(-1, j), lo(1, j)], 0.0028, 3, T, t, caps=False))
    for x in (-1, 1): g.add(tube([(x * 0.27, 1.0, -0.46), (x * 0.26, 0.55, -0.36), (x * 0.25, 0.18, -0.42), (x * 0.23, 0.13, -0.36), (x * 0.20, 0.13, 0.38)], 0.012, 6, T, t))
    g.add(tube([(-0.29, 1.02, -0.50), (0.29, 1.02, -0.50)], 0.017, 8, PG['plastic'], (0.80, 0.12, 0.10)))
    for x in (-1, 1):
        for z in (-0.36, 0.36): g.add(lathe([(0, -0.014), (0.055, -0.014), (0.06, 0), (0.055, 0.014), (0, 0.014)], 14, PG['plastic'], (0.15, 0.15, 0.16)), mat((x * 0.21, 0.06, z), 0, 0, 90)); g.add(box((0.045, 0.06, 0.03), 0.004, T, t, at=(x * 0.21, 0.10, z)))
    return g


def teddy():
    C = PG['cloth']; b = (0.55, 0.34, 0.16); l = (0.86, 0.70, 0.48); g = ball(0.13, C, b, k=3, squash=1.15, at=(0, 0.15, 0)); g.add(ball(0.088, C, l, k=3, squash=1.2, rings=8, sides=12, at=(0, 0.145, 0.055))); g.add(ball(0.105, C, b, k=3, at=(0, 0.345, 0.01), squash=0.92)); g.add(ball(0.045, C, l, k=3, rings=8, sides=12, squash=0.8, at=(0, 0.32, 0.095))); g.add(ball(0.016, PG['plastic'], BLACK, 0.4, rings=6, sides=10, at=(0, 0.335, 0.137)))
    for s in (-1, 1): g.add(ball(0.042, C, b, k=3, rings=8, sides=12, at=(s * 0.08, 0.425, 0.0))); g.add(ball(0.027, C, l, k=3, rings=6, sides=10, at=(s * 0.08, 0.425, 0.024))); g.add(tube([(s * 0.10, 0.23, 0.02), (s * 0.17, 0.17, 0.06), (s * 0.20, 0.10, 0.10)], [0.045, 0.043, 0.036], 10, C, b, k=3)); g.add(tube([(s * 0.07, 0.06, 0.04), (s * 0.10, 0.045, 0.14), (s * 0.11, 0.05, 0.20)], [0.055, 0.05, 0.046], 10, C, b, k=3))
    g.add(ball(0.013, PG['plastic'], BLACK, 0.3, rings=6, sides=8, at=(-0.036, 0.365, 0.098))); g.add(lathe([(0, 0), (0.017, 0), (0.017, 0.005), (0, 0.006)], 10, PG['plastic'], (0.85, 0.2, 0.15), 0.5), mat((0.036, 0.365, 0.099), 0, 90)); return g


THESE = {
    'fridge': (fridge(), 1100), 'fridge_mint': (fridge(tint=MINT, seed=1), 1100), 'fridge_open': (fridge(True, CREAM, 2), 2600), 'washer': (washer(), 1300), 'toilet': (toilet(), 1900), 'toilet_pink': (toilet((0.95, 0.66, 0.68), lid=False), 1500), 'bathtub': (tub(), 1500), 'mattress': (mattress(), 700), 'wheelie_green': (bin_(), 1200), 'wheelie_blue': (bin_((0.08, 0.22, 0.52), True), 1200), 'wheelie_brown': (bin_((0.30, 0.17, 0.08)), 1200), 'pizza': (pizza_box(), 220), 'pizza_shut': (pizza_box(False), 160), 'flat_a': (flat_box(3), 190), 'flat_b': (flat_box(11), 190),
    'news_a': (paper(4), 190), 'news_b': (paper(12), 190), 'flyer': (paper(17, 'label', 0.10, 0.28, (1, 0.8, 0.7), 0.02), 120), 'wrapper': (paper(23, 'foil', 0.12, 0.20, (0.95, 0.75, 0.25), 0.025), 120), 'carrier_a': (carrier(5), 330), 'carrier_b': (carrier(7, (0.30, 0.55, 0.85)), 330), 'carrier_c': (carrier(9, (0.92, 0.45, 0.40)), 330), 'plank_a': (plank(), 44), 'plank_b': (plank(1.3, 0.20, 16), 44), 'pallet': (pallet(), 700), 'corrugated': (corrugated(), 880), 'pipe': (pipe(), 260), 'roll': (roll(), 200), 'soda_a': (soda(), 150), 'soda_b': (soda((0.2, 0.5, 0.9)), 150), 'soda_c': (soda((0.95, 0.8, 0.2)), 150), 'bottle_a': (bottle(), 160), 'bottle_b': (bottle((0.36, 0.17, 0.05)), 160), 'fishbone': (fishbone(), 500), 'cone': (cone(), 260), 'bike': (bike(), 2200), 'bike_blue': (bike((0.12, 0.30, 0.62)), 2200), 'cart': (cart(), 1500), 'teddy': (teddy(), 1300), 'swirl': (swirl(), 1500), 'log': (log(), 330),
}
if __name__ == '__main__':
    import json
    for n, (g, near) in THESE.items():
        lo, hi = g.box(); g.p -= (lo + hi) / 2; a, b, c = g.t.T; fn = np.cross(g.p[b] - g.p[a], g.p[c] - g.p[a]); bad = ((fn * (g.n[a] + g.n[b] + g.n[c])).sum(1) < -1e-10).sum(); full = g.tris()
        if near >= full * 0.9: save(os.path.join(ITEMS, n + '_0.npz'), g); got = [full] + [0, 0]; mids = [plainer(g, max(full * f, m)) for f, m in ((0.2, 36), (0.045, 14))]
        else: q = plainer(g, near); save(os.path.join(ITEMS, n + '_0.npz'), q); got = [q.tris(), 0, 0]; mids = [plainer(g, max(near * f, m)) for f, m in ((0.2, 36), (0.045, 14))]
        for i, q in enumerate(mids): save(os.path.join(ITEMS, '%s_%d.npz' % (n, i + 1)), q); got[i + 1] = q.tris()
        json.dump({'model': None, 'size': [round(float(x), 3) for x in hi - lo], 'tris': got}, open(os.path.join(ITEMS, n + '.json'), 'w')); print('OWN %-13s %6d -> %s  %.2f x %.2f x %.2f%s' % (n, full, got, *(hi - lo), '   TURNED INSIDE OUT: %d' % bad if bad else ''))
