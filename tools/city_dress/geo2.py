"""Lines and areas on a flat map, for the plan of the city: outlines of fields, simpler lines, lines beside lines. Plain numpy. x to the east, y to the south, as seen from above."""
import math
import numpy as np
from plan_city import BOX, STEP

CASES = {1: [(3, 0)], 2: [(0, 1)], 3: [(3, 1)], 4: [(1, 2)], 5: [(3, 0), (1, 2)], 6: [(0, 2)], 7: [(3, 2)], 8: [(2, 3)], 9: [(2, 0)], 10: [(0, 1), (2, 3)], 11: [(2, 1)], 12: [(1, 3)], 13: [(1, 0)], 14: [(0, 3)]}


def contours(F, level=0.0, least=8, x0=BOX[0], y0=BOX[2], h=STEP):
	"""The closed lines where F passes the level. What is higher lies on the left of whoever walks along them (north up): round an area against the clock, round a hole with it."""
	G = np.array(F, float) - level; G[np.abs(G) < 1e-9] = 1e-9; G[0, :] = np.minimum(G[0, :], -1e-3); G[-1, :] = np.minimum(G[-1, :], -1e-3); G[:, 0] = np.minimum(G[:, 0], -1e-3); G[:, -1] = np.minimum(G[:, -1], -1e-3)
	s = G > 0; H, W = G.shape; code = s[:-1, :-1] * 1 + s[:-1, 1:] * 2 + s[1:, 1:] * 4 + s[1:, :-1] * 8; J, I = np.nonzero((code > 0) & (code < 15)); nxt = {}
	for j, i, c in zip(J.tolist(), I.tolist(), code[J, I].tolist()):
		E = (2 * (j * W + i), 2 * (j * W + i + 1) + 1, 2 * ((j + 1) * W + i), 2 * (j * W + i) + 1)
		for a, b in CASES[c]: nxt[E[a]] = E[b]
	out = []
	while nxt:
		start, e = next(iter(nxt.items())); del nxt[start]; loop = [start]
		while e != start and e in nxt: loop.append(e); e = nxt.pop(e)
		if len(loop) < least: continue
		k = np.array(loop); n = k // 2; j, i = n // W, n % W; up = k % 2; g0 = G[j, i]; g1 = np.where(up == 1, G[np.minimum(j + 1, H - 1), i], G[j, np.minimum(i + 1, W - 1)]); t = g0 / (g0 - g1); out.append(np.stack([x0 + (i + np.where(up == 1, 0, t)) * h, y0 + (j + np.where(up == 1, t, 0)) * h], 1))
	return out


def area(P): x, y = P[:, 0], P[:, 1]; return -0.5 * float(np.sum(x * np.roll(y, -1) - np.roll(x, -1) * y))		# more than nothing when it goes against the clock
def lengths(P, closed=False): Q = np.vstack([P, P[:1]]) if closed else P; return np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(Q, axis=0), axis=1))])


def simple(P, tol=0.02, closed=True):
	"""As few points as will do (Douglas and Peucker)."""
	P = np.asarray(P, float)
	if len(P) < 4: return P
	if closed: far = int(np.argmax(np.linalg.norm(P - P[0], axis=1))); a = _peucker(P[:far + 1], tol); b = _peucker(np.vstack([P[far:], P[:1]]), tol); return np.vstack([a[:-1], b[:-1]])
	return _peucker(P, tol)


def _peucker(P, tol):
	keep = np.zeros(len(P), bool); keep[[0, -1]] = True; todo = [(0, len(P) - 1)]
	while todo:
		a, b = todo.pop()
		if b - a < 2: continue
		d = P[b] - P[a]; n = np.hypot(*d); q = P[a + 1:b] - P[a]; e = np.abs(d[0] * q[:, 1] - d[1] * q[:, 0]) / n if n > 1e-9 else np.hypot(q[:, 0], q[:, 1]); i = int(np.argmax(e))
		if e[i] > tol: keep[a + 1 + i] = True; todo += [(a, a + 1 + i), (a + 1 + i, b)]
	return P[keep]


def at(P, s, closed=False):
	"""Where one is after s metres along a line, and which way it goes there."""
	Q = np.vstack([P, P[:1]]) if closed else np.asarray(P, float); d = lengths(Q); s = s % d[-1] if closed else min(max(s, 0.0), d[-1]); i = min(max(int(np.searchsorted(d, s, 'right')) - 1, 0), len(Q) - 2)
	while i < len(Q) - 2 and d[i + 1] - d[i] < 1e-9: i += 1
	e = Q[i + 1] - Q[i]; n = np.hypot(*e); return Q[i] + e * ((s - d[i]) / n), e / n


