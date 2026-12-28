"""New Nibbling, drawn from above: a biscuit of an island with bites taken out of it, its streets, its park, its squares.
All numbers are metres from the middle of the island, x to the east and y to the south; CX, CZ is where that middle lies in the world.
Everything else is worked out from this drawing (tools/city_dress/survey.py): kerbs, blocks, rows of houses, lanes, ways to walk, the coast one swims along, the map.

    PY=/Applications/Blender.app/Contents/Resources/*/python/bin/python3.13
    $PY tools/city_dress/plan_city.py picture.png"""
import math, struct, sys, zlib
from collections import deque
import numpy as np

CX, CZ = -520.0, -490.0
STEP = 0.5
BOX = (-300.0, 280.0, -262.0, 236.0)		# what is looked at: west, east, north, south

# ---- the coast, before anybody has bitten into it: clockwise as seen from above, from the gate in the south-east ---------------------------
COAST = [(240, 203), (240, 184), (241, 164), (243, 130), (244, 90), (248, 45), (250, 0), (247, -50), (238, -100), (221, -148), (192, -188), (152, -216), (100, -234), (52, -243), (10, -254), (-30, -256), (-72, -244), (-128, -230), (-180, -207), (-224, -172), (-256, -126), (-273, -76), (-278, -22), (-276, 34), (-266, 86), (-250, 132), (-222, 168), (-180, 191), (-126, 202), (-70, 208), (-10, 209), (50, 205), (88, 200.5), (104, 200), (120, 200), (136, 200), (152, 200.5), (180, 203), (210, 205)]
# a bite: middle, how large, how large the tooth marks are, from which angle to which (0 = east, 90 = south), how many teeth
BITES = [("harbour", (-316, 12), 92, 20, -60, 58, 7), ("beach", (-14, 260), 66, 18, 200, 340, 6), ("cove", (280, -64), 50, 15, 108, 246, 6), ("nip", (-124, -258), 30, 11, 24, 152, 5), ("nibble", (-212, 214), 30, 11, 236, 350, 4), ("crackle", (118, -262), 34, 12, 40, 140, 4)]
CRUMBS = [("lighthouse", (-256, 26), 16.0), ("gull", (-284, 64), 7.0), ("duck", (266, -104), 7.5), ("tiny", (-46, 226), 5.5)]		# what fell off while it was bitten
JETTIES = [("Harbour", (-246, -176), 11.0), ("East", (263, 104), 11.0), ("North", (54, -258), 11.0), ("Garden", (-272, 128), 11.0)]		# round platforms on piles, for whoever comes by helicopter: in the order of their landings
DOUGHNUT = (205, 170, 15.5, 7.5)		# the roundabout behind the bridge: middle, how large, and how large the island in it is

