"""What one can pick up, wear, sit in or be rinsed by: poops of three sizes, two hats, the golden plunger on its stand, the loos, the shower and the beds where the finished article dries.
Blender -b --factory-startup -P tools/landfill/works_props.py [-- name ...]"""
import math, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build import *
from own import swirl
from works_plant import poop

GOLD = (1.0, 0.70, 0.16)


def dookie(): return poop(Model('dookie'), (0, 0, 0), 0.62, solid=False, seed=4)
def dookie_big(): return poop(Model('dookie_big'), (0, 0, 0), 1.45, solid=False, seed=7)
def nugget(): return poop(Model('nugget'), (0, 0, 0), 0.30, solid=False, seed=9)
def hat_dookie(): return poop(Model('hat_dookie'), (0, 0, 0), 0.34, crown=True, solid=False, seed=2)


def plunge(m, M, cup, stick, page='paint', gloss=0.6, metal=False):
    """Cup down, stick up; its rim is at the origin."""
    m.add(lathe([(0.0, 0.135), (0.05, 0.135), (0.075, 0.115), (0.13, 0.085), (0.158, 0.03), (0.165, 0.0), (0.150, 0.0), (0.140, 0.03), (0.115, 0.07), (0.0, 0.10)][::-1], 28, P['plate'] if metal else P['plain'], cup, gloss), M)
    m.add(lathe([(0.0, 0.86), (0.018, 0.86), (0.030, 0.84), (0.032, 0.80), (0.022, 0.78), (0.021, 0.17), (0.036, 0.15), (0.040, 0.125), (0.0, 0.125)][::-1], 16, P['plate'] if metal else P['planks'], stick, 0.5 if metal else 0.8, k=1.4), M)


def plunger_gold(): m = Model('plunger_gold'); plunge(m, np.eye(4), GOLD, GOLD, gloss=0.35, metal=True); return m
def hat_plunger(): m = Model('hat_plunger'); plunge(m, mat(k=0.86), (0.75, 0.10, 0.06), (0.95, 0.80, 0.55)); return m


def stand():
    """Under every golden plunger. The two sockets on its front get a little lamp each: blue when one has been here, orange for the other."""
    m = Model('stand'); m.lathe([(0, 0), (0.42, 0), (0.42, 0.10), (0.36, 0.14), (0.27, 0.17), (0.25, 0.52), (0.33, 0.58), (0.35, 0.66), (0.33, 0.70), (0, 0.70)], page='tiles', tint=(0.95, 0.98, 0.95), sides=28, k=1.6); m.drum((0, 0.35, 0), 0.32, 0.70)
    m.lathe([(0.355, 0.60), (0.375, 0.62), (0.375, 0.655), (0.355, 0.67)], page='plate', tint=GOLD, sides=28, gloss=0.35)
    for x in (-0.12, 0.12): m.lathe([(0.075, -0.03), (0.075, 0.03), (0.055, 0.035), (0.052, 0.02), (0, 0.02)], (x, 0.36, math.sqrt(0.262 ** 2 - x * x)), 'plate', GREY, 14, pitch=90)
    return m


