"""From the drawing of New Nibbling (plan_city.py) to everything that stands and lies on it: kerbs, blocks, rows of houses, towers, crossings, lanes, places to park, ways to walk, lamps, the coast.
Writes data/city_dress/plan.json (in metres of the world, x and z), .godot/city_build/survey.npz for the ground (lay_ground.py), and a picture.

    PY=/Applications/Blender.app/Contents/Resources/*/python/bin/python3.13
    $PY tools/city_dress/survey.py [picture.png]"""
import json, math, os, random, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, "..", "..")); sys.path.insert(0, HERE)
import plan_city as pc
from plan_city import *
from geo2 import *

ROUND = 4.5			# how round the kerb is at a corner
STRIPES = 3.1		# how long the stripes of a crossing are
warn = []
def say(*a): warn.append(" ".join(str(q) for q in a)); print("  !", *a)
def r3(v): return round(float(v), 3)
def world(p): return [r3(p[0] + CX), r3(p[1] + CZ)]
def turn(t): return math.atan2(-t[1], t[0])			# the turn about the vertical that sends x to the right along t


# ---- streets and kerbs -----------------------------------------------------------------------------------------------------------------------
X, Y = grid(); coast, crumbs, roads, places = fields(X, Y); LINE = {n: curve(p, c) for n, k, w, p, c in ROADS}; KIND = {n: k for n, k, w, p, c in ROADS}; HALF = {n: w * 0.5 for n, k, w, p, c in ROADS}; CLOSED = {n: c for n, k, w, p, c in ROADS}
cars = [n for n in roads if roads[n][4] != "foot"]; feet = [n for n in roads if roads[n][4] == "foot"]


def rounded(F, r):
	"""The area F > 0 (F: how far it is to its edge) with its corners rounded off, as a new field."""
	E = [c for c in contours(F, r)]; d = np.full(F.shape, 1e3)
	for c in E: d = np.minimum(d, near(simple(c, 0.004), X, Y, True, r + 9.0))
	return np.where(F >= r, F, r - d)


hub = np.hypot(X - DOUGHNUT[0], Y - DOUGHNUT[1]); asphalt = np.maximum(np.min([roads[n][0] - roads[n][3] for n in cars], 0), DOUGHNUT[3] - hub); K = rounded(np.minimum(asphalt, 60.0), ROUND)		# K: how far it is to the kerb, on the pavement; less than nothing on the street
places["park"] = np.minimum(places["park"], K - 3.4)		# the park ends before the pavement round it, wherever the drawing lets it run into a street
inland = np.minimum(coast, 90.0); islands = [simple(c, 0.012) for c in contours(np.minimum(K, inland)) if abs(area(c)) > 40.0]; outer = [c for c in islands if area(c) > 0]
print("kerbs: %d, points %d" % (len(outer), sum(len(c) for c in outer)))


def free(name):
	"""The pieces of a street between its crossings: from where to where along its middle."""
	L = LINE[name]; n = int(lengths(L, CLOSED[name])[-1]); half = HALF[name]; s = np.arange(0, n + 1, 1.0) * 1.0; ok = []
	for v in s: p, t = at(L, v, CLOSED[name]); q = np.array([-t[1], t[0]]); ok.append(max(abs(float(sample(K, p + q * half)[0])), abs(float(sample(K, p - q * half)[0]))) < 0.07)
	ok = np.array(ok); out = []; i = 0
	while i < len(ok):
		if ok[i]:
			j = i
			while j + 1 < len(ok) and ok[j + 1]: j += 1
			out.append([float(s[i]), float(s[j])]); i = j + 1
		else: i += 1
	if CLOSED[name] and len(out) > 1 and out[0][0] < 1.0 and out[-1][1] > n - 1.5: a = out.pop(0); out[-1][1] = n + a[1]
	return [q for q in out if q[1] - q[0] > 6.0]


pieces = []
for n in cars:
	if n == "The Doughnut": continue
	for a, b in free(n): pieces.append({"road": n, "a": a, "b": b})
for i, p in enumerate(pieces):
	n = p["road"]; L = LINE[n]; full = lengths(L, CLOSED[n])[-1]; p["ends"] = []
	for s, w in ((p["a"], -1), (p["b"], 1)):		# is there a crossing beyond this end, or a bridge, or nothing?
		if CLOSED[n]: p["ends"].append("cross"); continue
		rest = s if w < 0 else full - s; p["ends"].append("cross" if rest > 3.5 else "bridge" if n in FLAT else "end")
print("pieces of street: %d" % len(pieces))


# ---- blocks ----------------------------------------------------------------------------------------------------------------------------------
names = []; stack = []
for n in roads:
	d, s, w, half, kind = roads[n]; pave = 0.0 if kind == "foot" else PAVE.get(n, 4.0)
	for side in (-1, 1): names.append((n, side)); stack.append(np.where(w * side >= 0, d - half - pave, 1e3) if kind != "ring" else (d - half - 5.0 if side > 0 else np.full(d.shape, 1e3)))
for n in places: names.append((n, 0)); stack.append(-places[n] - (0.0 if n != "park" else -0.5))
stack = np.array(stack, np.float32); B = stack.min(0); own = stack.argmin(0); ring = inside(LINE["Crust Road"], X, Y); B = np.where(ring, B, -1.0); B = np.minimum(B, inland - 10.0)
thick = np.full(B.shape, 1e3)
for c in contours(B, 3.3): thick = np.minimum(thick, near(simple(c, 0.01), X, Y, True, 12.0))
B = np.where((B > 0) & (B < 3.3) & (thick > 7.0), -0.05, B)		# nothing thinner than a house


def runs(P):
	"""The sides of a block: [label, line], with sharp corners."""
	i = np.clip(((P[:, 0] - BOX[0]) / STEP).round().astype(int), 0, X.shape[1] - 1); j = np.clip(((P[:, 1] - BOX[2]) / STEP).round().astype(int), 0, X.shape[0] - 1); lab = own[j, i]; n = len(P); d = np.linalg.norm(np.roll(P, -1, 0) - P, axis=1); cut = [q for q in range(n) if lab[q] != lab[q - 1]]
	if not cut: return [[int(lab[0]), P]]
	out = []
	for a, b in zip(cut, cut[1:] + [cut[0] + n]): out.append([int(lab[a]), P[np.arange(a, b) % n]])
	out = [r for r in out if len(r[1]) > 1 and lengths(r[1])[-1] > 1.6]; k = 0
	while k < len(out) and len(out) > 1:		# the same street on both sides of something that was too short
		if out[k][0] == out[k - 1][0]: out[k - 1][1] = np.vstack([out[k - 1][1], out[k][1]]); out.pop(k)
		else: k += 1
	for r in out: L = r[1]; e = lengths(L)[-1]; c = min(0.8, e * 0.25); r[1] = part(L, c, e - c)
	return out