# ---- streets: name, kind, kerb to kerb (for feet: wall to wall), the line down the middle, closed? In the order of who goes on where two of them meet -------
ROADS = [
	("Nibble Way", "car", 15.0, [(205, 170), (170, 159), (132, 143), (98, 121), (68, 94), (38, 73), (2, 63), (-40, 60), (-82, 55), (-122, 43), (-156, 28), (-184, 14)], False),
	("Crust Road", "car", 12.0, [(205, 170), (219, 138), (221, 100), (222, 56), (220, 14), (209, -22), (199, -56), (201, -94), (197, -134), (176, -168), (138, -192), (94, -211), (42, -222), (-14, -226), (-66, -219), (-106, -204), (-146, -196), (-190, -177), (-225, -144), (-242, -106), (-234, -72), (-206, -44), (-188, -14), (-184, 20), (-190, 54), (-206, 82), (-216, 108), (-202, 136), (-172, 157), (-134, 173), (-92, 181), (-54, 174), (-14, 167), (28, 173), (72, 181), (120, 182), (166, 182)], True),
	("Bridge Street", "car", 12.0, [(205, 170), (217, 182), (228, 191.6), (236, 194), (242, 194)], False),
	("Garden Avenue", "car", 13.0, [(120, 202), (120, 182), (121, 162), (125, 140), (136, 106), (147, 68), (153, 28), (154, -16), (150, -58), (140, -98), (126, -136), (110, -172), (98, -209)], False),
	("Acorn Avenue", "car", 13.0, [(-122, 43), (-113, 8), (-108, -30), (-104, -70), (-98, -110), (-92, -152), (-86, -210)], False),
	("Parkside", "car", 12.0, [(-99, -101), (-60, -113), (-14, -121), (36, -124), (84, -119), (128, -127)], False),
	("Park South", "car", 11.0, [(-112, -1), (-76, -1), (-38, 1), (-10, 1)], False),
	("Rind Street", "car", 11.0, [(77, 4), (112, 5), (153, 9)], False),
	("Long Lane", "car", 10.0, [(82, 107), (52, 117), (10, 116), (-34, 112), (-78, 106), (-122, 95), (-162, 79), (-195, 63)], False),
	("Rope Walk", "car", 9.0, [(-148, 32), (-150, 0), (-156, -36), (-162, -76), (-159, -116), (-148, -154), (-137, -198)], False),
	("College Lane", "car", 8.0, [(-91, -162), (-46, -170), (4, -174), (56, -172), (110, -168)], False),
	("Pepper Street", "car", 10.0, [(152, 42), (184, 37), (222, 40)], False),
	("Cove Street", "car", 9.0, [(149, -62), (174, -58), (199, -60)], False),
	("Beach Street", "car", 11.0, [(16, 66), (6, 92), (-3, 116), (-14, 167)], False),
	("Tailor's Hill", "car", 9.0, [(-88, 54), (-82, 80), (-80, 106)], False),
	("Cooper's Row", "car", 9.0, [(-126, 94), (-120, 132), (-116, 177)], False),
	("Biscuit Hill", "car", 9.0, [(30, -124), (34, -150), (36, -173)], False),
	("Gull Street", "car", 9.0, [(-30, -172), (-32, -196), (-34, -224)], False),
	("Lamplight Lane", "car", 8.0, [(-105, -60), (-132, -62), (-161, -66)], False),
	("Anchor Street", "car", 9.0, [(-160, -106), (-200, -105), (-242, -103)], False),
	("Market Row", "foot", 11.5, [(192, 154), (180, 132), (164, 106), (146, 80)], False),
	("Umbrella Lane", "foot", 6.5, [(146, 80), (118, 62), (90, 46), (62, 33)], False),
	("Crumble Alley", "foot", 5.0, [(-44, 60), (-42, 84), (-40, 112)], False),
	("Button Alley", "foot", 5.0, [(50, 117), (48, 146), (44, 176)], False),
	("Herring Steps", "foot", 7.0, [(-154, -26), (-172, -20), (-190, -14)], False),
	("Owl Alley", "foot", 5.0, [(-34, -121), (-36, -150), (-38, -171)], False),
	("Pickle Alley", "foot", 5.5, [(196, 86), (208, 92), (221, 94)], False),
	("Smudge Lane", "foot", 5.5, [(-119, 137.5), (-98, 133), (-80, 140), (-62, 134.5), (-40, 138), (-8, 136)], False),
	("Crooked Lane", "foot", 5.5, [(-121, 122), (-142, 124), (-160, 116), (-182, 118), (-214, 108)], False),
	("Mews Lane", "foot", 5.0, [(152, -4), (176, -8), (196, -4), (214, -8)], False),
]
# ---- open places: corners, then whether they are drawn with a soft line ------------------------------------------------------------------------
PLACES = {
	"park": ([(-94, -8), (-101, -32), (-97, -70), (-90, -94), (-58, -105), (-14, -113), (36, -116), (84, -111), (118, -117), (132, -96), (142, -58), (146, -16), (143, 0), (112, -3), (78, -3), (68, -6), (4, -6), (-8, -6), (-38, -6)], True),
	"fountain": ([(-1, -9), (70, -9), (72, 34), (60, 64), (36, 60), (0, 50)], False),
	"pickle": ([(166, 86), (186, 72), (200, 84), (190, 100), (172, 112), (160, 100)], False),
	"herring": ([(-184, -16), (-166, -22), (-160, -2), (-166, 14), (-184, 14)], False),
	"palette": ([(-90, 134), (-70, 134), (-68, 151), (-87, 153)], False),
	"corner": ([(184, 165), (186, 176), (126, 176), (127, 150)], False),
}


