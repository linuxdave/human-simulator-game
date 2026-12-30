"""Who they are: Dax, Ciaran, Roland and Otto, made after the four pictures of the family's own game The Binding of Otto. Every number here was found by laying a picture of the model next to the drawing."""
from kit import *
from boy import *
from face import *
from hair import *

SHAPES = ('blink', 'half', 'talk', 'smile', 'oh', 'brow_up', 'brow_down', 'tongue', 'squint')


def cut_line(f, w, soft=0.0007): return ss(w + soft, w - soft, np.abs(f))


class Friend:
    """Everything the four have in common. What is different is said in the classes below."""
    who = 'dax'; skin = dict(base='#ffcb9c', shade='#f0a06c', blush='#f0764a', red='#e4553f', line='#6e2414', lip='#d8694e'); hair = ('#6e3f10', '#b07424', '#dba03a', '#ffe48e'); shine = ((0.34, 0.10, 0.75),); brow_tone = ('#7a4a14', '#b67a2a', '#d09a44'); iris = ('#1c0a04', '#6a3208', '#c87a18'); grows = [(0, 0.150), (180, -0.1)]
    shirt = '#8f8b8e'; shorts = '#b5163c'; pockets = 'jeans'; sock = '#f3f2f6'; tongue_out = False; big = ((0, 0.700, 0.0), 1.12)
    def __init__(s): s.head = Head(**s.head_is()); s.head.ready(); s.head.eyes = s.eyes(); s.head.mouth = Grin(s.head, s.mouth()); s.head.dents = s.dents(); s.pal = {k: ink(v) for k, v in s.skin.items()}; s.wig = Wig(s.head, s.grows, s.seed()); s.shoe = s.shoes(); s.top = Shirt(); s.legs = Shorts(s.pockets)
    def head_is(s): return {}
    def seed(s): return 4
    def eyes(s): return [Eye(s.head, -1), Eye(s.head, 1)]
    def dents(s): return []
    def lines(s): return []			# painted strokes in the face: (points, colour, how strong)
    def extra(s): return []			# pieces only he has
    strand = {}					# how his strands are drawn (hair.strands)
    # -- skin
    def paint_skin(s, l):
        p = s.pal; l.fill(p['base'], 0.50); l.on(0.30 * ss(0.35, -0.75, l.n[:, 1]), p['shade']); l.c *= (1 + 0.035 * noise(l.p, 0.05, 2) + 0.02 * noise(l.p, 0.012, 4))[:, None]; l.on(0.50 * ss(0.10, 0.55, l.fold), p['shade'] * F(0.72)); return l
    def paint_head(s, l):
        p = s.pal; s.paint_skin(l); x, y = l.x, l.y - F(EY); face = ss(0.02, 0.07, l.z); l.on(0.24 * ss(0.55, 0.05, l.n[:, 2]) * face, p['shade'])
        for i in (-1, 1): l.on(0.62 * face * blob(x, y, (i * 0.108, -0.056), (0.046, 0.032)), p['blush']); l.on(0.25 * face * blob(x, y, (i * 0.088, 0.0), (0.066, 0.052)), p['shade'])
        l.on(0.42 * face * blob(x, y, (0, -0.046), (0.024, 0.018)) * ss(0.0, 0.012, l.z - s.head.tip + 0.018), p['blush']); q = s.head.ear_at(l.p); r = np.hypot(q[:, 0] / 0.037, (q[:, 1] - 0.003) / 0.042); ear = (np.abs(x) > 0.165) & (np.hypot(q[:, 0], q[:, 1]) < 0.09); ear = ear & ((l.n * V(1, 1, 1) * np.stack([np.sign(x), np.ones_like(x), np.ones_like(x)], 1)) @ s.head.ear_axes()[:, 2] > -0.15) & (q[:, 2] > -0.016); l.on(ear * 0.85 * ss(1.04, 0.80, r) * ss(0.012, 0.002, q[:, 2]), p['red']); l.on(ear * 0.55 * ss(1.35, 1.0, r) * ss(0.2, -0.3, l.n[:, 2]) * 0, p['shade']); f, _ = stroke(q[:, 0], q[:, 1], [(0.006, 0.030, 0.0030), (0.017, 0.012, 0.004), (0.014, -0.008, 0.0045), (0.000, -0.022, 0.004), (-0.014, -0.025, 0.003)], n=5); l.on(ear * 0.55 * pen(f, 0.002), p['base']); l.on(ear * 0.75 * cut_line(f - 0.0012, 0.0010, 0.0012) * ss(0.012, 0.002, q[:, 2]) * ss(1.05, 0.95, r), p['line']); l.on(ear * 0.8 * blob(q[:, 0], q[:, 1], (-0.018, -0.006), (0.012, 0.014)) * ss(0.006, -0.004, q[:, 2]), p['line'])
        for e in s.head.eyes:
            u, v, w = e.flat(l.p); near = (np.abs(u) < 0.09) & (np.abs(v) < 0.08) & (w > -0.05); f = np.where(near, e.far(u, v), 1.0); low = ss(0.10, -0.25, v / e.half); l.on(near * 0.85 * cut_line(f, 0.0011, 0.0009) * low, p['line']); l.on(near * 0.9 * ss(-0.0004, -0.0024, f), p['line'] * F(0.5)); g, a = stroke(u, v, [(-0.95 * e.half, -0.80 * e.half), (-0.3 * e.half, -0.98 * e.half), (0.45 * e.half, -0.90 * e.half)], n=6, w=0.0006); l.on(near * 0.35 * pen(g, 0.0022) * ss(0, 0.3, a) * ss(1, 0.6, a), p['shade'] * F(0.6))
        f = np.where(face > 0, s.head.mouth.far(x, y), 1.0); f = np.where((np.abs(x) < 0.13) & (np.abs(y + 0.11) < 0.09), f, 1.0); deep = s.head.skull(l.p); inn = np.maximum(ss(0.0006, -0.0010, f) * ss(-0.0015, -0.0045, deep), ss(-0.0030, -0.0062, deep) * (f < 0.022)); l.on(face * 0.35 * np.exp(-(np.maximum(f, 0) / 0.0065) ** 2), p['lip']); l.on(face * 0.90 * ss(0.0022, 0.0006, f), p['line']); l.on(inn, ink('#4a0a18')); l.on(inn * ss(-0.004, -0.014, deep), ink('#1c0308')); l.rough = l.rough * (1 - inn) + inn; l.metal = l.metal * (1 - inn) + F(0.75) * inn; l.open = l.open * (1 - inn * ss(-0.0008, -0.0050, deep))		# the lining: it goes by depth, because the wall at the corners stands exactly on the outline. It takes no light: with any shine at all the sky lies in it, and it looks like a stain on the cheek
        for g, c, k, *w in s.lines(): f, a = stroke(x, y, g, n=6); l.on(face * k * pen(f, w[0] if w else 0.0007), p.get(c) if c in p else ink(c))
        n = np.abs(x); l.on(face * 0.92 * ss(1.15, 0.75, np.hypot((n - 0.0125 * s.head.nose) / 0.0072, (y + 0.0570) / 0.0048)) * ss(0.35, -0.1, l.n[:, 1]), p['line'] * F(0.55)); d = s.wig.over_line(l.p) + F(0.007) * noise(l.p * V(1, 0.35, 1), 0.007, 9); hair = ss(-0.002, 0.010, d) * (~ear) * ss(0.03, 0.0, s.head.skull(l.p)); tone = 0.5 + 0.5 * noise(l.p * V(1, 0.25, 1), 0.004, 3); a, b = ink(s.hair[1]), ink(s.hair[2]); l.c = l.c * (1 - hair[:, None]) + (a * F(0.8) + (b - a) * (0.6 * tone)[:, None]) * hair[:, None]; l.rough = l.rough * (1 - hair) + F(0.6) * hair
    def pores(s, p): return F(0.00007) * noise(p, 0.0028, 6) + F(0.00010) * noise(p, 0.009, 8)
    def cares(s, p):
        x, y, z = p[:, 0], p[:, 1] - F(EY), p[:, 2]; c = np.zeros(len(p), F); face = z > 0.02; m = np.where(face, s.head.mouth.far(x, y), 1.0); c = np.maximum(c, ss(0.045, 0.006, m)); c = np.maximum(c, 0.7 * (np.abs(p[:, 0]) > 0.17) * (np.abs(y + 0.045) < 0.08))
        for e in s.head.eyes: u, v, w = e.flat(p); c = np.maximum(c, np.where((np.abs(u) < 0.09) & (np.abs(v) < 0.08) & (w > -0.06), ss(0.020, 0.004, e.far(u, v)), 0))
        c = np.maximum(c, 0.8 * face * blob(x, y, (0, -0.045), (0.045, 0.030))); return np.where(s.wig.over_line(p) > 0.03, F(0.0), c)
    # -- how the mouth moves
    def lips(s, p, upper, lower, corner=(0.0, 0.0), narrow=1.0, wide=0.030, jaw=0.0, chin=0.060):
        """upper, lower: how far the middle of each lip goes up. corner: how far the corners go (outwards, up). narrow: how wide the mouth stays. jaw: how far the lower jaw goes down with it."""
        m = s.head.mouth; x, y, z = p[:, 0], p[:, 1] - F(EY), p[:, 2]; face = ss(-0.02, 0.06, z); u = (x - m.mid[0]) / m.half[0]; c = np.clip(u, -1, 1); prof = np.sqrt(np.clip(1 - c * c, 0, 1)); f = np.maximum(m.far(x, y), 0); near = np.exp(-(f / F(wide)) ** 2); yu = np.interp(x, s.upper_lip[:, 0], s.upper_lip[:, 1]); yl = np.interp(x, s.lower_lip[:, 0], s.lower_lip[:, 1]); mid = (yu + yl) / 2; k = ss(-1, 1, (y - mid) / np.maximum((yu - yl) * 0.5, 0.004)); r = p.copy(); dy = (upper * k + lower * (1 - k)) * prof * near + corner[1] * np.abs(c) ** 2 * near; dx = (np.sign(u) * corner[0] * np.abs(c) ** 1.5 + (narrow - 1) * (x - m.mid[0])) * near; j = np.exp(-(np.maximum(np.abs(x) - 0.03, 0) / F(0.075)) ** 2) * ss(0.004, -0.030, y - mid) * face; r[:, 1] += (dy * face - jaw * j * (1 - prof * near * 0.0)).astype(F); r[:, 0] += (dx * face).astype(F)
        if narrow < 1: r[:, 2] += (0.010 * (1 - narrow) * near * face).astype(F)
        return r
    def open_edges(s):
        e = s.head.mouth.edge; q = np.vstack([e, e[:1]]); i = int(np.argmin(e[:, 0])); j = int(np.argmax(e[:, 0])); up = [e[(i + k) % len(e)] for k in range((j - i) % len(e) + 1)]; low = [e[(j + k) % len(e)] for k in range((i - j) % len(e) + 1)][::-1]; s.upper_lip = np.array(up); s.lower_lip = np.array(low)
    def face_moves(s):
        """name: (upper, lower, corner, narrow, jaw) for lips(), and what the teeth and the tongue do."""
        return dict(talk=dict(upper=0.002, lower=-0.006, jaw=0.020, narrow=0.94), smile=dict(upper=0.002, lower=0.0, corner=(0.008, 0.010)), oh=dict(upper=0.006, lower=-0.010, jaw=0.012, narrow=0.52), tongue=dict(upper=0.003, lower=-0.008, jaw=0.016))
    def head_shapes(s):
        cheeks = lambda p, k: p + np.stack([np.zeros(len(p)), sum(k * np.exp(-(((p[:, 0] - i * 0.095) / 0.045) ** 2 + ((p[:, 1] - EY + 0.058) / 0.026) ** 2)) for i in (-1, 1)) * ss(0.0, 0.06, p[:, 2]), np.zeros(len(p))], 1).astype(F); m = s.face_moves(); shut = s.rest() or (lambda p: p); r = {k: (lambda p, a=a: s.lips(p, **a)) for k, a in m.items()}; r['smile'] = lambda p: cheeks(s.lips(shut(p), **m['smile']), 0.007); r['squint'] = lambda p: cheeks(shut(p), 0.008); r['blink'] = lambda p: cheeks(shut(p), 0.002); return r
    def lick(s, path, thick=0.0100, lean=0.0, colour=('#f2627c', '#b83652', '#c43e5c', '#ff9fae'), much=0.30, slim=0.66, down=0.006):
        """A tongue that is in the mouth, and comes out for the face called tongue."""
        t = Tongue(path, thick, lean); a, b, c, d = [ink(q) for q in colour]
        def pink(l): _, k = t.way(l.p); l.open = np.maximum(l.open, F(0.6) * ss(0.1, 0.5, k)) * (F(0.30) + F(0.70) * ss(0.52, 0.70, k)); l.fill(a, 0.50); l.on(0.55 * ss(0.5, 0.0, k), b); l.on(0.55 * np.exp(-((l.x - lean * k ** 2) / 0.0028) ** 2) * ss(1.0, 0.7, k) * ss(-0.2, 0.4, l.n[:, 2]), c); l.on(0.35 * ss(0.15, 0.6, l.fold), c); l.on(0.35 * ss(-0.05, -0.4, l.fold), d)
        q = t.path; lo, hi = q.min(0), q.max(0); w = float(hi[2]) + 0.02 + abs(lean); return Piece('tongue', t.form, ((-w, EY + float(lo[0]) - 0.05, 0.03), (w, EY + float(hi[0]) + 0.03, float(hi[1]) + 0.03)), 0.0014, 2000, pink, lambda p: F(0.00022) * noise(p, 0.0022, 4), sheet='face', dense=0.7, rest=lambda p: t.pulled(p, much, slim, down), shapes=dict(tongue=lambda p: p))
    def jaw(s, k):
        """What sits on the lower jaw goes with it."""
        a = s.face_moves().get(k, {}); return lambda p: p + V(0, -a.get('jaw', 0) + a.get('lower', 0) * 0.4, 0)
    # -- the rest of him
    def paint_shirt(s, l): c = ink(s.shirt); l.fill(c, 0.82); l.c *= (1 + 0.05 * noise(l.p, 0.03, 3))[:, None]; l.on(0.30 * ss(0.05, 0.5, l.fold), c * F(0.55)); l.on(0.22 * ss(-0.05, -0.4, l.fold), np.minimum(c * F(1.45) + F(0.02), 1)); l.on(0.55 * s.top.seams(l.p) * (0.5 + 0.5 * np.sign(np.sin((np.arctan2(l.x, l.z) * 0.13 + l.y * 0.2) * 1100))), c * F(0.45)); l.on(0.10 * s.top.collar(l.p), c * F(0.7)); l.on(0.55 * ss(0.0010, 0.0003, np.abs(s.top.throat(l.p) - F(0.0148))) * (l.y > 0.58), c * F(0.4)); s.print_on(l)
    def print_on(s, l): pass
    def paint_shorts(s, l): c = ink(s.shorts); l.fill(c, 0.78); l.c *= (1 + 0.06 * noise(l.p, 0.02, 3))[:, None]; l.on(0.35 * ss(0.05, 0.5, l.fold), c * F(0.5)); l.on(0.25 * ss(-0.05, -0.4, l.fold), np.minimum(c * F(1.6) + F(0.02), 1)); m = s.legs.stitch(l.p); l.on(0.75 * m * ss(-0.2, 0.2, np.sin((l.x + l.y * 0.7 + l.z) * 1700)), s.thread(c)); s.more_on_shorts(l)
    def thread(s, c): return np.minimum(c * F(2.1) + F(0.05), 1)
    def more_on_shorts(s, l): pass
    def paint_sock(s, l): c = ink(s.sock); l.fill(c, 0.88); l.on(0.30 * ss(0.05, 0.5, l.fold), ink('#9a9cb0')); an = np.arctan2(l.x - J['footL'][0], l.z - J['footL'][2]); l.on(0.25 * ss(0.5, 0.0, np.abs(np.sin(an * 17))), ink('#8f91a6'))
    def paint_arm(s, l):
        s.paint_skin(l); q = (l.p - J['handL']) @ HAND / F(FIST); l.on(0.35 * ss(0.02, 0.05, q[:, 2]) * ss(0.0, 0.7, l.n @ HAND[:, 1]), s.pal['blush']); l.on(0.30 * np.exp(-((l.p - J['foreL'] - V(0.01, 0.0, -0.03)) ** 2).sum(1) / 0.028 ** 2), s.pal['blush']); f = nails(l.p); l.on(0.8 * ss(0.0006, -0.0008, f), np.minimum(s.pal['base'] * F(1.15) + F(0.03), 1)); l.on(0.5 * cut_line(f, 0.0005, 0.0006), s.pal['shade'] * F(0.6)); l.rough = np.where(f < 0, F(0.3), l.rough)
    def paint_leg(s, l): s.paint_skin(l); l.on(0.42 * np.exp(-((l.p - J['shinL'] - V(0, 0.004, 0.045)) ** 2).sum(1) / 0.026 ** 2), s.pal['blush'])
    def paint_shoe(s, l): l.fill(ink('#3a3642'), 0.55)
    def dress(s):
        """Everything he is made of."""
        h = s.head; s.open_edges(); S = s.head_shapes(); P = [Piece('head', h.form, ((-0.32, 0.62, -0.24), (0.32, 1.14, 0.24)), 0.0022, 15000, s.paint_head, s.pores, bones=head_bones, sheet='face', shapes=S, cares=s.cares, rest=s.rest())]
        for e in h.eyes:
            for i, (p, t, n, z) in enumerate(e.lids()): P.append(Piece(f'lid{i}', mesh=(p, t, n), paint=(s.paint_lid if i < 2 else s.paint_lash), sheet='face', shapes=z, dense=0.6))
            b = s.brow(e.side); p, t, n, q, z = b.piece(None); k = Piece('brow', mesh=(p, t, n), sheet='face', shapes=z, dense=0.8, bump=None); k.paint = s.brow_paint(b); P.append(k)
        P += s.mouth_pieces(); m = dict(sheet='body')
        P += [Piece('shirt', s.top.form, ((-0.25, 0.38, -0.15), (0.25, 0.74, 0.17)), 0.0025, 9000, s.paint_shirt, s.top.bump, shirt_bones, **m), Piece('arm', arm, ((0.08, 0.36, -0.06), (0.40, 0.66, 0.25)), 0.0020, 6500, s.paint_arm, s.pores, arm_bones, mirror=True, **m), Piece('shorts', s.legs.form, ((-0.20, 0.23, -0.14), (0.20, 0.47, 0.15)), 0.0022, 9000, s.paint_shorts, s.legs.bump, shorts_bones, **m), Piece('leg', leg, ((0.0, 0.05, -0.08), (0.16, 0.42, 0.09)), 0.0025, 2000, s.paint_leg, s.pores, leg_bones, mirror=True, keep=lambda p: np.minimum(F(0.345) - p[:, 1], p[:, 1] - F(0.10)), dense=0.8, **m), Piece('sock', sock, ((0.02, 0.05, -0.06), (0.15, 0.18, 0.07)), 0.0016, 3000, s.paint_sock, None, leg_bones, mirror=True, dense=0.8, **m), Piece('shoe', s.shoe.form, ((0.0, -0.01, -0.08), (0.18, 0.19, 0.19)), 0.0018, 9000, s.paint_shoe, s.shoe_bump, shoe_bones, mirror=True, dense=1.15, **m)]
        P += s.extra()
        for q in P: q.grow = s.big if q.sheet == 'face' else None
        return P
    def cords(s, colour='#f3f1ee', long=0.036):
        """Two strings at the front of the shorts."""
        f = lambda p: both(rope(p, [(0.0125, HEM + 0.012, 0.1165, 0.0036), (0.0140, HEM - 0.006, 0.1200, 0.0036), (0.0165, HEM - long, 0.1185, 0.0036)], 6), rod(p, (0.0166, HEM - long + 0.004, 0.1186), (0.0172, HEM - long - 0.006, 0.1180), 0.0043), 0.001)
        def white(l): l.fill(ink(colour), 0.7); l.on(0.5 * ss(0.0, 0.8, np.sin((l.y + l.x) * 2600)) * (l.y > HEM - long + 0.003), ink(colour) * F(0.55)); l.on(1.0 * (l.y < HEM - long + 0.003), ink('#c9c6c8'), 0.35)
        return Piece('cords', f, ((0.0, HEM - long - 0.02, 0.10), (0.035, HEM + 0.025, 0.13)), 0.0010, 900, white, bones='hips', mirror=True, sheet='body', dense=0.8)
    def notes(s): return dict(tongue_out=s.tongue_out)
    def shoe_bump(s, p): return F(0.00010) * noise(p, 0.004, 3)
    def rest(s): return None
    def mouth_pieces(s): return []
    def brow_paint(s, b):
        """Fine hairs that run along the brow and lean a little towards its upper edge."""
        a, m, c = [ink(v) for v in s.brow_tone]; line = curve(b.line, 10)
        def f(l): x = l.x * b.side; y = l.y - F(EY); up = y - np.interp(x, line[:, 0], line[:, 1]).astype(F); wide = np.maximum(np.interp(x, line[:, 0], line[:, 2]).astype(F), F(0.001)); w = up - F(0.22) * x + F(0.0006) * noise(l.p, 0.012, 3); u = 0.6 * np.sin(w * F(2 * np.pi / 0.0021)) + 0.4 * np.sin(w * F(2 * np.pi / 0.00083) + 1.3); l.fill(m, 0.58); l.on(0.50 * ss(0.05, 0.9, u), c); l.on(0.50 * ss(-0.05, -0.9, u), a); l.on(0.35 * ss(-0.1, -1.0, up / wide), a)
        return f
    def paint_lid(s, l): l.open[:] = 0.92; l.fill(s.pal['base'], 0.5); l.on(0.30, s.pal['shade'])		# they lie in the shade of the socket until he shuts them
    def paint_lash(s, l): l.fill(ink('#0b0507'), 0.38)