def loo():
    """A portable one. Origin: ground, its middle; the door is on +z (and a model of its own)."""
    m = Model('loo'); w, h, t = 1.16, 2.18, 0.06; blue = np.array((0.10, 0.36, 0.62)); m.box((w + 0.10, 0.16, w + 0.10), (0, 0.08, 0), 'paint', DARK, soft=0.02, solid=True)
    for x in (-1, 1): m.box((t, h, w), (x * (w - t) / 2, 0.16 + h / 2, 0), 'plain', blue, soft=0.012, gloss=1.2, k=0.8, solid=True)
    m.box((w, h, t), (0, 0.16 + h / 2, -(w - t) / 2), 'plain', blue, soft=0.012, gloss=1.2, solid=True); m.box((w, 0.16, t), (0, 0.16 + h - 0.08, (w - t) / 2), 'plain', blue, soft=0.012, solid=True)
    for x in (-1, 1): m.box((0.13, h, t), (x * (w / 2 - 0.065), 0.16 + h / 2, (w - t) / 2), 'plain', blue, soft=0.012, solid=True)
    for x in (-1, 1):
        for z in np.linspace(-0.38, 0.38, 4): m.box((0.02, h - 0.5, 0.09), (x * (w / 2 + 0.006), 0.16 + h / 2 - 0.05, z), 'plain', blue * 0.9, soft=0.008)
        for y in (2.02, 2.10): m.box((0.03, 0.03, 0.7), (x * (w / 2 + 0.004), y, 0), 'plain', DARK, soft=0.004)
    # a white roof that lets the light in, and a chimney for what else wants out
    m.lathe([(0.0, 0.30), (0.30, 0.28), (0.74, 0.12), (0.86, 0.04), (0.86, -0.02), (0, -0.02)][::-1], (0, 0.16 + h, 0), 'plain', (0.92, 0.94, 0.92), 4, start=45.0, sharp=20); m.tube([(-0.42, 0.4, -0.66), (-0.42, 2.95, -0.66)], 0.055, 'plain', (0.86, 0.88, 0.86), 12); m.lathe([(0.10, 0), (0.10, 0.03), (0, 0.10)], (-0.42, 2.98, -0.66), 'plain', DARK, 12)
    # what is inside
    m.box((w - 0.14, 0.44, 0.44), (0, 0.38, -0.32), 'plain', (0.86, 0.87, 0.84), soft=0.03); m.lathe([(0.15, 0.0), (0.21, 0.0), (0.215, 0.03), (0.15, 0.035)], (0, 0.60, -0.30), 'plain', DARK, 22); m.lathe([(0, 0.004), (0.15, 0.004)][::-1], (0, 0.60, -0.30), 'sludge', (1, 1, 1), 18); m.lathe([(0.02, -0.06), (0.055, -0.06), (0.055, 0.06), (0.02, 0.06)], (0.44, 0.95, -0.15), 'plain', WHITE, 16, roll=90)
    # and where it goes: a short fat pipe out of the back
    m.pipe([(0.0, 0.42, -0.5), (0.0, 0.42, -0.98)], 0.20, BROWN, flange=0.42, sides=18); return m


def loo_door():
    """Its hinge is the origin's upright; it reaches along +x."""
    m = Model('loo_door'); w, h = 0.88, 1.98; m.box((w, h, 0.045), (w / 2, h / 2, 0), 'plain', (0.13, 0.42, 0.70), soft=0.015, gloss=1.1); m.box((w - 0.2, 0.62, 0.02), (w / 2, 0.45, 0.026), 'plain', (0.10, 0.35, 0.60), soft=0.012); m.box((0.16, 0.05, 0.05), (w - 0.12, 1.02, 0.045), 'plate', GREY, soft=0.01); m.box((0.10, 0.10, 0.012), (w - 0.12, 1.14, 0.026), 'plain', (0.15, 0.62, 0.2), soft=0.005)
    for y in (1.72, 1.79, 1.86): m.box((w - 0.24, 0.025, 0.02), (w / 2, y, 0.026), 'plain', DARK, soft=0.004)
    m.lathe([(0, 0), (0.24, 0.0), (0.24, 0.012), (0, 0.014)], (w / 2, 1.38, 0.022), 'plain', WHITE, 28, pitch=90)
    g = swirl(sides=12, step=20); g.page[:] = P['sludge']; g.uv *= 0.5; m.add(g, mat((w / 2, 1.235, 0.03)) @ np.diag([1.15, 1.15, 0.28, 1.0]))
    for x in (-1, 1): m.add(ball(0.024, P['plain'], (1, 1, 1), 0.3, rings=8, sides=12), mat((w / 2 + x * 0.034, 1.405, 0.052))); m.add(ball(0.012, P['plain'], BLACK, 0.3, rings=6, sides=8), mat((w / 2 + x * 0.030, 1.405, 0.074)))
    return m