def sides(P):
	"""[{label, line}], round the block against the clock, each from corner to corner; what hardly turns is one side."""
	R = runs(P); n = len(R); line = [r[1] for r in R]; way = lambda L, e: (lambda a, b: (b - a) / max(np.hypot(*(b - a)), 1e-9))(*((at(L, 0.0)[0], at(L, min(3.0, lengths(L)[-1]))[0]) if e == 0 else (at(L, max(lengths(L)[-1] - 3.0, 0.0))[0], L[-1]))); corner = []
	for k in range(n):
		a, b = line[k], line[(k + 1) % n]; u, v = way(a, 1), way(b, 0); c = u[0] * v[1] - u[1] * v[0]; bend = -math.degrees(math.atan2(c, u @ v))
		if abs(bend) < 14: q = (a[-1] + b[0]) * 0.5
		else: t = ((b[0] - a[-1])[0] * v[1] - (b[0] - a[-1])[1] * v[0]) / c; q = a[-1] + u * t; q = q if np.hypot(*(q - a[-1])) < 9.0 else (a[-1] + b[0]) * 0.5
		corner.append((q, bend))
	out = []
	for k in range(n): out.append({"label": R[k][0], "line": simple(np.vstack([corner[k - 1][0][None], line[k], corner[k][0][None]]), 0.03, False), "bend": corner[k][1]})
	k = 0
	while k < len(out) and len(out) > 2:
		q = out[k]; nx = out[(k + 1) % len(out)]
		if abs(q["bend"]) < 14: q["line"] = simple(np.vstack([q["line"], nx["line"][1:]]), 0.03, False); q["bend"] = nx["bend"]; q["more"] = q.get("more", []) + [nx["label"]]; out.pop((k + 1) % len(out)); k = 0; continue
		k += 1
	return out


blocks = []
for c in contours(B):
	if area(c) < 130: continue
	S = sides(c); blocks.append({"sides": S, "poly": np.vstack([q["line"][:-1] for q in S])})
blocks.sort(key=lambda b: (round(b["poly"][:, 1].mean() / 30), b["poly"][:, 0].mean()))
for i, b in enumerate(blocks): b["id"] = i; b["mid"] = b["poly"].mean(0); b["dice"] = random.Random(1000 + i)
print("blocks: %d" % len(blocks))


# ---- towers ----------------------------------------------------------------------------------------------------------------------------------
OLD = {b["idx"]: b for b in json.load(open(os.path.join(ROOT, "tools", "city_dress", "towers.json")))}
def core(t):
	k = {"slim_point": (0.31, 0.31), "curved_corner": (0.41, 0.5)}.get(t["kind"], (0.5, 0.5)); return t["wide"] * k[0], t["deep"] * k[1]
def rect(c, t, x0, x1, z0, z1): n = np.array([-t[1], t[0]]); return np.array([c + t * x + n * z for x, z in ((x0, z0), (x1, z0), (x1, z1), (x0, z1))])		# z: out to the street
towers = []
for idx, (x, y, front) in TOWERS.items():
	o = OLD[idx]; q = np.array([x, y], float); best = None
	for b in blocks:
		if not holds(b["poly"], q) and project(b["poly"], q, True)[1] > 6.0: continue
		for s in b["sides"]:
			if any(names[l][0] == front for l in [s["label"]] + s.get("more", [])):
				u, d = project(s["line"], q)
				if best is None or d < best[0]: best = (d, b, s, u)
	if best is None: say("tower", idx, "finds no front on", front); continue
	_, b, s, u0 = best; found = None; L = lengths(s["line"])[-1]
	for size in (1.0, 0.95, 0.9, 0.85, 0.8, 0.75):
		for du in (0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5, 6, -6, 8, -8, 10, -10, 12, -12):
			u = u0 + du
			if u < 4.0 or u > L - 4.0: continue
			a, c = at(s["line"], u - 3.5)[0], at(s["line"], u + 3.5)[0]; t = (c - a) / np.hypot(*(c - a)); n = np.array([-t[1], t[0]]); w, d = o["wide"] * 0.5 * size, o["deep"] * 0.5 * size
			for back in ((15.0,) if o["lift"] else (15.0, 16.5, 18.0, 14.0, 13.0)):
				if back - d < 4.6: continue
				mid = (a + c) * 0.5 - n * back; R = rect(mid, t, -w, w, -d, d); room = float(sample(B, np.vstack([R, (R + np.roll(R, 1, 0)) * 0.5])).min())
				if any(boxes_meet(rect(mid, t, -w - 2.0, w + 2.0, -d - 2.0, d + 2.0), rect(e["at"], e["t"], -e["w"] - 2.0, e["w"] + 2.0, -e["d"] - 2.0, e["d"] + 2.0)) for e in towers): continue
				cost = abs(du) * 0.1 + (1 - size) * 14 + abs(back - 15) * 0.3 + max(0, 4.4 - room) * 12
				if found is None or cost < found[0]: found = (cost, u, mid, t, n, w, d, back, size, room)
	if found is None: say("tower", idx, "does not fit"); continue
	cost, u, mid, t, n, w, d, back, size, room = found; k = core(o); T = {"idx": idx, "o": o, "at": mid, "t": t, "n": n, "block": b, "side": s, "u": u, "w": w, "d": d, "back": back, "size": size, "rect": rect(mid, t, -w, w, -d, d), "core": rect(mid, t, -k[0] * size, k[0] * size, -k[1] * size, k[1] * size)}; towers.append(T)
	if room < 3.9 or size < 0.86: say("tower %d (%.0f high) on %s: %.0f %% of its size, %.1f m to the street behind" % (idx, o["h"], front, size * 100, room))
print("towers: %d" % len(towers))


# ---- the rows of houses ----------------------------------------------------------------------------------------------------------------------
WIDTHS = [3.5, 5.25, 7.0, 8.75, 10.5]; LIKE = [3, 5, 9, 5, 2]


def fill(L, dice, alley):
	"""Houses for a stretch of L metres, wall to wall: [(what, how wide by the book, how wide here)]. alley: there may be a gap for one."""
	if L < 0.5: return []
	if L < 3.15: return [("alley", L, L)]
	best = None
	for n in range(260):
		gap = dice.uniform(2.2, 4.4) if alley and n % 4 != 3 else 0.0; rest = L - gap; row = []; got = 0.0
		while got < rest - 1.6: w = dice.choices(WIDTHS, LIKE)[0]; row.append(w); got += w
		if not row: continue
		e = abs(rest / got - 1.0); cost = e * 100 + sum(1.4 for i in range(1, len(row)) if row[i] == row[i - 1]) / len(row) + (0.0 if gap else 4.0 if alley else 0.0) + (3.0 if len(row) > 1 and 3.5 in (row[0], row[-1]) else 0.0)
		if best is None or cost < best[0]: best = (cost, e, row, gap, rest / got)
	if best is None or best[1] > 0.075:
		if L < 4.6: return [("house", 3.5, L)] if abs(L / 3.5 - 1) < 0.16 else [("alley", L, L)]
		if not alley: return fill(L, dice, True)
	_, e, row, gap, k = best; out = [("house", w, w * k) for w in row]
	if gap: out.insert(dice.randint(1, len(row) - 1) if len(row) > 1 else dice.randint(0, 1), ("alley", gap, gap))
	return out


