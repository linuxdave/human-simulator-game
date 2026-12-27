"""The great pipes that join the tanks of the works, in green and brown, and what they lie on. In the place where they stand: the origin is OX, 0, OZ of the world.
Blender -b --factory-startup -P tools/landfill/works_pipes.py"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build import *

O = (-480.0, 3.3, -160.0)
w = lambda *p: [(x - O[0], y, z - O[2]) for x, y, z in p]          # world x and z, height over the yard


def pipes():
    m = Model('pipes'); br = np.array(BROWN) * 1.2
    m.pipe(w((-446.0, 1.0, -216.6), (-506.0, 1.0, -216.6), (-506.0, 1.0, -209.8)), 0.46, GREEN, flange=3.2, sides=22); m.pipe(w((-470.0, 1.0, -216.6), (-470.0, 1.0, -209.8)), 0.46, GREEN, flange=2.4, sides=22)
    m.pipe(w((-434.6, 2.4, -174.0), (-434.6, 4.35, -174.0), (-452.5, 4.35, -174.0), (-452.5, 4.35, -157.0), (-470.0, 4.35, -157.0)), 0.55, br, flange=3.6, sides=24, bend=1.3)
    m.pipe(w((-484.8, 0.62, -190.5), (-489.0, 0.62, -190.5), (-489.0, 0.62, -170.5), (-494.6, 0.62, -170.5)), 0.42, br, flange=2.6, sides=22)
    m.pipe(w((-506.0, 0.62, -146.4), (-506.0, 0.62, -137.0), (-514.0, 0.62, -137.0), (-514.0, 0.62, -125.4)), 0.42, br, flange=2.6, sides=22)
    m.pipe(w((-463.5, 0.4, -138.4), (-463.5, 4.35, -138.4), (-474.0, 4.35, -131.4), (-474.0, 4.35, -118.0), (-481.0, 4.35, -118.0), (-481.0, 0.6, -118.0)), 0.50, GREEN, flange=3.4, sides=24, bend=1.2)
    m.pipe(w((-520.4, 0.62, -160.0), (-533.0, 0.62, -160.0), (-533.0, 0.62, -140.0), (-550.0, 0.62, -140.0), (-552.0, -0.6, -140.0)), 0.62, br, flange=3.8, sides=24, bend=1.6)
    for (x, z), t, yaw in (((-489.0, -180.5), RED, 90), ((-533.0, -150.0), RED, 90), ((-488.0, -216.6), YELLOW, 0)): m.lathe([(0.30, 0), (0.24, 0.28), (0.10, 0.34), (0.10, 0.62), (0, 0.62)], (x - O[0], 1.0 if z < -210 else 0.75, z - O[2]), 'paint', DARK, 16)
    for p in ((-452.5, -165.5), (-463.0, -157.0), (-444.0, -174.0), (-474.0, -124.5), (-468.6, -135.0)):
        yaw = 90 if p in ((-463.0, -157.0), (-444.0, -174.0)) else 0
        if p == (-468.6, -135.0): yaw = 56
        old = m.M; m.M = mat((p[0] - O[0], 0, p[1] - O[2]), yaw)
        for x in (-0.95, 0.95): m.beam((x, 0, 0), (x * 0.72, 3.72, 0), 0.16, 0.16, 'worn', TEAL, 0.018, True); m.box((0.5, 0.25, 0.5), (x, 0.05, 0), 'boards', soft=0.03)
        m.beam((-0.95, 3.74, 0), (0.95, 3.74, 0), 0.16, 0.2, 'worn', TEAL, 0.018); m.tube([(-0.85, 0.9, 0), (0.72, 3.4, 0)], 0.03, 'worn', TEAL, 7); m.tube([(0.85, 0.9, 0), (-0.72, 3.4, 0)], 0.03, 'worn', TEAL, 7); m.M = old
    for z in (-216.6,):
        for x in (-450, -458, -480, -490, -500): m.box((0.5, 0.62, 1.2), (x - O[0], 0.24, z - O[2]), 'boards', soft=0.03)
    return m


if __name__ == '__main__': pipes().out()