def shower():
    """The Rinse-O-Matic. Origin: ground, the middle of its plate; the water falls from (0, 2.75, 0)."""
    m = Model('shower'); m.lathe([(1.15, 0), (1.15, 0.05), (1.02, 0.09), (0, 0.09)][::1], page='tiles', tint=(0.85, 0.95, 0.98), sides=36, k=0.8); m.drum((0, 0.03, 0), 1.15, 0.11); m.lathe([(0.0, 0.105), (0.24, 0.105), (0.26, 0.09)][::-1], page='grate', tint=(0.7, 0.7, 0.7), sides=20, k=1.0)
    m.pipe([(0, -0.2, -1.0), (0, 3.25, -1.0), (0, 3.25, 0.0), (0, 3.02, 0.0)], 0.075, (0.30, 0.66, 0.80), flange=1.2, bend=0.3, sides=14); m.lathe([(0.08, 0.26), (0.10, 0.20), (0.40, 0.05), (0.42, 0.0), (0.38, -0.02), (0, -0.02)], (0, 2.78, 0), 'plate', (0.9, 0.93, 0.95), 28)
    m.box((0.34, 0.5, 0.2), (0, 1.15, -0.95), 'paint', YELLOW, soft=0.03); m.lathe([(0.09, 0), (0.09, 0.05), (0, 0.07)], (0, 1.18, -0.85), 'plain', RED, 18, pitch=90)
    for x in (-1, 1): m.tube([(x * 0.62, 0.05, -0.95), (x * 0.62, 2.1, -0.95), (0, 2.1, -1.0)], 0.03, 'plate', GREY, 8)
    return m


def beds():
    """Where the finished article is laid out to dry, in rows, like buns. Origin: ground; 9 by 4.6 metres, long in x."""
    m = Model('beds'); L, D, h = 9.0, 4.6, 0.34; q = np.random.default_rng(12)
    for z in (-1, 1): m.box((L, h, 0.22), (0, h / 2 - 0.03, z * (D / 2 - 0.11)), 'boards', (0.95, 0.94, 0.9), cut=0.8, soft=0.03, solid=True)
    for x in (-1, 0, 1): m.box((0.22, h, D - 0.44), (x * (L / 2 - 0.11), h / 2 - 0.03, 0), 'boards', (0.95, 0.94, 0.9), cut=0.8, soft=0.03, solid=True)
    n, k = 25, 14; X = np.linspace(-L / 2 + 0.2, L / 2 - 0.2, n); Z = np.linspace(-D / 2 + 0.2, D / 2 - 0.2, k); bump = q.normal(0, 0.012, (n, k)); top = np.array([[(x, 0.17 + bump[i, j], z) for j, z in enumerate(Z)] for i, x in enumerate(X)]); g = sheet(top, P['sludge'], (0.95, 0.82, 0.62), k=0.55); 
    if g.n[:, 1].mean() < 0: g.n = -g.n; g.t = g.t[:, ::-1]
    m.add(g); m.wall((L - 0.3, 0.2, D - 0.3), (0, 0.07, 0))
    for i in range(8):
        for j in range(4):
            if q.random() < 0.10: continue
            x = -L / 2 + 0.78 + i * 1.06 + (0.0 if i < 4 else 0.02) + q.normal(0, 0.05); s = q.uniform(1.5, 2.0); g = swirl(seed=i * 5 + j, sides=9, step=14); g.page[:] = P['sludge']; g.uv *= 0.6; m.add(g, mat((x, 0.15, -1.62 + j * 1.08 + q.normal(0, 0.05)), q.uniform(0, 360), k=s), tuple(np.array((1.0, 0.92, 0.80)) * q.uniform(0.85, 1.15)))
    return m


ALL = {f.__name__: f for f in (dookie, dookie_big, nugget, hat_dookie, plunger_gold, hat_plunger, stand, loo, loo_door, shower, beds)}
if __name__ == '__main__':
    for n in (sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else ALL): ALL[n]().out(floor=None if n in ('hat_dookie', 'hat_plunger', 'plunger_gold', 'loo_door') else 0.0)