def corner_kind(bend): return "house" if 66 <= bend <= 112 else "nose" if bend > 112 else "meet"
lots, gaps, posts, cuts_ = [], [], [], []
for b in blocks:
	S = b["sides"]; dice = b["dice"]
	k = 0; tips = []
	while k < len(S):			# a sharp tip is cut off: one house looks out to three sides there
		s = S[k]; nx = S[(k + 1) % len(S)]
		if corner_kind(s["bend"]) == "nose":
			th = math.radians(180 - s["bend"]); w = 5.25 if th > 0.75 else 3.5; c = w * 0.5 / math.sin(th / 2); la, lb = lengths(s["line"])[-1], lengths(nx["line"])[-1]; at_tip = s["line"][-1]; c = min(c, la * 0.4, lb * 0.4); p, q = at(s["line"], la - c)[0], at(nx["line"], c)[0]
			s["line"] = part(s["line"], 0, la - c); nx["line"] = part(nx["line"], c, lb); half_ = s["bend"] / 2; tips.append((s, nx, p, q)); S.insert(k + 1, {"label": s["label"], "line": np.array([p, q]), "bend": half_, "nose": True, "tip": True}); s["bend"] = half_; s["tip"] = True; cuts_.append(np.array([p, at_tip, q])); k += 1
		k += 1
	n = len(S)
	for k in range(n):
		s = S[k]; s["L"] = float(lengths(s["line"])[-1]); s["from"] = 0.0; s["to"] = s["L"]
	for s, nx, p, q in tips:
		big = lambda L: 8.75 if L > 24 else 7.0 if L > 14 else 5.25
		s["wedge"] = big(s["L"]); s["to"] -= s["wedge"]; nx["wedge2"] = big(nx["L"]); nx["from"] += nx["wedge2"]
	for k in range(n):			# whose corner it is
		s, nx = S[k], S[(k + 1) % n]; s["corner"] = "tip" if s.get("tip") else corner_kind(s["bend"])
		if s["corner"] == "house":
			a = 8.5; c = 8.0
			while s["to"] - s["from"] < a + 0.01 and a > 5.0: a -= 1.0
			while nx["L"] < c + (8.5 if corner_kind(nx["bend"]) == "house" else 0) and c > 5.0: c -= 1.0
			if s["to"] - s["from"] < a or nx["L"] < c: s["corner"] = "meet"
			else: s["to"] -= a; nx["from"] += c; s["wing"] = (a, c)
	for k in range(n):
		s = S[k]; fixed = []
		if s.get("nose"): continue
		for T in towers:
			if T["block"] is b and T["side"] is s: o = T["o"]; fixed += [(T["u"], "lift" if o["lift"] else "court")] if o["lift"] or o["kind"] == "courtyard_low" else []
		fixed.sort(); cuts = [s["from"]]; what = []
		for u, kind in fixed:
			u = min(max(u, s["from"] + 3.5), s["to"] - 3.5); cuts += [u - 3.5, u + 3.5]; what.append((u, kind))
		cuts.append(s["to"]); row = []; at_ = s["from"]
		for i in range(0, len(cuts), 2):
			L = cuts[i + 1] - cuts[i]
			if L > 0.5: row += [(q, w, at_ := at_ + v, v) for q, w, v in fill(L, dice, L > 26 and not s.get("nose"))]
			if i // 2 < len(what): at_ = cuts[i + 1] + 7.0; row.append((what[i // 2][1], 7.0, at_, 7.0))
		for q, w, end, v in row:
			p0, p1 = at(s["line"], end - v)[0], at(s["line"], end)[0]; real = float(np.hypot(*(p1 - p0))); t = (p1 - p0) / max(real, 1e-6); (lots if q == "house" else gaps).append({"block": b, "side": k, "kind": q, "w": w, "real": real, "at": (p0 + p1) * 0.5, "t": t, "label": s["label"], "nose": s.get("nose", False), "s": end - v * 0.5})
	for k in range(n):
		s, nx = S[k], S[(k + 1) % n]; tip = s["line"][-1]
		if s["corner"] == "house":
			a, c = s["wing"]; p0 = at(s["line"], s["L"] - a)[0]; p2 = at(nx["line"], c)[0]; ra, rc = float(np.hypot(*(tip - p0))), float(np.hypot(*(p2 - tip))); lots.append({"block": b, "side": k, "kind": "corner", "w": a, "real": ra, "at": (p0 + tip) * 0.5, "t": (tip - p0) / ra, "w2": c, "real2": rc, "at2": (tip + p2) * 0.5, "t2": (p2 - tip) / rc, "poly": np.array([p0, tip, p2, p0 + p2 - tip]), "label": s["label"], "label2": nx["label"], "s": s["L"] - a * 0.5, "bend": s["bend"]})
		elif s["corner"] != "tip": posts.append({"at": tip, "bend": s["bend"], "block": b})
	for s, nx, p, q in tips:
		wa, wb = s["wedge"], nx["wedge2"]; pa = at(s["line"], s["L"] - wa)[0]; pb = at(nx["line"], wb)[0]; f = lambda u, v: ((u + v) * 0.5, (v - u) / np.hypot(*(v - u)), float(np.hypot(*(v - u)))); (a0, t0, r0), (a1, t1, r1), (a2, t2, r2) = f(pa, p), f(p, q), f(q, pb)
		lots.append({"block": b, "side": S.index(s), "kind": "wedge", "w": wa, "real": r0, "at": a0, "t": t0, "w2": 5.25 if r1 > 4.4 else 3.5, "real2": r1, "at2": a1, "t2": t1, "w3": wb, "real3": r2, "at3": a2, "t3": t2, "poly": np.array([pa, p, q, pb]), "label": s["label"], "label2": s["label"], "label3": nx["label"], "s": s["L"] - wa * 0.5, "bend": 0})
print("houses: %d and %d on corners, gaps %s" % (sum(q["kind"] == "house" for q in lots), sum(q["kind"] != "house" for q in lots), {k: sum(g["kind"] == k for g in gaps) for k in set(g["kind"] for g in gaps)}))