def head_bones(p):
    w = np.zeros((len(p), 21), F); k = ss(0.690, 0.735, p[:, 1] + 0.10 * p[:, 2]); w[:, I['head']] = k; w[:, I['neck']] = 1 - k; return w


# ---- Dax -------------------------------------------------------------------------------------------------------------------------------
class Dax(Friend):
    who = 'dax'; grows = [(0, 0.166), (18, 0.166), (34, 0.150), (47, 0.108), (57, 0.055), (65, 0.004), (80, -0.004), (86, 0.020), (100, 0.0), (115, -0.06), (135, -0.10), (180, -0.115)]
    hair = ('#74430f', '#c4842a', '#ecb64e', '#fff2ba'); shine = ((0.30, 0.10, 0.85), (0.60, 0.08, 0.55)); strand = dict(count=17, gaps=0.62, fine=0.85, wave=0.014); brow_tone = ('#8a5312', '#bb7d2c', '#dca450')
    def head_is(s): return dict(cheek=1.0)
    def eyes(s): u = [(-1.0, -0.38), (-0.93, 0.05), (-0.66, 0.46), (-0.22, 0.68), (0.28, 0.70), (0.72, 0.48), (0.97, 0.05), (1.0, -0.22)]; return [Eye(s.head, -1, at=(0.088, 0.0), half=0.051, upper=u), Eye(s.head, 1, at=(0.088, 0.0), half=0.051, upper=u)]
    def brow(s, side): return Brow(s.head, side, [(0.030, 0.0560, 0.0018), (0.052, 0.0690, 0.0068), (0.080, 0.0850, 0.0084), (0.108, 0.0890, 0.0066), (0.136, 0.0760, 0.0012)] if side < 0 else [(0.036, 0.0560, 0.0018), (0.058, 0.0660, 0.0064), (0.084, 0.0800, 0.0080), (0.108, 0.0830, 0.0064), (0.130, 0.0690, 0.0012)])
    def mouth(s): return [(-0.080, -0.0670), (-0.042, -0.0775), (0.0, -0.0810), (0.042, -0.0775), (0.080, -0.0670), (0.066, -0.0975), (0.034, -0.1185), (0.0, -0.1235), (-0.034, -0.1185), (-0.066, -0.0975)]
    def dents(s): return [([(-0.0855, -0.0550, 0.0), (-0.0875, -0.0670, 0.0008), (-0.0840, -0.0770, 0.0)], 0.0036, 0.0045), ([(0.0855, -0.0550, 0.0), (0.0875, -0.0670, 0.0008), (0.0840, -0.0770, 0.0)], 0.0036, 0.0045), ([(-0.030, -0.1335, 0.0), (0.0, -0.1375, 0.0008), (0.030, -0.1335, 0.0)], 0.0026, 0.0055, 0.48)]
    def lines(s): return [([(-0.0820, -0.0535, 0.0004), (-0.0865, -0.0650, 0.0012), (-0.0845, -0.0750, 0.0004)], 'line', 0.8), ([(0.0820, -0.0535, 0.0004), (0.0865, -0.0650, 0.0012), (0.0845, -0.0750, 0.0004)], 'line', 0.8), ([(-0.014, 0.040, 0.0002), (-0.010, 0.028, 0.0010), (-0.013, 0.016, 0.0002)], 'shade', 0.6, 0.002), ([(0.014, 0.040, 0.0002), (0.010, 0.028, 0.0010), (0.013, 0.016, 0.0002)], 'shade', 0.6, 0.002)]
    def mouth_pieces(s):
        f = lambda y: float(s.head.front([0.0], [y])[0]); lick = s.lick([(-0.112, 0.080, 0.024), (-0.103, f(-0.104) - 0.008, 0.033), (-0.117, f(-0.117) + 0.012, 0.0370), (-0.143, f(-0.140) + 0.019, 0.0380), (-0.168, f(-0.156) + 0.021, 0.0350)], 0.0095)
        h = s.head; up = Teeth(h, (-0.1050, -0.0690), 0.0715, True, each=0.0265); low = Teeth(h, (-0.1060, -0.1360), 0.0600, False, each=0.0235)
        def white(l): l.fill(ink('#faf8f5'), 0.18); l.on(0.22 * ss(0.05, 0.5, l.fold), ink('#9fb0cc')); l.open = np.maximum(l.open, F(0.75))
        return [lick, Piece('teeth', up.form, ((-0.09, EY - 0.12, 0.03), (0.09, EY - 0.05, 0.21)), 0.0013, 1400, white, sheet='face', dense=0.7), Piece('teeth2', low.form, ((-0.09, EY - 0.150, 0.03), (0.09, EY - 0.092, 0.21)), 0.0013, 1200, white, sheet='face', dense=0.7, shapes={k: s.jaw(k) for k in ('talk', 'oh', 'tongue')})]
    def shoes(s): return Shoe(high=0.112, straps=3, wide=0.0048, first=0.018, step=0.0185, sole=0.034)
    def paint_shoe(s, l):
        q = shoe_at(l.p); u = s.shoe.upper(q, s.shoe.foot(q)); a, h = slant(q); y = q[:, 1] - s.shoe.lift(q); l.fill(ink('#37333f'), 0.50); l.on(0.30 * ss(-0.05, -0.4, l.fold), ink('#5d5868')); red, white = ink('#e01f26'), ink('#efe9e6'); climb = s.shoe.sole + F(0.016) * ss(0.105, 0.135, q[:, 2]); l.on(ss(0.0010, -0.0010, y - climb) * ss(0.02, -0.01, s.shoe.foot(q)) , white, 0.55); l.on(ss(0.0010, -0.0010, y - s.shoe.sole), white, 0.55)
        for i in range(3): l.on(ss(0.0016, 0.0024, u) * ss(0.0062, 0.0052, np.abs(a - (0.018 + 0.0185 * i))) * (np.abs(q[:, 0]) < 0.040), red, 0.45)
        pad = np.hypot(q[:, 0], q[:, 2] + 0.006); l.on(ss(-0.0165, -0.0125, s.shoe.rim(q)) * ss(0.030, 0.024, q[:, 2]), red, 0.6); t = s.shoe.tongue(q); lab = sharp(q[:, 0], a, [(-0.0150, -0.037), (0.0150, -0.037), (0.0150, -0.022), (-0.0150, -0.022)]); l.on(ss(0.0008, -0.0008, lab) * (t < 0.003) * (l.n @ V(0, 0.866, 0.5) > 0.3), red, 0.4); side, _ = stroke(q[:, 2], y, [(-0.030, 0.074, 0.0035), (-0.004, 0.056, 0.0045), (0.012, 0.036, 0.003)], n=6); l.on(pen(side) * (np.abs(q[:, 0]) > 0.02), red, 0.45); m = (np.abs(np.sin((q[:, 2] + q[:, 1]) * 1500)) > 0.45); g, _ = stroke(q[:, 2], y, [(0.052, 0.034), (0.046, 0.052), (0.060, 0.072)], n=5, w=0.0); l.on(0.7 * ss(0.0010, 0.0003, np.abs(np.abs(g) - 0.0022)) * m * (np.abs(q[:, 0]) > 0.012), ink('#7d7888'))
    def extra(s):
        frame = Glasses(s.head); s.glasses = frame
        def blue(l): l.fill(ink('#123c99'), 0.20); l.on(0.35 * ss(-0.05, -0.4, l.fold), ink('#3d78d8')); l.on(0.4 * ss(0.1, 0.5, l.fold), ink('#081f58'))
        return [Piece('glasses', frame.form, ((-0.24, EY - 0.075, -0.05), (0.24, EY + 0.085, 0.24)), 0.0013, 5000, blue, sheet='face', dense=0.6)]
    def comb(s):
        """As in the drawing: everything sprays from one place at the front of the top, a little to his right. Slim blades, short and flat at the sides, standing up around the crown, and a fringe that leaves the middle of the forehead free."""
        w = s.wig; rng = w.rng; K = w.settle(np.array([(-0.050, EY + 0.232, 0.052)], F), 0.0)[0]; up = w.up(K[None])[0].astype(float); e1 = np.cross([0, 0, 1.0], up); e1 /= np.linalg.norm(e1); e1 = -e1 if e1[0] < 0 else e1; e2 = np.cross(e1, up); e2 = -e2 if e2[2] > 0 else e2		# e1: to his left, e2: to the back
        blade = lambda t: (0.42 + 0.58 * ss(0, 0.30, t)) * np.clip((1 - t) / 0.66, 0, 1) ** 0.82
        def flow(yaw):
            y = np.radians(np.asarray(yaw, float))[:, None]
            def f(p, u): d = p - K; l = np.maximum(length(d), 1e-5); d = d / l[:, None] + V(0, -0.55, 0) * ss(0.07, 0.24, l)[:, None]; d = d - u * np.einsum('ij,ij->i', d, u)[:, None]; d = d / np.maximum(length(d), 1e-6)[:, None]; return d * np.cos(y) + np.cross(u, d) * np.sin(y)
            return f
        def round_(deg, count, wild=0.3): th = np.radians(deg + rng.uniform(-3.5, 3.5, count)); ph = 2 * np.pi * (np.arange(count) + rng.uniform(-wild, wild, count)) / count; k = up / np.linalg.norm(up); return w.settle((MID + 0.17 * (np.cos(th)[:, None] * k + np.sin(th)[:, None] * (np.cos(ph)[:, None] * e1 + np.sin(ph)[:, None] * e2))).astype(F), 0.0)
        far = lambda r: np.linalg.norm(r - K, axis=1)
        # underneath: wide and flat, no gaps
        r = np.vstack([round_(a, c) for a, c in ((8, 7), (22, 13), (38, 19), (54, 23), (70, 25), (86, 25), (102, 23), (118, 19))]); r = r[w.over_line(r) > 0.004]; n = len(r); w.add(*w.comb(r, flow(rng.uniform(-10, 10, n)), rng.uniform(0.085, 0.11, n), lambda t: -0.004 + 0.011 * min(t / 0.3, 1) + 0.002 * t, 8, rng.uniform(-8, 8, n)), rng.uniform(0.019, 0.024, n), 0.0045, rng.uniform(0.72, 0.88, n), 6, 0.0, blade)
        # over them the blades, from below upwards, so that the upper ones cover the roots of the lower ones; each has a small one at its side
        for deg, count, long_, off in ((124, 22, 0.070, 0.006), (110, 27, 0.080, 0.008), (96, 30, 0.090, 0.011), (82, 31, 0.100, 0.015), (68, 30, 0.110, 0.021), (54, 27, 0.120, 0.027), (41, 22, 0.128, 0.032), (28, 17, 0.130, 0.036), (16, 12, 0.130, 0.040)):
            r = round_(deg, count); front = (r[:, 2] > 0.03) & (np.abs(r[:, 0]) < 0.160) & (r[:, 1] < K[1] + 0.02); r = r[(w.over_line(r) > 0.010) & ~front]; n = len(r); side = ss(0.10, 0.155, np.abs(r[:, 0])) * ss(0.16, 0.08, r[:, 1] - EY); L = long_ * rng.uniform(0.86, 1.16, n) * (1 - 0.22 * side); lift = off * rng.uniform(0.55, 1.25, n) * (1 - 0.65 * side); yaw = rng.uniform(-10, 10, n); arc = rng.uniform(-20, 20, n); tint = rng.uniform(0.90, 1.14, n); base = rng.uniform(0.009, 0.013, n)
            for dy, k, slim, high in ((0, 1.0, 1.0, 1.0), (15, 0.84, 0.66, 0.80), (-14, 0.76, 0.58, 0.62)): w.add(*w.comb(r, flow(yaw + dy * rng.uniform(0.7, 1.3, n)), L * k, lambda t, high=high: -0.008 + (base * high + 0.009) * float(ss(0, 0.30, np.float32(t))) + lift * high * t ** 1.9, 10 if slim == 1 else 9, arc + dy * 0.5), rng.uniform(0.0118, 0.0150, n) * slim, 0.0062 * (0.5 + 0.5 * slim), tint * rng.uniform(0.94, 1.06, n), 7 if slim == 1 else 6, rng.uniform(-12, 12, n), blade)
        # around the crown they stand: (which way: 0 his left, 90 back, 180 his right; how long; how far off)
        for a, L, off in ((184, 0.165, 0.050), (163, 0.150, 0.066), (140, 0.140, 0.078), (116, 0.135, 0.082), (92, 0.140, 0.076), (70, 0.150, 0.074), (48, 0.165, 0.066), (27, 0.180, 0.052), (8, 0.185, 0.040), (128, 0.105, 0.060), (80, 0.110, 0.058), (35, 0.120, 0.046), (172, 0.115, 0.040)):
            a = math.radians(a + rng.uniform(-4, 4)); r = w.settle((K + 0.016 * (math.cos(a) * e1 + math.sin(a) * e2))[None].astype(F), 0.0)
            for dy, k, slim in ((0, 1.0, 1.0), (rng.choice([-1, 1]) * 13, 0.80, 0.62)): w.add(*w.comb(r, flow([dy]), L * k, lambda t: -0.010 + 0.024 * float(ss(0, 0.25, np.float32(t))) + off * k * t ** 1.7, 13, rng.uniform(-14, 14)), 0.0158 * slim, 0.0080 * (0.5 + 0.5 * slim), rng.uniform(1.0, 1.18), 8, rng.uniform(-10, 10), blade)
        # and the whirl itself: some that begin on its far side and sweep across it, or one could see from above where they all come from
        for a, L, off in ((272, 0.075, 0.010), (232, 0.085, 0.020), (202, 0.102, 0.037), (172, 0.104, 0.053), (142, 0.100, 0.067), (112, 0.098, 0.074), (82, 0.104, 0.070), (50, 0.115, 0.056), (20, 0.125, 0.037), (338, 0.105, 0.020), (305, 0.088, 0.012)):
            a = math.radians(a + rng.uniform(-6, 6)); d = (math.cos(a) * e1 + math.sin(a) * e2).astype(F); r = w.settle((K - 0.012 * d)[None].astype(F), 0.0)
            w.add(*w.comb(r, lambda p, u, d=d: np.tile(d, (len(p), 1)), L, lambda t: -0.006 + 0.021 * float(ss(0, 0.20, np.float32(t))) + off * t ** 1.45, 12, rng.uniform(-14, 14)), 0.0150, 0.0086, rng.uniform(1.02, 1.16), 8, rng.uniform(-10, 10), blade)
        # the fringe, drawn after the picture: (x, y, higher) from the crown to the point
        x0, y0 = float(K[0]), float(K[1] - EY); A = [([(-0.030, -0.006), (-0.118, 0.180, 0.014), (-0.160, 0.110, 0.010), (-0.176, 0.030, 0.010)], 0.0170), ([(-0.026, -0.008), (-0.104, 0.186, 0.016), (-0.142, 0.124, 0.012), (-0.158, 0.058, 0.010)], 0.0170), ([(-0.020, -0.010), (-0.088, 0.190, 0.016), (-0.120, 0.138, 0.012), (-0.134, 0.084, 0.009)], 0.0160), ([(-0.012, -0.012), (-0.072, 0.190, 0.014), (-0.096, 0.150, 0.010), (-0.108, 0.110, 0.007)], 0.0140), ([(-0.004, -0.010), (-0.056, 0.196, 0.016), (-0.066, 0.166, 0.012), (-0.074, 0.136, 0.007)], 0.0120),
             ([(0.004, -0.008), (-0.034, 0.204, 0.018), (-0.024, 0.168, 0.014), (-0.030, 0.128, 0.008)], 0.0145), ([(0.012, -0.004), (-0.008, 0.212, 0.020), (0.016, 0.170, 0.016), (0.018, 0.110, 0.009)], 0.0165), ([(0.016, -0.002), (0.012, 0.216, 0.022), (0.044, 0.178, 0.016), (0.050, 0.126, 0.009)], 0.0150), ([(0.020, 0.002), (0.030, 0.218, 0.022), (0.072, 0.180, 0.018), (0.088, 0.116, 0.010)], 0.0175), ([(0.022, 0.004), (0.050, 0.216, 0.022), (0.098, 0.172, 0.018), (0.118, 0.106, 0.010)], 0.0165), ([(0.024, 0.006), (0.072, 0.210, 0.022), (0.124, 0.158, 0.016), (0.146, 0.080, 0.011)], 0.0170), ([(0.026, 0.008), (0.092, 0.202, 0.020), (0.146, 0.140, 0.014), (0.168, 0.046, 0.011)], 0.0170)]
        for q, wide in A:
            q = [(x0 + q[0][0], y0 + q[0][1], -0.008)] + q[1:]; tint = rng.uniform(1.0, 1.16); l, u = w.drawn(q, 0.004, 18); w.add(l, u, wide, 0.0080, tint, 8, rng.uniform(-10, 10), blade)
            for dx, k in ((0.013, 0.86), (-0.014, 0.78)): b = [(a[0] + dx * (0.2 + 0.8 * i / 3), a[1] * k + (1 - k) * q[0][1] if i else a[1], a[2] - 0.003) for i, a in enumerate(q)]; l, u = w.drawn(b, 0.004, 15); w.add(l, u, wide * 0.60, 0.0062, tint * rng.uniform(0.86, 1.0), 6, rng.uniform(-10, 10), blade)
        # in front of the ears, short and flat
        for i in (-1, 1):
            for x, y, z, L in ((0.176, 0.085, 0.075, 0.075), (0.184, 0.060, 0.060, 0.080), (0.188, 0.040, 0.046, 0.075), (0.186, 0.100, 0.052, 0.080), (0.190, 0.070, 0.036, 0.075), (0.180, 0.048, 0.078, 0.070)): r = w.settle(np.array([(i * x, EY + y, z)], F), 0.0); w.add(*w.comb(r, lambda p, u: np.tile(V(0, -1, -0.10), (len(p), 1)), L * rng.uniform(0.9, 1.1), lambda t: 0.001 + 0.007 * float(ss(0, 0.3, np.float32(t))) + 0.003 * t, 10, rng.uniform(-10, 10)), rng.uniform(0.0105, 0.0125), 0.0048, rng.uniform(0.86, 1.05), 7, 0.0, blade)