# ---- how wide the pavement is (4 m unless it says otherwise), streets without through traffic, and which way cars keep off the middle ------------
PAVE = {"Nibble Way": 5.0, "Garden Avenue": 4.8, "Acorn Avenue": 4.8, "Parkside": 4.5, "College Lane": 3.6, "Rope Walk": 3.6, "Cooper's Row": 3.6, "Tailor's Hill": 3.6, "Biscuit Hill": 3.6, "Gull Street": 3.6, "Lamplight Lane": 3.6, "Cove Street": 3.6, "Anchor Street": 3.8}
QUIET = ["Park South", "Rind Street", "Lamplight Lane", "Bridge Street"]		# nobody drives round there
KEEP = {7.5: 2.75, 6.5: 2.4, 6.0: 2.2, 5.5: 1.95, 5.0: 1.65, 4.5: 1.5, 4.0: 1.4}		# half a street -> how far from its middle a lane runs
# ---- the towers of the first city, by their old numbers: about where the middle stands, and on which street (or place) the front looks -----------
TOWERS = {
	15: (-22, 34, "Nibble Way"), 16: (-53, 32, "Nibble Way"), 9: (-84, 27, "Nibble Way"),
	30: (92, 30, "Rind Street"), 31: (122, 34, "Garden Avenue"),
	24: (79, 68, "Nibble Way"), 23: (106, 90, "Nibble Way"),
	17: (-134, -36, "Acorn Avenue"),
	5: (-108, -172, "Acorn Avenue"), 29: (-112, -141, "Acorn Avenue"), 18: (-118, -110, "Acorn Avenue"), 10: (-124, -82, "Acorn Avenue"),
	1: (-63, -138, "Parkside"), 22: (-17, -149, "Parkside"), 28: (12, -151, "Parkside"), 4: (56, -149, "Parkside"), 8: (87, -146, "Parkside"),
	14: (168, -92, "Garden Avenue"), 7: (160, -122, "Garden Avenue"), 40: (146, -152, "Garden Avenue"),
	11: (-101, 68, "Nibble Way"), 21: (-130, 59, "Nibble Way"), 27: (-159, 48, "Nibble Way"),
	19: (-12, -193, "College Lane"), 20: (19, -193, "College Lane"), 12: (49, -193, "College Lane"), 13: (76, -190, "College Lane"),
	25: (-58, -191, "College Lane"), 26: (-57, 85, "Nibble Way"),
	32: (-92, 160, "Crust Road"), 33: (-48, 157, "Crust Road"),
	2: (-174, 101, "Long Lane"), 39: (-158, 138, "Crust Road"),
	35: (66, 154, "Crust Road"), 45: (97, 157, "Garden Avenue"), 38: (22, 146, "Crust Road"),
	42: (186, 58, "Pepper Street"), 46: (196, 123, "Crust Road"),
	36: (178, -34, "Garden Avenue"), 44: (188, 14, "Pepper Street"),
	3: (-196, -132, "Anchor Street"), 6: (-170, -150, "Rope Walk"), 37: (-190, -82, "Anchor Street"), 34: (-177, -50, "Rope Walk"), 41: (-22, 88, "Beach Street"),
}


# ---- what a quarter is like: the middle of each block belongs to the nearest of these -----------------------------------------------------------
QUARTERS = [("university", -58, -191), ("university", 30, -194), ("skyglass", -61, -141), ("skyglass", -4, -150), ("skyglass", 74, -147), ("garden", 161, -125), ("garden", 180, -28), ("garden", 186, 13), ("midtown", -125, -128), ("downtown", -132, -20), ("downtown", -50, 28), ("downtown", 111, 34), ("downtown", 96, 78),
	("harbour", -185, -141), ("harbour", -191, -67), ("midtown", -134, 64), ("midtown", -58, 84), ("midtown", -21, 87), ("midtown", 33, 97), ("market", 184, 65), ("market", 196, 119), ("market", 158, 127), ("arts", -169, 101), ("arts", -157, 137), ("arts", -67, 122), ("arts", -70, 154), ("arts", 23, 144), ("arts", 78, 148)]
GATES = [(-96, -52), (-66, -103), (-14, -113), (60, -114), (122, -114), (140, -62), (145, -14)]		# where one walks into the park from the other side of a street
BEACH = (-64, 46)		# from where to where along the south coast the sand lies
HALL = (-12, -246.0)		# the Skyglass hall on the north promenade
SHUT = [((120, 200), 15), ((240, 194), 17), (HALL, 24)]		# no steps down to the water here