for c in cuts_: B[inside(c, X, Y) & (B > -0.3)] = -0.3
# ---- footprints: every front stands on the line of the street, and two neighbours share one wall ------------------------------------------------
def fronts(l):
	"""The fronts of a house in their order: [(middle, along, how wide by the book, how wide here)]."""
	f = [(l["at"], l["t"], l["w"], l["real"])]
	if "w2" in l: f.append((l["at2"], l["t2"], l["w2"], l["real2"]))
	if "w3" in l: f.append((l["at3"], l["t3"], l["w3"], l["real3"]))
	return f
def out_of(t): return np.array([-t[1], t[0]])
def unit(v): return v / max(np.hypot(*v), 1e-9)
def crossing(p, u, q, v): c = u[0] * v[1] - u[1] * v[0]; return None if abs(c) < 1e-6 else ((q - p)[0] * v[1] - (q - p)[1] * v[0]) / c


for i, l in enumerate(lots): l["id"] = i; l["ends"] = (l["at"] - l["t"] * l["real"] * 0.5, fronts(l)[-1][0] + fronts(l)[-1][1] * fronts(l)[-1][3] * 0.5); l["left"] = l["right"] = -1; l["g0"], l["g1"] = -out_of(l["t"]), -out_of(fronts(l)[-1][1])
for b in blocks:		# neighbours, and which way the wall between them runs
	mine = [l for l in lots if l["block"] is b]
	for l in mine:
		if l["kind"] == "wedge": l["g0"] = unit(l["ends"][1] - l["ends"][0]); l["g1"] = -l["g0"]
	for l in mine:
		for m in mine:
			if m is l or np.hypot(*(l["ends"][1] - m["ends"][0])) > 0.06: continue
			l["right"], m["left"] = m["id"], l["id"]
			if l["kind"] == "wedge": m["g0"] = l["g1"]
			elif m["kind"] == "wedge": l["g1"] = m["g0"]
			else: g = -unit(out_of(fronts(l)[-1][1]) + out_of(m["t"])); l["g1"] = m["g0"] = g


def footprint(l, depth):
	"""Its corners, fronts first, against the clock on the map."""
	F = fronts(l); pts = [F[0][0] - F[0][1] * F[0][3] * 0.5]
	for q, t, w, real in F: pts.append(q + t * real * 0.5)
	if l["kind"] == "wedge": return np.array(pts)
	p0, p1 = pts[0], pts[-1]; n0, n1 = out_of(F[0][1]), out_of(F[-1][1]); a = depth / max(-(l["g0"] @ n0), 0.3); c = depth / max(-(l["g1"] @ n1), 0.3); s = crossing(p0, l["g0"], p1, l["g1"]); r = crossing(p1, l["g1"], p0, l["g0"])
	if s is not None and 0 < s <= a and 0 < r <= c + 1e-6: return np.array(pts + [p0 + l["g0"] * s])
	return np.array(pts + [p1 + l["g1"] * c, p0 + l["g0"] * a])
def across(P): return min(np.hypot(*(P[i] - P[i - 1])) for i in range(len(P)))


for l in lots:
	b = l["block"]; dice = b["dice"]; n = out_of(l["t"]); T = [q for q in towers if q["block"] is b]; far = 99.0; w = l["real"] * 0.5
	if l["kind"] == "wedge": l["depth"] = 0.0; l["poly"] = footprint(l, 0.0); continue
	want = dice.choice([8.3, 8.8, 9.6, 10.4, 11.2]) if l["kind"] == "house" else 8.25
	if l["kind"] == "house":
		for x in (-w + 0.1, 0.0, w - 0.1):
			p = l["at"] + l["t"] * x; z = np.arange(1.0, 60.0, 0.5); d = sample(B, p[None] - n[None] * z[:, None]); q = np.nonzero(d < 0)[0]; far = min(far, float(z[q[0]]) if len(q) else 99.0)
		if far < 40: want = min(want, far * 0.5 - 0.1)
	d = 2.6
	while d < want - 0.01:
		P = footprint(l, d + 0.2)
		if across(P) < 1.0 or any(boxes_meet(P, q["core"]) for q in T): break
		d += 0.2
	l["depth"] = d; l["poly"] = footprint(l, d)
	if d < 3.0: say("a house of only %.1f m on %s at %s" % (d, names[l["label"]][0], l["at"].round()))
for i, l in enumerate(lots):		# do two of them stand in each other?
	for m in lots[i + 1:]:
		if m["block"] is not l["block"] or np.hypot(*(l["at"] - m["at"])) > 30: continue
		k = 0
		while k < 40 and boxes_meet((l["poly"] - l["poly"].mean(0)) * 0.985 + l["poly"].mean(0), (m["poly"] - m["poly"].mean(0)) * 0.985 + m["poly"].mean(0)):
			big = l if l["depth"] >= m["depth"] and l["kind"] != "wedge" or m["kind"] == "wedge" else m
			if big["depth"] < 3.0: say("two houses in one place at", l["at"].round(), names[l["label"]][0], l["kind"], m["kind"]); break
			big["depth"] -= 0.2; big["poly"] = footprint(big, big["depth"]); k += 1
		if k >= 40:		# at the sharp end of a block neither gets out of the other's way by being less deep: a corner comes off
			for u, v in ((l, m), (m, l)):
				q = beside(u["poly"], v["poly"], {"house": 1, "corner": 2, "wedge": 3}[u["kind"]])
				if q is not None: u["poly"] = q; break


# ---- plots: a tower and the houses round it, or a handful of houses ----------------------------------------------------------------------------
plots = []
for b in blocks:
	T = [q for q in towers if q["block"] is b]; mine = [l for l in lots if l["block"] is b]
	if T: seeds = [{"at": q["at"], "t": q["t"], "tower": q} for q in T]
	else: seeds = []
	mids = np.array([l["at"] for l in mine])
	while True:			# further seeds where no other is near
		if seeds: d = np.min([np.hypot(*(mids - s["at"]).T) for s in seeds], 0)
		else: d = np.hypot(*(mids - mids.mean(0)).T) * 0 + 99.0
		if d.max() < 34.0: break
		c = mids.mean(0) if not seeds and np.ptp(mids @ np.linalg.svd(mids - mids.mean(0), full_matrices=False)[2][0]) < 62 else mids[int(np.argmax(d))]; seeds.append({"at": np.array(c, float), "t": np.array([1.0, 0.0]), "tower": None})
	for _ in range(6):
		k = np.argmin([np.hypot(*(mids - s["at"]).T) for s in seeds], 0)
		for i, s in enumerate(seeds):
			if s["tower"] is None and (k == i).any(): s["at"] = mids[k == i].mean(0)
	for i, s in enumerate(seeds): s["lots"] = [l for l, q in zip(mine, k) if q == i]; s["block"] = b; s["gaps"] = []; plots.append(s)
	for g in gaps:
		if g["block"] is b: mates = [s for s in plots if s["block"] is b]; min(mates, key=lambda s: np.hypot(*(s["at"] - g["at"])) - (99 if s["tower"] and g["kind"] in ("lift", "court") and np.hypot(*(s["at"] + s["tower"]["n"] * 15 - g["at"])) < 4 else 0))["gaps"].append(g)
