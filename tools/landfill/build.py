"""Puts big things together: walls, beams, pipes, and with each of them what one bumps into. A Model goes out as one mesh in three grades plus a list of solid shapes."""
import json, math, os
import numpy as np
from kit import *
from items import plainer
from works_book import P

SOLIDS = os.path.join(BUILD, 'solids')
os.makedirs(SOLIDS, exist_ok=True)
GREEN, OLIVE, BROWN, YELLOW, ORANGE, RED, BLUE, TEAL, CREAM, WHITE, GREY, DARK, BLACK = (0.16, 0.36, 0.17), (0.30, 0.36, 0.12), (0.33, 0.185, 0.075), (0.92, 0.62, 0.05), (0.90, 0.33, 0.05), (0.62, 0.09, 0.06), (0.10, 0.24, 0.48), (0.10, 0.42, 0.42), (0.88, 0.80, 0.62), (0.92, 0.92, 0.90), (0.55, 0.56, 0.57), (0.20, 0.21, 0.22), (0.05, 0.05, 0.055)


class Model:
    def __init__(m, name): m.name = name; m.g = Geo(); m.solids = []; m.M = np.eye(4)

    def add(m, g, M=None, tint=None): m.g.add(g, m.M @ (np.eye(4) if M is None else M), tint); return m

    def box(m, size, at, page='concrete', tint=(1, 1, 1), yaw=0, pitch=0, roll=0, solid=False, soft=0.015, k=0.5, cut=0.0, gloss=1.0, skip=(), turn=False, shift=None):
        """at: its middle."""
        off = shift if shift is not None else (at[0] * 0.31 + at[2] * 0.17, at[1] * 0.0); m.add(box(size, soft, P[page], tint, gloss, k, cut, skip=skip, turn=turn, shift=off), mat(at, yaw, pitch, roll))
        if solid: m.wall(size, at, yaw, pitch, roll)
        return m

    def tube(m, path, r, page='paint', tint=(1, 1, 1), sides=12, solid=False, gloss=1.0, k=0.5, caps=True):
        m.add(tube(path, r, sides, P[page], tint, gloss, k, caps))
        if solid:
            q = np.array(path, float); w = float(np.max(r))
            for a, b in zip(q[:-1], q[1:]):
                l = np.linalg.norm(b - a)
                if l > 0.05: m.solids.append(['pole', *[round(float(v), 3) for v in m.at((a + b) / 2)], *[round(float(v), 4) for v in m.M[:3, :3] @ ((b - a) / l)], round(float(l), 3), round(w, 3)])
        return m

    def lathe(m, profile, at=(0, 0, 0), page='concrete', tint=(1, 1, 1), sides=32, solid=False, gloss=1.0, k=0.5, yaw=0, pitch=0, roll=0, arc=360.0, sharp=35.0, start=0.0):
        g = lathe(profile, sides, P[page], tint, gloss, k, sharp, arc=arc, start=start); T = mat(at, yaw, pitch, roll); m.add(g, T)
        if solid: m.mesh(g.moved(T))
        return m

    def at(m, p): return m.M[:3, :3] @ np.array(p, float) + m.M[:3, 3]

    def wall(m, size, at, yaw=0, pitch=0, roll=0):
        """Something solid and square, seen or not."""
        T = m.M @ mat(at, yaw, pitch, roll); m.solids.append(['box', *[round(float(v), 4) for v in T[:3, :3].T.ravel()], *[round(float(v), 3) for v in T[:3, 3]], *[round(float(v), 3) for v in size]])

    def drum(m, at, r, h):
        """An upright cylinder about its middle."""
        m.solids.append(['pole', *[round(float(v), 3) for v in m.at(at)], *[round(float(v), 4) for v in m.M[:3, :3] @ np.array([0, 1.0, 0])], round(float(h), 3), round(float(r), 3)])

    def mesh(m, g):
        """Solid just as it looks."""
        g = g.moved(m.M); key = np.round(g.p * 500).astype(int); u, first, back = np.unique(key, axis=0, return_index=True, return_inverse=True); t = back.ravel()[g.t]; t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]; m.solids.append(['mesh', [round(float(v), 3) for v in g.p[first].ravel()], [int(v) for v in t[:, ::-1].ravel()]])

    def railing(m, path, high=1.05, post=1.6, tint=YELLOW, page='paint', solid=True, mid=True, r=0.024):
        """A handrail along a line, with posts; one cannot fall through it."""
        q = np.array(path, float); up = np.array([0, high, 0]); m.tube(q + up, r, page, tint, 8)
        if mid: m.tube(q + up * 0.52, r * 0.75, page, tint, 6)
        L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]); n = max(int(round(L[-1] / post)), 1)
        for s in np.linspace(0, L[-1], n + 1): c = np.array([np.interp(s, L, q[:, i]) for i in range(3)]); m.tube([c, c + up], r, page, tint, 6); m.box((0.10, 0.012, 0.10), c + [0, 0.006, 0], page, tint, soft=0.003)
        for a, b in zip(q[:-1], q[1:]):
            d = b - a; l = np.linalg.norm(d); f = np.hypot(d[0], d[2])
            if solid and f > 0.05: m.wall((0.07, high + 0.05, l), (a + b) / 2 + up / 2, math.degrees(math.atan2(d[0], d[2])), -math.degrees(math.atan2(d[1], f)))
        return m

    def stairs(m, foot, yaw, wide, rise, run, steps, page='grate', tint=(1, 1, 1), rail=True, side='paint', rtint=YELLOW):
        """Goes up from `foot` in the direction yaw; solid as a ramp, so that feet do not stumble."""
        old = m.M; m.M = old @ mat(foot, yaw); h = rise / steps; d = run / steps; slope = math.degrees(math.atan2(rise, run)); l = math.hypot(rise, run)
        for i in range(steps): m.box((wide, 0.035, d * 1.08), (0, h * (i + 1) - 0.018, d * (i + 0.5)), page, tint, soft=0.004)
        for x in (-1, 1): m.box((0.05, 0.20, l), (x * (wide / 2 + 0.02), rise / 2 - 0.02, run / 2), side, rtint, pitch=-slope, soft=0.006)
        m.wall((wide, 0.10, l + 0.1), (0, rise / 2 - 0.055 * math.cos(math.radians(slope)) + h * 0.45, run / 2 - d * 0.4), 0, -slope)
        if rail:
            for x in (-1, 1): m.railing([(x * (wide / 2 + 0.03), 0, 0), (x * (wide / 2 + 0.03), rise, run)], 1.0, 1.4, rtint)
        m.M = old; return m

    def pipe(m, path, r, tint=GREEN, page='paint', sides=18, flange=0.0, bend=None, solid=True, gloss=0.8):
        """A fat cartoon pipe: corners rounded, a flange every so many metres."""
        q = np.array(path, float); b = bend if bend is not None else r * 1.9; out = [q[0]]
        for i in range(1, len(q) - 1):
            u = q[i - 1] - q[i]; v = q[i + 1] - q[i]; lu, lv = np.linalg.norm(u), np.linalg.norm(v); w = min(b, lu * 0.48, lv * 0.48); s, e = q[i] + u / lu * w, q[i] + v / lv * w; out += [(1 - t) ** 2 * s + 2 * t * (1 - t) * q[i] + t * t * e for t in np.linspace(0, 1, 7)]
        out.append(q[-1]); m.tube(out, r, page, tint, sides, gloss=gloss, k=0.5)
        if solid:
            for a, c in zip(q[:-1], q[1:]):
                l = np.linalg.norm(c - a); m.solids.append(['pole', *[round(float(v), 3) for v in m.at((a + c) / 2)], *[round(float(v), 4) for v in m.M[:3, :3] @ ((c - a) / l)], round(float(l), 3), round(float(r), 3)])
        for a, c in zip(q[:-1], q[1:]):
            l = np.linalg.norm(c - a); d = (c - a) / l; n = max(int(l / flange), 1) if flange else 0
            for i in range(n):
                s = l * (i + 0.5) / n
                if s < b * 0.8 or s > l - b * 0.8: continue
                o = a + d * s
                for off in (-0.045, 0.045): m.tube([o + d * (off - 0.035), o + d * (off + 0.035)], r * 1.22, page, np.array(tint) * 0.82, sides, gloss=gloss)
                x = np.cross(d, [0, 1, 0]) if abs(d[1]) < 0.9 else np.array([1.0, 0, 0]); x /= np.linalg.norm(x); y = np.cross(d, x)
                for j in range(8): c1 = o + (x * math.cos(j * math.pi / 4 + 0.39) + y * math.sin(j * math.pi / 4 + 0.39)) * r * 1.12; m.tube([c1 - d * 0.10, c1 + d * 0.10], 0.018 + r * 0.02, 'plate', GREY, 6)
        return m

    def beam(m, a, b, high=0.24, wide=0.18, page='paint', tint=GREEN, web=0.03, solid=False, roll=0.0):
        """An I-beam from a to b."""
        a, b = np.array(a, float), np.array(b, float); d = b - a; l = np.linalg.norm(d); f = math.hypot(d[0], d[2]); T = mat((a + b) / 2, math.degrees(math.atan2(d[0], d[2])), -math.degrees(math.atan2(d[1], f)), roll)
        for s in (-1, 1): m.add(box((wide, web, l), 0.006, P[page], tint, 1.0, 0.5, shift=(a[0] * 0.3, 0.2)), T @ mat((0, s * (high - web) / 2, 0)))
        m.add(box((web * 0.8, high - web * 2, l), 0.0, P[page], np.array(tint) * 0.92, 1.0, 0.5, skip=('+y', '-y')), T)
        if solid: q = T; m.solids.append(['box', *[round(float(v), 4) for v in (m.M @ q)[:3, :3].T.ravel()], *[round(float(v), 3) for v in (m.M @ q)[:3, 3]], round(wide, 3), round(high, 3), round(float(l), 3)])
        return m

    def text(m, *a, **k): return m

    def out(m, floor=0.0, reach=2.2, rays=22, share=(0.34, 0.10), errors=None, power=1.1):
        g = m.g; g.bake(rays, reach, power, floor=floor); size = float(np.ptp(g.p, axis=0).max()); L = [g]
        from mathutils.kdtree import KDTree
        t = KDTree(len(g.p)); [t.insert(tuple(p), i) for i, p in enumerate(g.p)]; t.balance()
        for s in share: q = plainer(g, max(int(g.tris() * s), 60), 40); q.ao = np.array([g.ao[t.find(tuple(p))[1]] for p in q.p]); L.append(q)
        e = errors or (0.03, 0.11); write(m.name, L, [0, *e]); json.dump(m.solids, open(os.path.join(SOLIDS, m.name + '.json'), 'w'), separators=(',', ':')); print('MODEL %-14s %6d triangles, %s; %d solids; %.1f x %.1f x %.1f' % (m.name, g.tris(), [q.tris() for q in L[1:]], len(m.solids), *np.ptp(g.p, axis=0)), flush=True)