class Glasses:
    """A square frame with round corners, straps to the ears, and glass in it."""
    def __init__(s, head, half=(0.0735, 0.046), at=(0.0885, -0.004), yaw=13, bar=0.0050): s.head = head; s.half = half; s.x, s.y = at; a = math.radians(yaw); s.w = V(math.sin(a), 0, math.cos(a)); s.u = V(math.cos(a), 0, -math.sin(a)); s.bar = bar; e = head.eyes[1]; s.z = float(max(head.front([0.03, 0.088, 0.13], [-0.05, 0.0, 0.04]) - np.array([0, 0, 0.0]))) + 0.013; s.c = V(s.x, EY + s.y, float(head.front([s.x], [s.y])[0]) + 0.0125)
    def flat(s, p): q = p - s.c; return q @ s.u, q[:, 1], q @ s.w
    def ring(s, u, v, grow=0.0): r = 0.022; a = np.abs(u) - F(s.half[0] + grow - r); b = np.abs(v + 0.05 * u * 0) - F(s.half[1] + grow - r); return np.hypot(np.maximum(a, 0), np.maximum(b, 0)) + np.minimum(np.maximum(a, b), 0) - F(r)
    def form(s, p):
        a = p * V(0, 1, 1) + np.abs(p[:, 0:1]) * V(1, 0, 0); u, v, w = s.flat(a); r = s.ring(u, v); b = F(s.bar) * (1 + 0.45 * ss(-0.010, 0.046, v)); q = np.hypot(np.maximum(np.abs(r) - b + F(0.0028), 0), np.maximum(np.abs(w) - F(0.0022), 0)) - F(0.0030); z = p[:, 2]; bridge = rope(p, [(-0.024, EY + 0.012, s.c[2] + 0.0080, 0.0052), (0.0, EY + 0.019, s.c[2] + 0.0125, 0.0056), (0.024, EY + 0.012, s.c[2] + 0.0080, 0.0052)], 6); q = both(q, bridge, 0.006)
        end = s.c + s.u * F(s.half[0] + 0.004) + V(0, 0.026, 0); ear = V(0.197, EY + 0.010, -0.002); start = end + V(0.0070, 0, -0.006); way = ear - start; g = a - start; t = np.clip(g @ way / F(way @ way), 0, 1); g = g - t[:, None] * way - V(0.008, 0, 0) * (4 * t * (1 - t))[:, None]; high = F(0.0098) - F(0.0050) * t; flat = np.sqrt(np.maximum((g * g).sum(1) - g[:, 1] ** 2, 0)); arm_ = np.hypot(np.maximum(flat - F(0.0012), 0), np.maximum(np.abs(g[:, 1]) - high + F(0.0024), 0)) - F(0.0024); arm_ = both(arm_, rope(a, [(*ear, 0.0042), (0.193, EY - 0.004, -0.018, 0.0040), (0.186, EY - 0.024, -0.030, 0.0036)], 5), 0.003); arm_ = both(arm_, box(a, tuple(end + V(0.0015, 0.0, -0.003)), (0.0065, 0.0095, 0.0060), 0.0025), 0.003); return both(q, arm_, 0.003)
    def glass(s, n=14):
        """Both panes, a little curved."""
        g = np.linspace(-1, 1, n); u, v = np.meshgrid(g * (s.half[0] - 0.002), g * (s.half[1] - 0.002)); u, v = u.ravel(), v.ravel(); d = s.ring(u, v); k = np.where(d > -0.001, 1 - np.minimum((d + 0.001) / 0.02, 0.5), 1); u = u * k; v = v * k; p = s.c + u[:, None] * s.u + v[:, None] * V(0, 1, 0) + (0.0020 * (1 - (u / s.half[0]) ** 2))[:, None] * s.w; i = np.arange(n * n).reshape(n, n); a, b, c, d = i[:-1, :-1].ravel(), i[:-1, 1:].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel(); t = np.vstack([np.stack([a, b, d], 1), np.stack([a, d, c], 1)]); N = np.tile(s.w, (len(p), 1)) + (u / s.half[0] * 0.12)[:, None] * s.u + (v / s.half[1] * 0.06)[:, None] * V(0, 1, 0); N /= np.linalg.norm(N, axis=1, keepdims=True); f = V(-1, 1, 1); return np.vstack([p, p * f]).astype(F), np.vstack([t, t[:, ::-1] + len(p)]), np.vstack([N, N * f]).astype(F)