# ---- lines and fields ------------------------------------------------------------------------------------------------------------------------
def curve(P, closed=False, step=1.0):
	"""A soft line through the points (centripetal Catmull-Rom), one point every `step` metres."""
	P = np.array(P, float); Q = np.vstack([P[-1:], P, P[:2]]) if closed else np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]]); out = []
	for i in range(1, len(Q) - 2):
		a, b, c, d = Q[i - 1:i + 3]; t = [0.0]
		for u, v in ((a, b), (b, c), (c, d)): t.append(t[-1] + max(np.linalg.norm(v - u), 1e-6) ** 0.5)
		s = np.linspace(t[1], t[2], max(int(np.linalg.norm(c - b) / 0.5), 2), endpoint=False)[:, None]
		A1 = (t[1] - s) / (t[1] - t[0]) * a + (s - t[0]) / (t[1] - t[0]) * b; A2 = (t[2] - s) / (t[2] - t[1]) * b + (s - t[1]) / (t[2] - t[1]) * c; A3 = (t[3] - s) / (t[3] - t[2]) * c + (s - t[2]) / (t[3] - t[2]) * d
		B1 = (t[2] - s) / (t[2] - t[0]) * A1 + (s - t[0]) / (t[2] - t[0]) * A2; B2 = (t[3] - s) / (t[3] - t[1]) * A2 + (s - t[1]) / (t[3] - t[1]) * A3; out.append((t[2] - s) / (t[2] - t[1]) * B1 + (s - t[1]) / (t[2] - t[1]) * B2)
	out = np.vstack(out + ([] if closed else [P[-1:]])); src = np.vstack([out, out[:1]]) if closed else out; d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(src, axis=0), axis=1))]); k = max(int(round(d[-1] / step)), 2); s = np.linspace(0, d[-1], k + 1)
	r = np.stack([np.interp(s, d, src[:, j]) for j in (0, 1)], 1); return r[:-1] if closed else r


FLAT = {"Bridge Street": -1, "Garden Avenue": 0}		# these two end square, at the end of a bridge


def grid(): x = np.arange(BOX[0], BOX[1] + 1e-6, STEP); y = np.arange(BOX[2], BOX[3] + 1e-6, STEP); return np.meshgrid(x, y)


def inside(poly, X, Y):
	r = np.zeros(X.shape, bool); n = len(poly)
	for i in range(n):
		(x0, y0), (x1, y1) = poly[i], poly[(i + 1) % n]
		if y0 == y1: continue
		lo, hi = min(y0, y1), max(y0, y1); j0 = max(int((lo - BOX[2]) / STEP), 0); j1 = min(int((hi - BOX[2]) / STEP) + 2, X.shape[0]); y = Y[j0:j1]; r[j0:j1] ^= ((y0 > y) != (y1 > y)) & (X[j0:j1] < (x1 - x0) * (y - y0) / (y1 - y0) + x0)
	return r


def near(line, X, Y, closed=False, reach=40.0, more=False):
	"""How far every point is from a line, as far as `reach`. more: also how far along it that is, and on which side (left is less than nothing)."""
	d = np.full(X.shape, 1e3); s = np.zeros(X.shape); w = np.zeros(X.shape); L = np.vstack([line, line[:1]]) if closed else np.asarray(line, float); x0, y0 = X[0, 0], Y[0, 0]; h = X[0, 1] - X[0, 0]; at = 0.0
	for i in range(len(L) - 1):
		a, b = L[i], L[i + 1]; e = b - a; n = float(np.hypot(*e)); lo = np.minimum(a, b) - reach; hi = np.maximum(a, b) + reach; i0, i1 = max(int((lo[0] - x0) / h), 0), min(int((hi[0] - x0) / h) + 2, X.shape[1]); j0, j1 = max(int((lo[1] - y0) / h), 0), min(int((hi[1] - y0) / h) + 2, X.shape[0])
		if i0 < i1 and j0 < j1 and n > 1e-9:
			x, y = X[j0:j1, i0:i1] - a[0], Y[j0:j1, i0:i1] - a[1]; t = np.clip((x * e[0] + y * e[1]) / (n * n), 0, 1); q = np.hypot(x - t * e[0], y - t * e[1]); m = q < d[j0:j1, i0:i1]; d[j0:j1, i0:i1][m] = q[m]
			if more: s[j0:j1, i0:i1][m] = (at + t * n)[m]; w[j0:j1, i0:i1][m] = np.sign(e[0] * y - e[1] * x)[m]
		at += n
	return (d, s, w) if more else d