plots = [p for p in plots if p["lots"] or p["tower"]]; print("plots: %d, houses in one: %d to %d" % (len(plots), min(len(p["lots"]) for p in plots), max(len(p["lots"]) for p in plots)))


# ---- crossings ---------------------------------------------------------------------------------------------------------------------------------
zebras = []
def zebra(piece, s, why):
	n = pieces[piece]["road"]; c, t = at(LINE[n], s, CLOSED[n]); zebras.append({"at": c, "t": t, "half": HALF[n], "piece": piece, "road": n, "s": s, "why": why})


for i, p in enumerate(pieces):
	long = p["b"] - p["a"]; ok = [e == "cross" for e in p["ends"]]
	if long < 24 and all(ok): ok[1 if i % 2 else 0] = False
	if ok[0] and long > 9: zebra(i, p["a"] + 0.4 + STRIPES * 0.5, "corner")
	if ok[1] and long > 9: zebra(i, p["b"] - 0.4 - STRIPES * 0.5, "corner")
wishes = [(LINE[n][e], n) for n in feet for e in (0, -1)] + [(np.array(g, float), "park") for g in GATES]
for q, why in wishes:			# where a lane or a way into the park comes out on a street
	best = None
	for i, p in enumerate(pieces):
		n = p["road"]; u, d = project(LINE[n], q, CLOSED[n]); full = lengths(LINE[n], CLOSED[n])[-1]
		for v in (u, u + full):
			if p["a"] + 6 < v < p["b"] - 6 and d < HALF[n] + 9 and (best is None or d < best[0]): best = (d, i, v)
	if best and not any(z["road"] == pieces[best[1]]["road"] and np.hypot(*(z["at"] - at(LINE[z["road"]], best[2], CLOSED[z["road"]])[0])) < 15 for z in zebras): zebra(best[1], best[2], why)
print("crossings: %d, of them %d in the middle of a street" % (len(zebras), sum(z["why"] != "corner" for z in zebras)))


# ---- the lanes: one round every island, clockwise, and one the other way round outside them all ---------------------------------------------------
driven = [n for n in cars if n not in QUIET]; keep = {n: (KEEP[HALF[n]] if n in HALF else 0.0) for n in driven}
lane = np.min([np.where((n == "Garden Avenue") & (roads[n][1] < 18.0), 60.0, roads[n][0]) - (keep[n] if n != "The Doughnut" else 0.0) for n in driven], 0); lane = np.where(hub < 11.0, -1.0, lane); loops = []
for c in contours(rounded(np.minimum(lane, 40.0), 7.6)):
	L = lengths(c, True)[-1]
	if L < 60 or c[:, 0].min() < BOX[0] + 3: continue			# the edge of the drawing is no lane
	P = even(simple(c, 0.02), 1.5, True)[::-1]; F = lengths(P, True); stops = []
	for zi, z in enumerate(zebras):
		q = P - z["at"]; u = q @ z["t"]; v = q @ out_of(z["t"]); hit = (np.abs(u) < STRIPES * 0.5) & (np.abs(v) < z["half"]) if False else (np.abs(u) < STRIPES * 0.5 + 0.8) & (np.abs(v) < z["half"])
		if hit.any(): w = int(np.argmin(np.where(np.abs(v) < z["half"], np.abs(u), 99.0))); stops.append((float((F[w] - STRIPES * 0.5 - 3.0) % F[-1]), zi))
	loops.append({"line": P, "long": float(F[-1]), "out": area(c) < 0, "stops": sorted(stops)})
print("lanes: %d, together %d m, the shortest %d m, stops %d" % (len(loops), sum(l["long"] for l in loops), min(l["long"] for l in loops), sum(len(l["stops"]) for l in loops)))


# ---- where cars are parked ---------------------------------------------------------------------------------------------------------------------
def mouth(n, e):
	"""Where a lane comes out on the kerb of a street."""
	L = LINE[n] if e == 0 else LINE[n][::-1]; s = 0.0
	while s < 14 and float(sample(K, at(L, s)[0])[0]) < 0.1: s += 0.25
	return at(L, s)[0]


spaces = []; mouths = [mouth(n, e) for n in feet for e in (0, -1)] + [np.array(g, float) for g in GATES] + [g["at"] for g in gaps]
for i, p in enumerate(pieces):
	n = p["road"]; half = HALF[n]; quiet = n in QUIET
	if half < 5.4 or n == "Bridge Street": continue
	for side in (-1, 1):
		s = p["a"] + (3.4 if quiet and p["ends"][0] != "cross" else 9.0); end = p["b"] - (3.4 if quiet and p["ends"][1] != "cross" else 9.0); dice = random.Random("%s %d %d" % (n, side, int(p["a"]))); row = 0; most = dice.choice([2, 3, 4])
		while s + 5.8 < end:
			c, t = at(LINE[n], s + 2.9, CLOSED[n]); q = out_of(t) * side; e = c + q * half; m = c + q * (half - 1.05)
			if abs(float(sample(K, e)[0])) > 0.06 or any(z["piece"] == i and abs(z["s"] - s - 2.9) < 6.6 for z in zebras) or any(np.hypot(*(e - w)) < 6.5 for w in mouths) or (n == "Garden Avenue" and s < 40): s += 1.0; row = 0; continue
			spaces.append({"at": m, "t": t if side > 0 else -t, "piece": i, "s": s + 2.9, "side": side, "q": q}); s += 5.8; row += 1		# they stand with the nose the way their side of the street goes
			if row >= most: s += dice.uniform(5.0, 11.0); row = 0; most = dice.choice([2, 3, 3, 4, 5])
print("places to park: %d" % len(spaces))


# ---- the coast ------------------------------------------------------------------------------------------------------------------------------------
shore = max((c for c in contours(np.where(crumbs > 0, -1.0, coast))), key=lambda c: abs(area(c))); shore = simple(shore, 0.03); shore = shore if area(shore) > 0 else shore[::-1]; round_ = lengths(shore, True)[-1]
flights = []; piers = []
for name, (x, y), r in JETTIES: u, d = project(shore, np.array([x, y], float), True); q, t = at(shore, u, True); e = unit(np.array([x, y]) - q); piers.append({"name": name, "at": np.array([x, y], float), "r": r, "from": q - e * 1.2, "to": np.array([x, y]) - e * (r - 0.6), "u": u})
def clear(q, u, r):
	return all(np.hypot(*(q - np.array(c, float))) > w for c, w in SHUT) and not (BEACH[0] - 14 < q[0] < BEACH[1] + 14 and q[1] > 150) and all(min(abs(u - p["u"]), round_ - abs(u - p["u"])) > r for p in piers)