def part(P, s0, s1):
	"""The piece of an open line from s0 to s1."""
	d = lengths(P); m = (d > s0 + 1e-6) & (d < s1 - 1e-6); return np.vstack([at(P, s0)[0][None], P[m], at(P, s1)[0][None]])


def project(P, q, closed=False):
	"""How far along a line the place lies that is nearest to q, and how near that is."""
	Q = np.vstack([P, P[:1]]) if closed else np.asarray(P, float); a, b = Q[:-1], Q[1:]; e = b - a; n2 = np.maximum((e ** 2).sum(1), 1e-12); t = np.clip(((q - a) * e).sum(1) / n2, 0, 1); d = np.hypot(*(a + e * t[:, None] - q).T); i = int(np.argmin(d)); return float(lengths(Q)[i] + t[i] * math.sqrt(n2[i])), float(d[i])


def beside(P, off, closed=True, most=3.0):
	"""The same line so far to its right (outside of an area that lies on its left), mitred at its corners."""
	P = np.asarray(P, float); m = mitres(P, closed, most); return P + m * off


def mitres(P, closed=True, most=3.0):
	a = P - np.roll(P, 1, 0); b = np.roll(P, -1, 0) - P
	if not closed: a[0] = b[0]; b[-1] = a[-1]
	a /= np.maximum(np.hypot(*a.T), 1e-9)[:, None]; b /= np.maximum(np.hypot(*b.T), 1e-9)[:, None]; na = np.stack([-a[:, 1], a[:, 0]], 1); nb = np.stack([-b[:, 1], b[:, 0]], 1); n = na + nb; l = np.maximum(np.hypot(*n.T), 1e-9)[:, None]; n = n / l; c = np.maximum((n * nb).sum(1), 1.0 / most)[:, None]; return n / c


def sample(F, p, x0=BOX[0], y0=BOX[2], h=STEP):
	"""A field at places between its points."""
	p = np.atleast_2d(np.asarray(p, float)); u = np.clip((p[:, 0] - x0) / h, 0, F.shape[1] - 1.001); v = np.clip((p[:, 1] - y0) / h, 0, F.shape[0] - 1.001); i = u.astype(int); j = v.astype(int); a = u - i; b = v - j
	return F[j, i] * (1 - a) * (1 - b) + F[j, i + 1] * a * (1 - b) + F[j + 1, i] * (1 - a) * b + F[j + 1, i + 1] * a * b


def even(P, step, closed=False):
	"""The line again, with a point every so many metres."""
	Q = np.vstack([P, P[:1]]) if closed else P; d = lengths(Q); n = max(int(round(d[-1] / step)), 1); s = np.linspace(0, d[-1], n + 1); r = np.stack([np.interp(s, d, Q[:, k]) for k in (0, 1)], 1); return r[:-1] if closed else r


def boxes_meet(a, b):
	"""Do two turned rectangles (4 corners each) overlap?"""
	for P, Q in ((a, b), (b, a)):
		for i in range(len(P)):
			e = P[(i + 1) % len(P)] - P[i]; n = np.array([-e[1], e[0]]); u, v = P @ n, Q @ n
			if u.max() <= v.min() + 1e-9 or v.max() <= u.min() + 1e-9: return False
	return True


def beside(P, Q, fronts=1):
	"""P without what stands in Q: cut along that side of Q which leaves the most of it and none of its fronts touched. None if there is no such side."""
	best = None
	for i in range(len(Q)):
		o = Q[i]; e = Q[(i + 1) % len(Q)] - o; e = e / np.hypot(*e); n = np.array([-e[1], e[0]]); n = -n if ((Q.mean(0) - o) @ n) > 0 else n; d = (P - o) @ n		# n leads out of Q
		if d[:fronts + 1].min() < -0.02: continue
		R = []
		for j in range(len(P)):
			k = (j + 1) % len(P)
			if d[j] >= -1e-6: R.append(P[j])
			if (d[j] > 1e-6) != (d[k] > 1e-6) and abs(d[j]) > 1e-6 and abs(d[k]) > 1e-6: R.append(P[j] + (P[k] - P[j]) * d[j] / (d[j] - d[k]))
		R = np.array(R); a = abs(area(R)) if len(R) > 2 else 0.0
		if best is None or a > best[0]: best = (a, R)
	return None if best is None else best[1]


def holds(P, p):
	"""Is a place inside an outline?"""
	x, y = P[:, 0], P[:, 1]; u, v = np.roll(x, -1), np.roll(y, -1); m = (y > p[1]) != (v > p[1]); return bool(np.count_nonzero(m & (p[0] < (u - x) * (p[1] - y) / np.where(m, v - y, 1.0) + x)) % 2)
