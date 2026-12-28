"""The noises of New Nibbling: assets/sounds/city_*.ogg. No recording, no music and no generator: like those of tools/landfill/sounds.py they are worked out from pulses, noise, filters and echoes.
Blender -b --factory-startup -P tools/city_dress/sounds.py [-- folder for .wav copies [only these names …]]"""
import os, sys, wave
import numpy as np
import aud
SR = 44100; ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); rng = np.random.default_rng(2424)


def span(s): return int(s * SR)
def line(n, *points): x = np.linspace(0, 1, n); p = np.array(points, float); i = np.clip(np.searchsorted(p[:, 0], x, side='right') - 1, 0, len(p) - 2); t = np.clip((x - p[i, 0]) / np.maximum(p[i + 1, 0] - p[i, 0], 1e-9), 0, 1); t = t * t * (3 - 2 * t); return p[i, 1] * (1 - t) + p[i + 1, 1] * t
def band(x, a, b, o=2):		# soft edges, no phase to speak of
	f = np.fft.rfftfreq(len(x), 1 / SR); k = np.ones_like(f)
	if a: k *= 1 / np.sqrt(1 + (a / np.maximum(f, 1e-3)) ** (2 * o))
	if b: k *= 1 / np.sqrt(1 + (f / b) ** (2 * o))
	return np.fft.irfft(np.fft.rfft(x) * k, len(x))
def hiss(n): return rng.standard_normal(n)
def slow(n, hz): x = band(hiss(n + SR), 0, hz)[SR // 2:SR // 2 + n]; return x / max(x.std(), 1e-9)
def norm(x): return x / max(np.abs(x).max(), 1e-9)
def ring(x, f, q):		# a resonance that can move while it sounds
	f = np.broadcast_to(np.asarray(f, float), x.shape); g = np.tan(np.pi * np.clip(f, 20, 9000) / SR); k = 1 / q; a = 1 / (1 + g * (g + k)); y = np.empty_like(x); s1 = s2 = 0.0; X, G, A = x.tolist(), g.tolist(), a.tolist()
	for i in range(len(X)): v3 = X[i] - s2; v1 = A[i] * s1 + A[i] * G[i] * v3; v2 = s2 + G[i] * v1; s1 = 2 * v1 - s1; s2 = 2 * v2 - s2; y[i] = v1 * k
	return y
def mouth(x, *formants):		# a mouth that stands still: (where, how wide, how loud) of each hump
	f = np.maximum(np.fft.rfftfreq(len(x), 1 / SR), 1.0); k = sum(a * np.exp(-0.5 * (np.log2(f / c) / w) ** 2) for c, w, a in formants); return np.fft.irfft(np.fft.rfft(x) * k, len(x))
def lips(f0, open_=.36): p = (np.cumsum(f0) / SR) % 1; return np.where(p < open_, np.sin(np.pi * p / open_) ** 2, 0) - open_ * .5
def thump(f, secs, drop=2.0): n = span(secs); u = np.arange(n) / SR; return np.sin(2 * np.pi * np.cumsum(f * (1 + (drop - 1) * np.exp(-u * 30))) / SR) * np.exp(-u / (secs * .22)) * np.minimum(u / .004, 1)
def click(secs, a, b, die): n = span(secs); u = np.arange(n) / SR; return norm(band(hiss(n), a, b)) * np.exp(-u / die) * np.minimum(u / .0008, 1)
def bell(secs, parts, die): m = span(secs); t = np.arange(m) / SR; return sum(k * np.sin(2 * np.pi * f * t + i) * np.exp(-t / (die * r)) for i, (f, k, r) in enumerate(parts)) * np.minimum(t / .0015, 1)
def room(x, secs=.6, dark=2500, wet=.25): n = span(secs); h = band(hiss(n) * np.exp(-np.linspace(0, 6.9, n)), 0, dark); h /= np.sqrt((h * h).sum()); m = len(x) + n; y = np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(h, m), m) * wet; y[:len(x)] += x; return y
def put(secs, *parts):
	y = np.zeros(span(secs))
	for s, at, k in parts: i = span(at); m = min(len(s), len(y) - i); y[i:i + m] += s[:m] * k
	return y