cand = []
for u in np.arange(0.0, round_, 1.0):
	a, b = at(shore, u - 14.4, True)[0], at(shore, u + 14.4, True)[0]; t = unit(b - a); m = (a + b) * 0.5; line = np.array([at(shore, u + w, True)[0] for w in np.arange(-14.4, 14.5, 1.2)]) - m; dev = np.abs(line @ out_of(t)); q = at(shore, u, True)[0]
	if dev.max() < 0.95 and clear(q, u, 20): cand.append((float(dev.max()), float(u), a, b, t))
apart = lambda u, v: min(abs(u - v), round_ - abs(u - v))
for dev, u, a, b, t in sorted(cand, key=lambda c: (round(c[0], 1), c[1])):
	if all(apart(u, f["u"]) > 44 for f in flights): flights.append({"kind": "wall", "u": u, "a": a, "b": b, "t": t})
for f in flights:			# the wall is quite straight behind them
	F = lengths(shore, True)[:-1]; m = np.array([apart(v, f["u"]) < 14.4 for v in F]); i0 = np.nonzero(m)[0]
	if len(i0): shore = shore[~m]
	k = int(np.searchsorted(lengths(shore, True)[:-1], 0)); j = np.argmin(np.hypot(*(shore - f["a"]).T)); s_, _ = project(shore, f["a"], True); F2 = lengths(shore, True); j = int(np.searchsorted(F2, s_ - 1e-6)); shore = np.insert(shore, j, np.array([f["a"], f["b"]]), 0)
shore = shore[np.linalg.norm(np.roll(shore, -1, 0) - shore, axis=1) > 0.02]; round_ = lengths(shore, True)[-1]
for f in flights: f["at"] = (f["a"] + f["b"]) * 0.5; f["u"] = project(shore, f["at"], True)[0]
for p in piers: p["u"] = project(shore, p["at"], True)[0]
u = 0.0
while True:			# elsewhere they lead straight out from the wall
	have = sorted([f["u"] for f in flights] + [project(shore, np.array([x, 200.0]), True)[0] for x in range(BEACH[0], BEACH[1], 12)]); far = max(((b_ - a_) % round_, a_, b_) for a_, b_ in zip(have, have[1:] + [have[0] + round_]))
	if far[0] < 74: break
	best = None
	for v in np.arange(far[1] + 24, far[1] + far[0] - 24, 1.0):
		q, t = at(shore, v, True); e = out_of(t); w = near(shore, *[np.array([[k_]]) for k_ in (q + e * 15.0)], True, 20.0)[0, 0] if False else min(np.hypot(*(shore - (q + e * 14.0)).T)); bend = abs(float(at(shore, v - 2, True)[1] @ out_of(at(shore, v + 2, True)[1])))
		if clear(q, v, 16) and w > 7.5: cost = abs(v - far[1] - far[0] / 2) + bend * 60; best = min(best, (cost, float(v))) if best else (cost, float(v))
	if best is None: say("no steps for %d m along the coast" % far[0]); break
	q, t = at(shore, best[1] % round_, True); flights.append({"kind": "out", "u": best[1] % round_, "at": q, "t": t})
print("coast: %d m, steps along the wall %d, straight out %d" % (round_, sum(f["kind"] == "wall" for f in flights), sum(f["kind"] == "out" for f in flights)))
isles = [simple(c, 0.05) for c in contours(crumbs) if area(c) > 20]
inside_ = np.zeros(X.shape, bool)
def signed_(P): return signed(P, X, Y, 70.0)
coast = signed_(shore)


# ---- lamps: on posts along the kerb, turn about on both sides; on the walls of the lanes; round the squares; along the sea ---------------------------
lamps = []			# (where, which way its light looks, what it is: 0 post, 1 on a wall, 2 by the sea, 3 in a square)
for i, p in enumerate(pieces):
	n = p["road"]; half = HALF[n]
	if n == "Bridge Street": continue
	for side in (-1, 1):
		s = p["a"] + (5.2 if side > 0 else 17.0 if p["b"] - p["a"] > 40 else 5.2); end = p["b"] - 5.0
		while s < end:
			best = None
			for w in np.arange(-6, 6.1, 0.5):
				u = s + w
				if not p["a"] + 4 < u < p["b"] - 4: continue
				c, t = at(LINE[n], u, CLOSED[n]); q = out_of(t) * side; e = c + q * (half + 0.85)
				if any(z["piece"] == i and abs(z["s"] - u) < 2.6 for z in zebras) or any(np.hypot(*(c + q * half - m)) < 5.0 for m in mouths) or float(sample(K, e)[0]) < 0.6: continue
				if best is None or abs(w) < best[0]: best = (abs(w), u, e, q)
			if best: lamps.append((best[2], -best[3], 0)); s = best[1] + 26.0
			else: s += 13.0
for n in feet:
	L = LINE[n]; full = lengths(L)[-1]; s = 7.0; k = 0
	while s < full - 5:
		c, t = at(L, s); q = out_of(t) * (1 if k % 2 else -1); z = np.arange(HALF[n] - 0.6, HALF[n] + 1.2, 0.05); d = sample(B, c + q * z[:, None]); w = np.nonzero(d >= 0)[0]
		if len(w): lamps.append((c + q * z[w[0]], -q, 1)); s += 11.0; k += 1
		else: s += 2.0
for n in places:
	if n == "park": continue
	for c in contours(np.minimum(np.minimum(places[n], 40.0) - 2.6, K - 1.2)):
		if area(c) > 60:
			for q in even(simple(c, 0.05), 17.0, True): lamps.append((q, unit(places_mid := c.mean(0) - q), 3))
u = 6.0
while u < round_ - 8:
	q, t = at(shore, u, True); e = q - out_of(t) * 2.3
	if all(np.hypot(*(q - np.array(c, float))) > w * 0.7 for c, w in SHUT) and float(sample(K, e)[0]) > 1.5 and all(np.hypot(*(e - l[0])) > 12 for l in lamps[-400:] if l[2] == 0) and all(min(abs(u - f["u"]), round_ - abs(u - f["u"])) > 2.0 for f in flights + piers): lamps.append((e, -out_of(t), 2)); u += 24.0
	else: u += 3.0
print("lamps: %d (%s)" % (len(lamps), ", ".join("%d %s" % (sum(l[2] == k for l in lamps), n) for k, n in enumerate(("on posts", "on walls", "by the sea", "in squares")))))