def signed(poly, X, Y, reach=40.0):
	"""How far inside a polygon every point is; less than nothing outside."""
	d = near(poly, X, Y, True, reach); return np.where(inside(poly, X, Y), d, -d)


def teeth(b): _, (x, y), big, small, a0, a1, n = b; return [(x, y, big)] + [(x + big * 0.93 * math.cos(math.radians(a)), y + big * 0.93 * math.sin(math.radians(a)), small) for a in np.linspace(a0, a1, n)]


def land(X, Y):
	"""How far inland every point is, less than nothing on the water; and the same for the crumbs alone."""
	f = signed(curve(COAST, True, 3.0), X, Y, 90.0)
	for b in BITES:
		for x, y, r in teeth(b): f = np.minimum(f, np.hypot(X - x, Y - y) - r)
	c = np.full(X.shape, -1e3)
	for k, (_, (x, y), r) in enumerate(CRUMBS):
		a = np.arctan2(Y - y, X - x); c = np.maximum(c, r * (1.0 + 0.10 * np.sin(a * 3.0 + k * 2.1) + 0.07 * np.sin(a * 5.0 + k)) - np.hypot(X - x, Y - y))
	return f, c


def fields(X, Y):
	"""What the plan is made of, on the grid: land, crumbs, {street: (distance, along, side, half width, kind)}, {place: how far inside}."""
	f, c = land(X, Y); roads = {}
	for name, kind, wide, pts, closed in ROADS:
		L = curve(pts, closed); d, s, w = near(L, X, Y, closed, 46.0, True)
		if name in FLAT: a, b = (L[-1], L[-2]) if FLAT[name] else (L[0], L[1]); e = (a - b) / np.hypot(*(a - b)); past = (X - a[0]) * e[0] + (Y - a[1]) * e[1]; d = np.where(past > 0, np.maximum(d, wide * 0.5 + past), d)
		roads[name] = (d, s, w, wide * 0.5, kind)
	x, y, big, small = DOUGHNUT; d = np.hypot(X - x, Y - y); hole = np.hypot(X - x, Y - y); roads["The Doughnut"] = (np.abs(d - (big + small) * 0.5), np.arctan2(Y - y, X - x) * (big + small) * 0.5, np.sign(d - (big + small) * 0.5), (big - small) * 0.5, "ring")
	places = {}
	for name, (pts, soft) in PLACES.items(): places[name] = signed(curve(pts, True, 1.0) if soft else np.array(pts, float), X, Y, 60.0)
	return f, c, roads, places