def round_(n, *parts):		# the same, but what does not fit at the end comes in again at the beginning
	y = np.zeros(n)
	for s, at, k in parts: i = (span(at) + np.arange(len(s))) % n; np.add.at(y, i, s * k)
	return y
def endless(n, f): m = span(1.2); x = f(n + m); r = np.sqrt(np.linspace(0, 1, m)); y = x[:n].copy(); y[:m] = y[:m] * r + x[n:] * r[::-1]; return y		# the end runs into the beginning


made = {}
def keep(name, x, peak=.8, top=8000, loop=False):
	x = band(np.asarray(x, float), 28, top); x = np.tanh(norm(x) * 1.3) / np.tanh(1.3)
	if not loop: f = min(1800, len(x) // 5); x[-f:] *= np.linspace(1, 0, f) ** 2; x[:40] *= np.linspace(0, 1, 40)
	made[name] = norm(x) * peak


# ---- at the door ------------------------------------------------------------------------------------------------------------------------------------------
bar = lambda f, die: bell(1.3, [(f, 1, 1), (f * 2.76, .30, .45), (f * 5.40, .12, .25), (f * 1.003, .5, 1)], die)
keep('city_bell', room(put(1.7, (bar(659, .42), 0, 1), (bar(523, .5), .40, 1)), .5, 5000, .15), .42, 9000)
n = span(.55); z = lips(97 * (1 + .02 * slow(n, 30)), .5); keep('city_buzz', mouth(z, (420, .5, .8), (1250, .35, 1), (2700, .3, .5)) * (1 + .3 * np.sign(np.sin(2 * np.pi * 48 * np.arange(n) / SR))) * line(n, (0, 0), (.03, 1), (.93, 1), (1, 0)), .42, 6000)
hit = put(.2, (thump(178, .14, 1.6), 0, 1), (click(.06, 350, 1900, .012), 0, .8)); keep('city_knock', room(put(.8, (hit, 0, 1), (hit, .17, .8), (hit, .34, 1)), .35, 1800, .2), .62, 4000)
n = span(.75); f0 = line(n, (0, 26), (.3, 64), (.6, 42), (1, 88)) * (1 + .06 * slow(n, 14)); z = lips(f0, .12); creak = (ring(z, line(n, (0, 560), (.5, 880), (1, 700)), 9) + .7 * ring(z, line(n, (0, 1300), (.6, 1750), (1, 1500)), 11) + .35 * ring(z, 2900, 9)) * line(n, (0, 0), (.1, 1), (.85, .8), (1, 0))
keep('city_door', room(put(1.35, (norm(creak), 0, .55), (thump(74, .3, 1.8), .86, 1), (click(.1, 200, 2600, .02), .86, .7)), .45, 1900, .2), .6, 5000)
flap = lambda k: put(.2, (bell(.2, [(940 * k, 1, 1), (1510 * k, .7, .7), (2380 * k, .5, .5), (3900 * k, .2, .3)], .035), 0, .8), (click(.03, 900, 6000, .006), 0, .7)); keep('city_flap', room(put(.5, (flap(1), 0, .7), (flap(.93), .13, 1), (flap(1.05), .19, .3)), .3, 3000, .15), .45, 8000)

# ---- voices behind it -------------------------------------------------------------------------------------------------------------------------------------
VOWELS = [(720, 1150, 2500), (440, 1900, 2600), (310, 2250, 2900), (500, 900, 2500), (340, 760, 2300), (600, 1700, 2500)]
def speak(secs, f0, wild=.18, first=0.0):		# somebody says something. One does not catch what
	out = []; t = first; f = f0
	while t < secs:
		d = float(rng.uniform(.10, .24)); n = span(d); f = f0 * np.exp(rng.normal(0, wild)); a, b, c = VOWELS[rng.integers(6)]; z = lips(line(n, (0, f), (.5, f * float(rng.uniform(.9, 1.15))), (1, f * .92)), .4); out.append((mouth(z, (a, .22, 1), (b, .16, .55), (c, .14, .25)) * line(n, (0, 0), (.25, 1), (.7, .8), (1, 0)), t, float(rng.uniform(.6, 1)))); t += d * float(rng.uniform(.75, 1.15)) + (float(rng.uniform(.12, .4)) if rng.random() < .16 else 0)
	return out
keep('city_mumble', band(put(1.75, *speak(1.5, 175, .22)), 330, 2600, 3), .5, 4000); keep('city_grumble', room(band(put(1.5, *speak(1.25, 98, .15)), 90, 900, 2), .3, 900, .3), .62, 1600)
n = span(.8); f0 = line(n, (0, 470), (.22, 740), (.62, 640), (1, 400)) * (1 + .012 * slow(n, 9)); z = lips(f0, .3); keep('city_meow', room((ring(z, line(n, (0, 620), (.3, 1500), (.7, 1100), (1, 560)), 4) + .5 * ring(z, line(n, (0, 1900), (.35, 2700), (1, 1700)), 6)) * line(n, (0, 0), (.12, 1), (.7, .75), (1, 0)), .3, 3500, .15), .55, 7000)
def bark(k): n = span(.2); f0 = line(n, (0, 260 * k), (.25, 330 * k), (1, 130 * k)); z = lips(f0, .42) + .16 * hiss(n); return mouth(z, (560 * k, .35, 1), (1250 * k, .25, .7), (2600 * k, .3, .25)) * line(n, (0, 0), (.08, 1), (.45, .7), (1, 0))
keep('city_woof', room(put(.75, (norm(bark(1)), 0, 1), (norm(bark(.94)), .31, .9)), .4, 2200, .2), .6, 5000)
n = span(.95); u = np.arange(n) / SR; f0 = line(n, (0, 300), (.2, 365), (1, 270)) * (1 + .07 * np.sin(2 * np.pi * 8.5 * u)); keep('city_bleat', mouth(lips(f0, .3), (760, .25, 1), (1750, .2, .7), (3000, .2, .3)) * (.45 + .55 * (np.sin(2 * np.pi * 8.5 * u) > -.35)) * line(n, (0, 0), (.08, 1), (.75, .8), (1, 0)), .5, 6000)
n = span(1.05); out_ = norm(ring(hiss(n), 210, 3) * (.5 + .5 * np.sign(np.sin(2 * np.pi * np.cumsum(line(n, (0, 24), (.6, 31), (1, 22))) / SR)))) * line(n, (0, 0), (.3, .8), (.8, 1), (1, 0)); m = span(.9); in_ = norm(np.sin(2 * np.pi * np.cumsum(line(m, (0, 780), (.5, 900), (1, 610))) / SR) * .5 + band(hiss(m), 500, 1600) * .4) * line(m, (0, 0), (.25, 1), (1, 0)); keep('city_snore', room(put(2.4, (out_, 0, 1), (in_, 1.2, .30)), .4, 1400, .25), .55, 3500)

# ---- on the pavement --------------------------------------------------------------------------------------------------------------------------------------
tin = lambda k: bell(.5, [(392 * k, 1, 1), (655 * k, .8, .8), (1088 * k, .7, .6), (1790 * k, .5, .4), (2720 * k, .35, .3)], .085); keep('city_lid', room(put(1.1, *[(tin(1 + .02 * i), t, .92 ** (i * 2)) for i, t in enumerate((0, .19, .34, .455, .545, .61, .66, .70, .73))], (click(.05, 700, 6000, .01), 0, .8)), .4, 3500, .15), .55, 8000)
n = span(1.05); g = np.zeros(n); i = rng.integers(0, n, 2600); g[i] = rng.normal(0, 1, 2600) * rng.uniform(.2, 1, 2600) ** 2; r = band(g, 1100, 6500); r = np.tanh(r / (r.std() * 1.5)); keep('city_rustle', (r + .22 * norm(band(hiss(n), 900, 4200))) * np.clip(.62 + .5 * slow(n, 6), .10, 1.6) * line(n, (0, 0), (.06, 1), (.75, .8), (1, 0)), .55, 9000)		# a bag is crumpled: very many small cracks, none of them loud
n = span(.95); u = np.arange(n) / SR; strike = np.abs(np.sin(2 * np.pi * 12.5 * u)) ** 6; bells = sum(k * np.sin(2 * np.pi * f * u + i) for i, (f, k) in enumerate(((1065, 1), (1340, .9), (2720, .3), (3390, .3), (4800, .12)))); keep('city_ring', room(put(2.4, (bells * (.35 + .65 * strike) * line(n, (0, 0), (.02, 1), (.8, 1), (1, 0)), 0, 1), (bells * (.35 + .65 * strike) * line(n, (0, 0), (.02, 1), (.8, 1), (1, 0)), 1.25, 1)), .3, 5000, .1), .34, 8000)
coin = bell(.5, [(2910, 1, 1), (4730, .7, .7), (6900, .35, .5), (3480, .3, .6)], .12); keep('city_coin', put(.9, (coin, 0, 1), (coin, .16, .6), (coin, .27, .4), (coin, .34, .25)), .34, 9500)
clap = lambda: click(.05, 800, 3600, .0075) * float(rng.uniform(.5, 1)); claps = []
for i in range(9):
	t = float(rng.uniform(0, .25)); r = float(rng.uniform(.19, .25))
	while t < 2.0: claps.append((clap(), t, 1 if t < 1.5 else (2.05 - t) / .55)); t += r * float(rng.uniform(.92, 1.08))
keep('city_clap', room(put(2.15, *claps), .5, 3500, .25), .5, 7000)
n = span(.09); beep = lambda f, d=.075: np.sign(np.sin(2 * np.pi * f * np.arange(span(d)) / SR)) * line(span(d), (0, 0), (.06, 1), (.8, .8), (1, 0)); keep('city_blip', put(.85, *[(beep(f), i * .085, .7) for i, f in enumerate((392, 740, 523, 988, 440, 831, 1175, 1568))]), .28, 6000)
n = span(.9); f0 = line(n, (0, 880), (.35, 420), (1, 90)); keep('city_over', np.sign(np.sin(2 * np.pi * np.cumsum(f0 * (1 + .06 * np.sign(np.sin(2 * np.pi * 14 * np.arange(n) / SR)))) / SR)) * line(n, (0, 1), (.85, .8), (1, 0)), .28, 5000)
tick = lambda k: put(.12, (bell(.1, [(1900 * k, 1, 1), (3100 * k, .6, .6)], .012), 0, 1), (click(.02, 900, 5000, .004), 0, .8)); keep('city_tick', room(put(2.0, *[(tick(1 if i % 2 == 0 else .8), i * .5, 1) for i in range(4)]), .3, 2500, .2), .4, 7000)

# ---- to play with -----------------------------------------------------------------------------------------------------------------------------------------
C = 261.63; keep('city_key', put(1.7, (bell(1.7, [(C * k * np.sqrt(1 + .0004 * k * k), a, 1 / (1 + .42 * (k - 1))) for k, a in zip(range(1, 9), (1, .62, .40, .26, .16, .10, .06, .04))], .62), 0, 1), (click(.02, 500, 4000, .004), 0, .18)), .55, 7000)
n = span(.95); u = np.arange(n) / SR; f0 = C / 2 * (1 + .004 * np.sin(2 * np.pi * 5.2 * u)); p = 2 * np.pi * np.cumsum(f0) / SR; keep('city_pipe', room((sum(a * np.sin(p * k) for k, a in ((1, 1), (3, .34), (5, .16), (7, .07), (2, .10))) + .30 * norm(ring(hiss(n), C * 1.5, 3))) * line(n, (0, 0), (.07, 1), (.7, .85), (1, 0)), .6, 1800, .25), .55, 5000)
n = span(.7); u = np.arange(n) / SR; f0 = (205 * np.exp(-u * 1.1) + 14 * np.sin(2 * np.pi * 17 * u) * np.exp(-u * 3)); p = 2 * np.pi * np.cumsum(f0) / SR; keep('city_boing', (np.sin(p) + .5 * np.sin(2.02 * p) + .3 * np.sin(3.6 * p) * np.exp(-u * 8)) * np.exp(-u * 5.2) * np.minimum(u / .004, 1), .6, 4000)
n = span(.42); keep('city_squeal', ring(lips(line(n, (0, 610), (.4, 760), (1, 560)) * (1 + .02 * slow(n, 20)), .2), line(n, (0, 1700), (.5, 2300), (1, 1800)), 9) * line(n, (0, 0), (.25, 1), (.7, .6), (1, 0)), .22, 6000)
keep('city_clonk', room(put(.4, (thump(118, .3, 1.7), 0, 1), (click(.08, 150, 900, .02), 0, .6)), .3, 1200, .15), .6, 2500)
n = span(3.6); w = hiss(n); keep('city_rocket', room(norm(ring(w, line(n, (0, 90), (.12, 260), (.4, 420), (1, 120)), .8)) * line(n, (0, 0), (.02, .9), (.10, .5), (.22, 1), (.5, .7), (1, 0)) + .5 * norm(band(w, 900, 5200)) * line(n, (0, 0), (.02, 1), (.12, .35), (.25, .8), (.6, .3), (1, 0)) * (1 + .4 * slow(n, 24)), .8, 1200, .2), .75, 6500)
n = span(.55); keep('city_puff', norm(band(hiss(n), 120, 1500)) * line(n, (0, 0), (.06, 1), (.3, .5), (1, 0)) + .5 * put(.55, (thump(90, .25, 1.5), 0, 1)), .6, 3000)
def whirr(rate0, rate1, secs, lo, hi):		# one pair of wings
	n = span(secs); p = (np.cumsum(np.linspace(rate0, rate1, n)) / SR + rng.random()) % 1; return norm(band(hiss(n), lo, hi)) * np.exp(-((p - .3) / .13) ** 2) * line(n, (0, 0), (.05, 1), (.4, .7), (1, 0))
keep('city_wings', room(put(1.9, *[(whirr(rng.uniform(11, 15), rng.uniform(8, 10), rng.uniform(.9, 1.6), 260, 2600), float(rng.uniform(0, .28)), float(rng.uniform(.4, 1))) for _ in range(9)]), .4, 2600, .15), .6, 5000)
def coo(secs, f): n = span(secs); u = np.arange(n) / SR; p = 2 * np.pi * np.cumsum(line(n, (0, f * .92), (.3, f * 1.12), (1, f * .9))) / SR; return (np.sin(p) + .25 * np.sin(2 * p)) * (.55 + .45 * np.sin(2 * np.pi * 23 * u)) * line(n, (0, 0), (.2, 1), (.7, .8), (1, 0))
keep('city_coo', put(1.6, (coo(.30, 370), 0, .7), (coo(.62, 415), .36, 1), (coo(.34, 360), 1.08, .7)), .36, 3000)
n = span(2.6); p = lambda f: lips(np.full(n, f) * (1 + .0015 * slow(n, 3)), .5); keep('city_horn', room((mouth(p(92.0) + .8 * p(138.6), (150, .8, 1), (420, .5, .6), (900, .5, .25))) * line(n, (0, 0), (.06, 1), (.88, .95), (1, 0)), 1.6, 900, .5), .7, 1800)

# ---- those that go round and round ------------------------------------------------------------------------------------------------------------------------
def drops(secs, rate, f, spread, long, up=1.5): return [((lambda n, f1: np.sin(2 * np.pi * np.cumsum(f1 * (1 + (up - 1) * np.linspace(0, 1, n))) / SR) * np.exp(-np.linspace(0, 5, n)) * np.minimum(np.arange(n) / 40, 1))(span(long * float(np.exp(rng.normal(0, .4)))), f * float(np.exp(rng.normal(0, spread)))), float(rng.uniform(0, secs)), float(rng.uniform(.2, 1))) for _ in range(int(secs * rate))]
n = span(7); y = endless(n, lambda m: norm(band(hiss(m), 420, 6500, 1)) * (1 + .22 * slow(m, 6)) + .5 * norm(band(hiss(m), 120, 700)) * (1 + .4 * slow(m, 3))); keep('city_fountain', norm(y) + .55 * norm(round_(n, *drops(7, 60, 1100, .5, .03))), .5, 7500, True)
n = span(3); y = endless(n, lambda m: norm(band(hiss(m), 260, 6000, 1)) * (1 + .3 * slow(m, 14)) + .9 * norm(band(hiss(m), 50, 260)) * (1 + .3 * slow(m, 8))); keep('city_gush', y, .7, 6500, True)
n = span(14); y = endless(n, lambda m: norm(band(hiss(m), 45, 260, 1)) * (1 + .22 * slow(m, .5)) + .22 * norm(band(hiss(m), 260, 1100, 1)) * (1 + .5 * slow(m, .4)))
def passes(): m = span(float(rng.uniform(2.2, 3.6))); u = np.linspace(-1, 1, m); return norm(band(hiss(m), 160, 1000, 1)) * np.exp(-(u * 2.4) ** 2)
keep('city_traffic', norm(y) + .30 * round_(n, *[(passes(), float(t), float(rng.uniform(.4, 1))) for t in np.arange(0, 14, 1.9)]), .45, 1600, True)
def cheep(): m = span(float(rng.uniform(.05, .11))); f = float(rng.uniform(3300, 5200)); return np.sin(2 * np.pi * np.cumsum(line(m, (0, f * .8), (.3, f * 1.15), (1, f * .75))) / SR) * np.sin(np.linspace(0, np.pi, m)) ** .7
def phrase(): f = float(rng.uniform(1700, 2700)); return sum([[((lambda m, a, b: np.sin(2 * np.pi * np.cumsum(line(m, (0, a), (1, b))) / SR) * np.sin(np.linspace(0, np.pi, m)))(span(float(rng.uniform(.07, .22))), f * float(rng.uniform(.8, 1.4)), f * float(rng.uniform(.8, 1.4))), i * .17 + float(rng.uniform(0, .04)), float(rng.uniform(.5, 1)))] for i in range(int(rng.integers(3, 8)))], [])
P = []
for t in np.arange(.2, 15.6, .62):
	k = float(rng.uniform(.12, 1)) ** 1.5; P += [(cheep(), t + i * float(rng.uniform(.09, .16)), k) for i in range(int(rng.integers(1, 6)))] if rng.random() < .62 else [(s, t + a, b * k) for s, a, b in phrase()]
n = span(16); y = endless(n, lambda m: norm(band(hiss(m), 900, 5200, 1)) * np.clip(.6 + .5 * slow(m, .35), .1, 2)); keep('city_birds', room(norm(round_(n, *P)), .7, 3500, .25)[:n] + .06 * norm(y), .5, 8500, True)
P = []
for c, (f, every, k) in enumerate(((4250, .92, 1), (4720, 1.13, .5), (3980, .80, .28))):
	for t in np.arange(c * .2, 7.9, 8 / round(8 / every)): P += [(np.sin(2 * np.pi * f * np.arange(span(.022)) / SR) * np.sin(np.linspace(0, np.pi, span(.022))), t + i * .034, k) for i in range(4)]
keep('city_crickets', round_(span(8), *P), .24, 9000, True)
n = span(10); y = endless(n, lambda m: norm(band(hiss(m), 180, 1500, 1)) * np.clip(.25 + .75 * slow(m, .8), 0, 2.5) ** 2); keep('city_quay', norm(y) + .6 * norm(round_(n, *drops(10, 9, 420, .5, .09, 1.4))), .5, 3500, True)
P = [q for v in range(15) for q in [(s, a, b * k) for k, f in ((float(rng.uniform(.25, 1)), float(rng.choice([105, 120, 135, 190, 215, 240]))) ,) for s, a, b in speak(13.6, f, .14, float(rng.uniform(0, 1.5)))]]
n = span(14); keep('city_crowd', room(norm(round_(n, *P)), .9, 1800, .5)[:n] * 1.0, .5, 3200, True)
n = span(5); u = np.arange(n) / SR; y = endless(n, lambda m: norm(band(hiss(m), 90, 1100, 1)) * (1 + .15 * slow(m, 5))); keep('city_vent', norm(y) + .4 * np.sin(2 * np.pi * 117 * u) + .25 * np.sin(2 * np.pi * 234 * u) * (1 + .4 * np.sin(2 * np.pi * 1.2 * u)), .45, 2200, True)

# ---- in the shops -----------------------------------------------------------------------------------------------------------------------------------------
rng = np.random.default_rng(2425)
n = span(5.5); u = np.arange(n) / SR; swell = 1 - np.exp(-u / .16); gong = sum(a * np.sin(2 * np.pi * (f * (1 - .012 * np.exp(-u / .5))) * u + p) * np.exp(-u / d) for p, (f, a, d) in enumerate(((88, 1, 2.1), (131, .7, 1.7), (177, .75, 1.4), (241, .55, 1.1), (318, .5, .9), (433, .42, .75), (561, .35, .6), (742, .26, .5), (988, .2, .4), (1310, .14, .3)))) * (1 + .10 * np.sin(2 * np.pi * 2.3 * u))
keep('city_gong', room(put(6.0, (gong * (.35 + .65 * swell), 0, 1), (norm(band(hiss(n), 900, 5200, 1)) * swell * np.exp(-u / .55), 0, .22), (thump(66, .3, 2.2), 0, .8)), 1.1, 2200, .3), .8, 6500)
keep('city_drum', put(.5, (thump(58, .42, 3.0), 0, 1), (click(.03, 700, 4200, .005), 0, .35)), .75, 5000)
n = span(.24); u = np.arange(n) / SR; keep('city_snare', room(put(.4, (norm(band(hiss(n), 900, 8500, 1)) * np.exp(-u / .055), 0, .9), (thump(186, .14, 1.4), 0, .8)), .3, 4000, .15), .5, 9500)
n = span(1.7); u = np.arange(n) / SR; keep('city_cymbal', norm(band(hiss(n), 3300, 12000, 1)) * np.exp(-u / .34) + .5 * sum(np.sin(2 * np.pi * f * u + i) * np.exp(-u / (.42 - .03 * i)) for i, f in enumerate((411, 587, 845, 1277, 1931, 2711, 3463))) / 3 * np.minimum(u / .001, 1), .42, 12000)
snip = lambda k: put(.16, (bell(.10, [(3150 * k, 1, 1), (4720 * k, .7, .7), (6900 * k, .4, .5)], .014), 0, .5), (click(.03, 2500, 9000, .004), 0, .8), (bell(.10, [(2600 * k, 1, 1), (5230 * k, .6, .6)], .018), .062, .7), (click(.02, 2000, 9000, .003), .062, 1)); keep('city_snip', put(1.0, (snip(1), 0, .9), (snip(1.07), .22, .7), (snip(.96), .44, 1), (snip(1.02), .66, .6)), .42, 11000)
n = span(1.35); f0 = line(n, (0, 330), (.15, 300), (.8, 60), (1, 24)); z = lips(f0, .4); keep('city_off', put(1.7, (mouth(z, (600, .6, 1), (1500, .4, .6), (2600, .3, .25)) * line(n, (0, 0), (.02, 1), (.8, .8), (1, 0)), 0, .8), (thump(60, .3, 1.8), 1.30, .8), (click(.04, 300, 3000, .008), 1.30, .5)), .6, 5000)
n = span(.42); u = np.linspace(0, 1, n); keep('city_page', norm(band(hiss(n), 700, 7500, 1)) * np.sin(np.pi * u ** .6) ** 1.5 * (.55 + .45 * np.clip(slow(n, 26), -1, 1.5)) + put(.42, (click(.05, 500, 4000, .010), .33, .5)), .34, 9000)
keep('city_puck', put(.16, (bell(.14, [(1240, 1, 1), (2130, .6, .6), (3380, .35, .4)], .016), 0, .8), (click(.03, 700, 6000, .004), 0, .8), (thump(210, .08, 1.3), 0, .5)), .5, 9000)
n = span(2.8); u = np.arange(n) / SR; turn = .5 + .5 * np.sin(2 * np.pi * 1.55 * u - 1.2); keep('city_wash', (norm(band(hiss(n), 60, 420, 1)) * (.35 + .65 * turn) + .5 * norm(band(hiss(n), 500, 2600, 1)) * turn ** 3 + .35 * np.sin(2 * np.pi * 98 * u) * (.7 + .3 * turn)) * line(n, (0, 0), (.08, 1), (.86, 1), (1, 0)) + put(2.8, *[(thump(84, .16, 1.5), t, .9) for t in np.arange(.35, 2.5, .645)]), .5, 4500)
tink = lambda f, k: bell(.9, [(f, 1, 1), (f * 2.74, .35, .5), (f * 5.3, .14, .3)], .20 * k); keep('city_shopbell', room(put(1.4, (tink(1870, 1), 0, .8), (tink(2230, .8), .085, .5), (tink(1870, 1), .19, 1), (tink(2230, .8), .30, .45), (tink(1870, 1.1), .43, .6)), .4, 6000, .14), .30, 11000)
n = span(2.2); u = np.linspace(0, 1, n); f0 = line(n, (0, 120), (.4, 230), (.8, 330), (1, 520)) * (1 + .05 * slow(n, 9)); keep('city_blow', (ring(lips(f0, .18), line(n, (0, 500), (1, 1700)), 7) + .5 * norm(band(hiss(n), 500, 3000, 1)) * .4) * line(n, (0, 0), (.1, .7), (.95, 1), (1, .2)), .4, 6000)
n = span(.46); u = np.arange(n) / SR; f0 = 165 * (1 + .03 * np.sin(2 * np.pi * 5.6 * u) * np.minimum(u / .15, 1)) * line(n, (0, .86), (.12, 1), (1, 1)); keep('city_sing', room(mouth(lips(f0, .42) + .02 * hiss(n), (640, .28, 1), (1080, .22, .8), (2450, .2, .35), (3300, .2, .2)) * line(n, (0, 0), (.08, 1), (.75, .9), (1, 0)), .35, 3000, .18), .6, 6500)

rest = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []; wavs = rest[0] if rest else ''; only = set(rest[1:]); made = {k: v for k, v in made.items() if not only or k in only}; total = 0
for name, x in made.items():
	at = os.path.join(ROOT, 'assets/sounds', name + '.ogg'); x = np.clip(x, -1, 1).astype(np.float32)
	if wavs:
		with wave.open(os.path.join(wavs, name + '.wav'), 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes())
	aud.Sound.buffer(x.reshape(-1, 1), SR).write(at, SR, aud.CHANNELS_MONO, aud.FORMAT_FLOAT32, aud.CONTAINER_OGG, aud.CODEC_VORBIS, 96000); total += len(x) / SR
	print('SOUND %-16s %5.2f s, loudest %.2f, on average %.3f, %d KB' % (name, len(x) / SR, np.abs(x).max(), np.sqrt((x * x).mean()), os.path.getsize(at) // 1024))
print('SOUND', len(made), 'in all,', round(total, 1), 's')