# ---- ways to walk: closed lines, and where one goes over to another -------------------------------------------------------------------------------
walks = []
def walk(kind, line, who): walks.append({"kind": kind, "line": even(simple(line, 0.03), 2.0, True), "of": who})
soft = np.maximum(np.minimum(-B, 30.0), 0) if False else None
for b in blocks:
	d = near(b["poly"], X, Y, True, 12.0); F = np.where(np.array([[False]]) | (B > 0) & (d < 30), 1.0, 1.0); own_ = np.zeros(X.shape, bool); m = inside(b["poly"], X, Y); Q = np.where(m, d, -d); c = max(contours(Q, -2.0), key=lambda c: abs(area(c))); walk("block", c, b["id"])
outside = np.where(ring, -1.0, np.minimum(K - 2.2, coast - 3.4))
for c in contours(outside):
	if area(c) > 60: walk("shore", c, "sea")
for n in places:
	for c in contours(np.minimum(np.minimum(places[n], 40.0) - (6.0 if n == "fountain" else 3.0), K - 2.0)):
		if area(c) > 40: walk("park" if n == "park" else "square", c, n)
links = []
for zi, z in enumerate(zebras):
	ends = []
	for side in (-1, 1):
		e = z["at"] + out_of(z["t"]) * side * (z["half"] + 1.6); best = None
		for wi, w in enumerate(walks):
			d = np.hypot(*(w["line"] - e).T); i = int(np.argmin(d))
			if d[i] < 9.0 and (best is None or d[i] < best[0]): best = (float(d[i]), wi, i)
		ends.append(best)
	if None in ends: say("a crossing on %s at %s leads nowhere" % (z["road"], z["at"].round())); continue
	links.append([ends[0][1], ends[0][2], ends[1][1], ends[1][2], zi])
for i, w in enumerate(walks):			# where two of them pass each other without a street between them
	for j in range(i + 1, len(walks)):
		v = walks[j]["line"]; d = np.hypot(w["line"][:, None, 0] - v[None, :, 0], w["line"][:, None, 1] - v[None, :, 1]); near_ = d.min(1); k = d.argmin(1); last = -99
		for q in np.nonzero(near_ < 5.2)[0]:
			m = (w["line"][q] + v[k[q]]) * 0.5
			if q - last > 11 and float(sample(K, m)[0]) > 0.3 and float(sample(B, m)[0]) < -0.5: links.append([i, int(q), j, int(k[q]), -1]); last = q
print("ways to walk: %d, together %d m, links %d" % (len(walks), sum(lengths(w["line"], True)[-1] for w in walks), len(links)))
for i, w in enumerate(walks):
	if not any(i in (l[0], l[2]) for l in links): say("nobody comes to the way round", w["kind"], w["of"])



# ---- what is written down ------------------------------------------------------------------------------------------------------------------------
def quarter(q): return min(QUARTERS, key=lambda k: np.hypot(q[0] - k[1], q[1] - k[2]))[0]
for b in blocks: b["quarter"] = quarter(b["poly"].mean(0))
def flat(P): return [[r3(q[0]), r3(q[1])] for q in P]
def inner(p, q): t = p["t"]; d = np.asarray(q, float) - p["at"]; return [r3(d @ t), r3(d @ out_of(t))]		# in the frame of a plot: x along its front, z out to the street
def meet(H):
	"""Back corners of two houses that miss each other by less than 3 cm become one: else their walls lie in one another for that hair, and shimmer."""
	C = [(h, k) for h in H for k in range(len(h["fronts"]) + 1, len(h["poly"]))]
	for i, (h, k) in enumerate(C):
		for o, n in C[i + 1:]:
			if o is not h and 0.0 < math.dist(h["poly"][k], o["poly"][n]) < 0.03: o["poly"][n] = list(h["poly"][k])
def yaw_in(p, t): return r3((turn(t) - turn(p["t"]) + math.pi) % (2 * math.pi) - math.pi)
def the_street(l): n = names[l][0]; return {"fountain": "Fountain Square", "park": "Central Snack", "pickle": "Pickle Square", "herring": "Herring Square", "palette": "Palette Square", "corner": "Cheese Corner"}.get(n, n)


def plan():
	O = {"v": 24, "middle": [CX, CZ]}
	O["roads"] = [{"name": n, "kind": KIND[n], "half": HALF[n], "closed": CLOSED[n], "line": [world(q) for q in simple(LINE[n], 0.04, CLOSED[n])]} for n in LINE]
	O["pieces"] = [{"road": list(LINE).index(p["road"]), "a": r3(p["a"]), "b": r3(p["b"])} for p in pieces]
	O["blocks"] = [{"quarter": b["quarter"], "poly": [world(q) for q in simple(b["poly"], 0.05)]} for b in blocks]
	O["plots"] = []
	for p in plots:
		T = p["tower"]; b = p["block"]; q = {"block": b["id"], "at": world(p["at"]), "yaw": r3(turn(p["t"])), "quarter": b["quarter"], "houses": [], "gaps": []}
		if T: o = T["o"]; q["tower"] = {**{k: o[k] for k in ("idx", "kind", "h", "pad", "lift", "star")}, "was": o["id"], "wide": r3(o["wide"] * T["size"]), "deep": r3(o["deep"] * T["size"]), "back": r3(T["back"])}
		for l in p["lots"]: q["houses"].append({"id": l["id"], "kind": l["kind"], "fronts": [inner(p, f[0]) + [yaw_in(p, f[1]), f[2], r3(f[3])] for f in fronts(l)], "poly": [inner(p, c) for c in l["poly"]], "depth": r3(l["depth"]), "left": l["left"], "right": l["right"], "street": the_street(l["label"]), "side": l["side"], "s": r3(l["s"])})
		meet(q["houses"])
		for g in p["gaps"]: q["gaps"].append({"kind": g["kind"], "at": inner(p, g["at"]), "yaw": yaw_in(p, g["t"]), "w": r3(g["real"]), "street": the_street(g["label"])})
		O["plots"].append(q)
	O["zebras"] = [{"at": world(z["at"]), "yaw": r3(turn(z["t"])), "half": z["half"], "piece": z["piece"], "s": r3(z["s"])} for z in zebras]
	O["lanes"] = [{"line": [world(q) for q in simple(l["line"], 0.03)], "out": l["out"], "stops": l["stops"]} for l in loops]
	for l, o in zip(loops, O["lanes"]):			# the distances again, along the line that is written down
		Q = np.array(o["line"]) - (CX, CZ); o["stops"] = sorted([r3((project(Q, at(l["line"], s, True)[0], True)[0])), z] for s, z in l["stops"])
	O["spaces"] = [world(q["at"]) + [r3(turn(q["t"])), q["piece"]] for q in spaces]
	O["walks"] = [{"kind": w["kind"], "of": w["of"], "line": [world(q) for q in w["line"]]} for w in walks]; O["links"] = links
	O["shore"] = [world(q) for q in shore]; O["isles"] = [[world(q) for q in c] for c in isles]
	O["flights"] = [{"kind": f["kind"], "at": world(f["at"]), "yaw": r3(turn(f["t"]))} for f in flights]
	O["lamps"] = [world(l[0]) + [r3(math.atan2(l[1][0], l[1][1])), l[2]] for l in lamps]
	O["piers"] = [{"name": p["name"], "at": world(p["at"]), "r": p["r"], "from": world(p["from"]), "to": world(p["to"])} for p in piers]
	O["places"] = {n: [world(q) for q in simple(max(contours(np.minimum(places[n], 40.0)), key=lambda c: abs(area(c))), 0.05)] for n in places}; O["gates"] = [world(g) for g in GATES]; O["fountain"] = world((30.0, 25.0)); O["beach"] = []
	for x in range(BEACH[0] + 9, BEACH[1] - 6, 14): q, t = at(shore, project(shore, np.array([x, 196.0]), True)[0], True); O["beach"].append(world(q + out_of(t) * 20.5) + world(q - out_of(t) * 3.0))		# where one wades ashore, and the dry end of that way
	O["hall"] = world(HALL); O["ring"] = world(DOUGHNUT[:2]) + list(DOUGHNUT[2:])
	return O