# ---- pictures --------------------------------------------------------------------------------------------------------------------------------
def png(path, a):
	h, w, _ = a.shape; raw = np.hstack([np.zeros((h, 1), np.uint8), a.reshape(h, w * 3)]).tobytes(); f = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d)); open(path, "wb").write(b"\x89PNG\r\n\x1a\n" + f(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + f(b"IDAT", zlib.compress(raw, 4)) + f(b"IEND", b""))


DOTS = {"0": "75557", "1": "26227", "2": "71747", "3": "71717", "4": "55711", "5": "74717", "6": "74757", "7": "71122", "8": "75757", "9": "75717", "A": "25755", "B": "65656", "C": "34443", "D": "65556", "E": "74647", "F": "74644", "G": "34553", "H": "55755", "I": "72227", "J": "11152", "K": "55655", "L": "44447", "M": "57755", "N": "65555", "O": "25552", "P": "65644", "Q": "25563", "R": "65655", "S": "34216", "T": "72222", "U": "55557", "V": "55552", "W": "55775", "X": "55255", "Y": "55222", "Z": "71247", "-": "00700", ".": "00002", "'": "22000", "*": "05250", "/": "11244", " ": "00000"}


def write(P, x, y, text, tone=(20, 20, 20), k=2):
	"""Small letters on a picture, their middle at x, y (in metres)."""
	text = str(text).upper(); px = int((x - BOX[0]) / STEP) - len(text) * 2 * k; py = int((y - BOX[2]) / STEP) - 5 * k // 2
	for i, c in enumerate(text):
		for r, bits in enumerate(DOTS.get(c, "00000")):
			for b in range(3):
				if int(bits) & (4 >> b): P[max(py + r * k, 0):py + r * k + k, max(px + (i * 4 + b) * k, 0):px + (i * 4 + b) * k + k] = tone


def parts(mask, every=4):
	"""The separate pieces of a mask: [(rows, columns) in every `every`-th cell]."""
	small = mask[::every, ::every]; seen = np.zeros(small.shape, bool); out = []
	for j0, i0 in zip(*np.nonzero(small)):
		if seen[j0, i0]: continue
		q = deque([(j0, i0)]); seen[j0, i0] = True; got = []
		while q:
			j, i = q.popleft(); got.append((j, i))
			for a, b in ((j + 1, i), (j - 1, i), (j, i + 1), (j, i - 1)):
				if 0 <= a < small.shape[0] and 0 <= b < small.shape[1] and small[a, b] and not seen[a, b]: seen[a, b] = True; q.append((a, b))
		out.append(np.array(got))
	return out


if __name__ == "__main__":
	out = sys.argv[1] if len(sys.argv) > 1 else "plan.png"; X, Y = grid(); f, c, roads, places = fields(X, Y); P = np.ones(X.shape + (3,)) * np.array([38, 56, 73.0]); P[f > 0] = (203, 194, 170); P[c > 0] = (190, 180, 150)
	line = np.full(X.shape, 1e3)		# how far inside a row of houses would stand
	for n, (d, s, w, half, kind) in roads.items(): line = np.minimum(line, d - half - (0.0 if kind == "foot" else 4.0))
	for n, d in places.items(): line = np.minimum(line, -d - (0.0 if n != "park" else 16.0))
	ring = inside(curve(ROADS[1][3], True), X, Y); built = (line > 0) & (f > 14) & ring; P[built] = (170, 116, 88); P[built & (line < 8)] = (150, 92, 70)
	for _, (x, y), r in JETTIES: P[np.hypot(X - x, Y - y) < r] = (180, 150, 110)
	for n in places: P[(places[n] > 0) & (f > 0)] = (104, 142, 82) if n == "park" else (222, 196, 150)
	for n, (d, s, w, half, kind) in roads.items(): P[(d < half) & (f > 0)] = (214, 170, 120) if kind == "foot" else (84, 90, 96)
	for n, (d, s, w, half, kind) in roads.items(): P[(d < half) & (f < (8 if kind == "car" else 0)) & (f > -30)] = (225, 40, 40)		# too near to the water
	P[np.hypot(X - DOUGHNUT[0], Y - DOUGHNUT[1]) < DOUGHNUT[3]] = (230, 130, 170); every = 4
	for k, got in enumerate(parts(built, every)):
		g = got.astype(float); area = len(got) * (STEP * every) ** 2
		if area < 60: continue
		m = g.mean(0); vt = np.linalg.svd(g - m, full_matrices=False)[2]; ext = [np.ptp((g - m) @ v) * STEP * every for v in vt]; my, mx = BOX[2] + m[0] * STEP * every, BOX[0] + m[1] * STEP * every; write(P, mx, my - 5, k, (255, 250, 230), 3); write(P, mx, my + 5, "%dX%d" % (ext[0], ext[1]), (255, 240, 200), 2); print("block %2d  at %4d %4d  %3d x %2d m  %5d m2" % (k, mx, my, ext[0], ext[1], area))
	for n, kind, wide, pts, closed in ROADS: L = curve(pts, closed); q = L[len(L) // 2]; write(P, q[0], q[1], n, (250, 250, 250), 1)
	print("land %d m2, park %d m2, houses %d m2, streets %d m" % ((f > 0).sum() * STEP ** 2, (places["park"] > 0).sum() * STEP ** 2, built.sum() * STEP ** 2, sum(len(curve(r[3], r[4])) for r in ROADS))); png(out, np.clip(P, 0, 255).astype(np.uint8))