def way():
	"""For every place of the grid the street it belongs to: how far along, how far across, which street, which piece of it. Whatever lies beyond the end of a street belongs to the one it runs into: along its own line nothing goes on there, and the paving opposite would be drawn out into stripes."""
	def beyond(n): full = lengths(LINE[n], CLOSED[n])[-1]; return np.zeros(X.shape, bool) if CLOSED[n] else (roads[n][1] < 1e-3) | (roads[n][1] > full - 1e-3)
	order = list(LINE); best = np.full(X.shape, 1e9); along, over = np.zeros(X.shape), np.zeros(X.shape); which = np.full(X.shape, 255, np.uint8)
	for n in cars:
		if n == "The Doughnut": continue
		d, s_, w, half, _ = roads[n]; d_ = d - half + np.where(beyond(n), 1e3, 0.0); m = d_ < best - 1e-6; best = np.where(m, d_, best); along = np.where(m, s_, along); over = np.where(m, d * w, over); which = np.where(m, order.index(n), which)
	for n in reversed(feet): d, s_, w, half, _ = roads[n]; m = (d < half + 0.6) & (K > -0.02) & ~beyond(n); along = np.where(m, s_, along); over = np.where(m, d * w, over); which = np.where(m, order.index(n), which)
	piece = np.full(X.shape, 255, np.uint8)
	for i, p in enumerate(pieces): n = order.index(p["road"]); full = lengths(LINE[p["road"]], CLOSED[p["road"]])[-1]; m = (which == n) & (((along >= p["a"]) & (along <= p["b"])) | ((along + full >= p["a"]) & (along + full <= p["b"]) if CLOSED[p["road"]] else False)); piece[m] = i
	return along, over, which, piece


if __name__ == "__main__":
	O = plan(); json.dump(O, open(os.path.join(ROOT, "data", "city_dress", "plan.json"), "w"), separators=(",", ":")); along, over, which, piece = way(); os.makedirs(os.path.join(ROOT, ".godot", "city_build"), exist_ok=True)
	np.savez(os.path.join(ROOT, ".godot", "city_build", "survey.npz"), K=K.astype(np.float32), B=B.astype(np.float32), coast=coast.astype(np.float32), crumbs=crumbs.astype(np.float32), along=along.astype(np.float32), over=over.astype(np.float32), which=which, piece=piece, park=places["park"].astype(np.float32), **{"place_" + n: places[n].astype(np.float32) for n in places if n != "park"}); print("written: %d kB" % (os.path.getsize(os.path.join(ROOT, "data", "city_dress", "plan.json")) // 1024))
	P = np.ones(X.shape + (3,)) * np.array([38, 56, 73.0]); P[coast > 0] = (203, 194, 170); P[crumbs > 0] = (190, 180, 150); P[(K < 0) & (coast > 0)] = (84, 90, 96)
	for n in feet: P[(roads[n][0] < HALF[n]) & (coast > 0) & (K > 0)] = (214, 170, 120)
	for n in places: P[(places[n] > 0) & (coast > 0) & (K > 0)] = (104, 142, 82) if n == "park" else (222, 196, 150)
	P[B > 0] = (150, 132, 112)
	tone = [(178, 96, 74), (196, 130, 84), (160, 110, 120), (120, 120, 150), (200, 160, 90), (150, 90, 60), (140, 140, 110)]
	def shape(poly, c): m = inside(poly, X, Y); P[m] = c
	for l in lots: shape(l["poly"], tone[l["id"] % 7])
	for T in towers: h = T["o"]["h"]; v = 90 + min(h, 200) * 0.8; shape(T["rect"], (v, v, v + 10))
	for z in zebras: P[(np.abs((X - z["at"][0]) * z["t"][0] + (Y - z["at"][1]) * z["t"][1]) < STRIPES / 2) & (np.abs((X - z["at"][0]) * -z["t"][1] + (Y - z["at"][1]) * z["t"][0]) < z["half"])] = (230, 226, 210)
	for l in loops: P[near(l["line"], X, Y, True, 2.0) < 0.4] = (250, 210, 60) if not l["out"] else (120, 220, 250)
	for q in spaces: shape(rect(q["at"], q["t"], -2.4, 2.4, -0.95, 0.95), (90, 170, 220))
	for f in flights: P[np.hypot(X - f["at"][0], Y - f["at"][1]) < 3.0] = (255, 120, 40) if f["kind"] == "wall" else (255, 200, 40)
	for w in walks: P[near(w["line"], X, Y, True, 2.0) < 0.3] = (120, 255, 160)
	for p in piers: P[np.hypot(X - p["at"][0], Y - p["at"][1]) < p["r"]] = (180, 150, 110); P[near(np.array([p["from"], p["to"]]), X, Y, False, 4.0) < 1.7] = (180, 150, 110)
	for l in lamps: P[np.hypot(X - l[0][0], Y - l[0][1]) < 0.9] = (255, 250, 160)
	for q in posts: P[np.hypot(X - q["at"][0], Y - q["at"][1]) < 1.0] = (255, 60, 200)
	for T in towers: write(P, T["at"][0], T["at"][1], T["idx"], (255, 255, 120), 2)
	for b in blocks: write(P, b["mid"][0], b["mid"][1] + 7, "B%d" % b["id"], (255, 255, 255), 1)
	png(sys.argv[1] if len(sys.argv) > 1 else "survey.png", np.clip(P, 0, 255).astype(np.uint8)); print("%d warnings" % len(warn))
