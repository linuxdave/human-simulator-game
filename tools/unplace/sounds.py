"""The noises of The Unplace: assets/sounds/un_*.ogg. No recording and no generator: like those of tools/city_dress/sounds.py they are worked out from pulses, noise, filters and echoes.
Everything in there is made of felt, rubber, canvas and good will, so nothing is allowed to be loud or to begin suddenly. What sings or rings keeps to the four notes that fit every chord of the score (D E G A: see tools/unplace/score.py).
Blender -b --factory-startup -P tools/unplace/sounds.py [-- folder for .wav copies [only these names …]]"""
import os, sys, wave, zlib
import numpy as np
import aud
SR = 44100; ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); rng = np.random.default_rng(1983)
G2, A2, D3, E3, G3, A3, D4, E4, G4, A4, D5, E5, G5, A5, D6, E6, G6, A6 = (440 * 2 ** ((m - 69) / 12) for m in (43, 45, 50, 52, 55, 57, 62, 64, 67, 69, 74, 76, 79, 81, 86, 88, 91, 93))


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
	f = np.broadcast_to(np.asarray(f, float), x.shape); q = np.broadcast_to(np.asarray(q, float), x.shape); g = np.tan(np.pi * np.clip(f, 20, 9000) / SR); k = 1 / q; a = 1 / (1 + g * (g + k)); y = np.empty_like(x); s1 = s2 = 0.0; X, G, A, K = x.tolist(), g.tolist(), a.tolist(), k.tolist()
	for i in range(len(X)): v3 = X[i] - s2; v1 = A[i] * s1 + A[i] * G[i] * v3; v2 = s2 + G[i] * v1; s1 = 2 * v1 - s1; s2 = 2 * v2 - s2; y[i] = v1 * K[i]
	return y
def lips(f0, open_=.36): p = (np.cumsum(f0) / SR) % 1; return np.where(p < open_, np.sin(np.pi * p / open_) ** 2, 0) - open_ * .5
def turns(f): return 2 * np.pi * np.cumsum(f) / SR
def thump(f, secs, drop=2.0, up=.012): n = span(secs); u = np.arange(n) / SR; return np.sin(turns(f * (1 + (drop - 1) * np.exp(-u * 30)))) * np.exp(-u / (secs * .22)) * np.minimum(u / up, 1) ** 2
def click(secs, a, b, die, up=.002): n = span(secs); u = np.arange(n) / SR; return norm(band(hiss(n), a, b)) * np.exp(-u / die) * np.minimum(u / up, 1)
def bell(secs, parts, die, up=.003): m = span(secs); t = np.arange(m) / SR; return sum(k * np.sin(2 * np.pi * f * t + i) * np.exp(-t / (die * r)) for i, (f, k, r) in enumerate(parts)) * np.minimum(t / up, 1) ** 2
def room(x, secs=.6, dark=2500, wet=.25): n = span(secs); h = band(hiss(n) * np.exp(-np.linspace(0, 6.9, n)) * np.minimum(np.arange(n) / span(.012), 1), 60, dark); h /= np.sqrt((h * h).sum()); m = len(x) + n; y = np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(h, m), m) * wet; y[:len(x)] += x; return y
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
def ear(x):		# how loud it is at its loudest, for four tenths of a second, to somebody with ears (ITU-R BS.1770)
	n = len(x) + SR; z = np.exp(-2j * np.pi * np.fft.rfftfreq(n, 1 / SR) / SR); s = np.fft.rfft(x, n) * (1.5308412300 - 2.6509799951 * z + 1.1690790799 * z * z) / (1 - 1.6636551132 * z + .7125954280 * z * z) * (1 - 2 * z + z * z) / (1 - 1.9891696736 * z + .9891990357 * z * z)
	p = np.concatenate([[0], np.cumsum(np.fft.irfft(s, n) ** 2)]); m = span(.4); return -.691 + 10 * np.log10(max((p[m:] - p[:-m]).max() / m, 1e-12))
def keep(name, x, loud=-19.0, top=8000, loop=False, secs=None):
	x = np.asarray(x, float)
	if secs and len(x) > span(secs): x = x[:span(secs)] * np.clip((span(secs) - np.arange(span(secs))) / span(min(.5, secs * .2)), 0, 1) ** 1.5		# long enough
	x = band(x, 32, top); x = np.tanh(norm(x) * 1.2) / np.tanh(1.2)
	if not loop: f = min(2600, len(x) // 5); x[-f:] *= np.linspace(1, 0, f) ** 2; x[:120] *= np.linspace(0, 1, 120) ** 2
	k = 10 ** ((loud - ear(np.tile(x, 2) if loop else x)) / 20); made[name] = x * min(k, .72 / np.abs(x).max())


# ---- throats --------------------------------------------------------------------------------------------------------------------------------------------------
# What a mouth does for each sound: three humps, and how much of it comes out. The rest is a matter of getting from one to the next
SHAPE = { 'a': (720, 1150, 2550, 1), 'o': (470, 830, 2450, 1), 'u': (320, 720, 2300, .95), 'e': (510, 1780, 2550, .9), 'i': (295, 2180, 2900, .75), 'y': (300, 1680, 2250, .8), 'ö': (410, 1480, 2300, .9), 'w': (270, 620, 2250, .45), 'm': (240, 1050, 2200, .30), 'n': (250, 1500, 2450, .30), 'l': (350, 1150, 2650, .55), 'r': (390, 1250, 1650, .55), 'b': (230, 800, 2200, .02), 'd': (250, 1650, 2600, .03), 'g': (260, 1300, 2050, .03), 'f': (330, 1100, 2300, .02), 'h': (480, 1300, 2500, .05), '-': (300, 900, 2300, 0) }
AIR = { 'f': .55, 'h': .8, 'b': .05, 'd': .10, 'g': .08 }		# and how much of it is only air
def throat(f0, humps, loud, air, wide=1.0, bright=1.0, open_=.40, rough=0.0):
	n = len(f0); x = lips(f0 * (1 + .006 * slow(n, 18) + rough * .05 * slow(n, 70)), open_) * loud * (1 + rough * .7 * slow(n, 55)); x = x + hiss(n) * (air * .16 + .010 * loud + rough * .10 * loud); q = 1 / wide
	return ring(x, humps[0], 4.2 * q) + .62 * bright * ring(x, humps[1], 7.5 * q) + .40 * bright * ring(x, humps[2], 9 * q) + .16 * bright * ring(x, 3500, 8 * q)
def say(text, f0, size=1.0, sing=0.0, **how):		# 'wo:.14:1.1' is a sound, how long it takes, and how high it is against the voice. In between everything slides
	at = 0.0; marks = []; high = []
	for w in text.split():
		s, d, k = w.split(':'); d = float(d); lead = min(.055, d * .4)
		for j, c in enumerate(s): t = at + (0 if j == 0 and len(s) > 1 else lead if j == len(s) - 1 or len(s) == 2 else lead * j); marks.append((t + (.012 if c in 'bdg' else 0), c)); marks.append((at + d * (.82 if j == len(s) - 1 else 0) + (lead * .55 if j == 0 and len(s) > 1 else 0), c))
		high += [(at + d * .15, float(k)), (at + d * .8, float(k) * .97)]; at += d
	marks.sort(key=lambda m: m[0]); n = span(at + .14); t = np.arange(n) / SR; T = [m[0] for m in marks]; soft = lambda v: band(np.concatenate([np.full(SR, v[0]), v, np.full(SR, v[-1])]), 0, 14)[SR:SR + n]
	humps = [soft(np.interp(t, T, [SHAPE[m[1]][i] / size for m in marks])) for i in range(3)]; loud = np.maximum(soft(np.interp(t, T + [at, at + .09], [SHAPE[m[1]][3] for m in marks] + [SHAPE[marks[-1][1]][3] * .7, 0])), 0); air = np.maximum(soft(np.interp(t, T + [at + .05], [AIR.get(m[1], 0) for m in marks] + [0])), 0)
	f = f0 * soft(np.interp(t, *zip(*high))) * (1 + sing * np.sin(2 * np.pi * 5.3 * t)); shut = np.clip((n - np.arange(n)) / span(.05), 0, 1) ** 2; return throat(f, humps, loud * line(n, (0, .4), (.06, 1), (.8, 1), (1, .5)) * shut, air * shut, **how) * shut


# ---- five mouths out in the milk ------------------------------------------------------------------------------------------------------------------------------
def rubber(secs, f, vowel, size, open_=.42, pride=1.0, first=.11, late='u'):		# opens like a bath plug, sings one note, and closes again with a small wobble
	n = span(secs); t = np.arange(n) / SR; give = np.exp(-t / .055) * np.cos(2 * np.pi * 7.5 * t); stray = slow(n, 2.5); stray -= stray[n // 5:-n // 5].mean(); f0 = f * 2 ** ((-150 * give + 16 * pride * np.clip((t - .35) / .7, 0, 1) * np.sin(2 * np.pi * (5.1 + .2 * pride) * t) + 4 * stray - 70 * np.clip((t - secs + .32) / .32, 0, 1) ** 2) / 1200)
	shut, open_mouth, last = SHAPE['m'], SHAPE[vowel], SHAPE[late]; x = np.clip(t / first, 0, 1); x = 1 - (1 - x) ** 2 * np.cos(2.2 * np.pi * x); z = np.clip((t - secs + .55) / .5, 0, 1) ** 1.5; loud = line(n, (0, 0), (.05, .8), (.25, 1), (.72, .92), (1, 0)) ** 1.2
	return throat(f0, [np.maximum((shut[i] * (1 - x) + open_mouth[i] * x) * (1 - z) + last[i] * z, 180) / size for i in range(3)], loud, .05 * loud, open_=open_, wide=1.15)
MOUTHS = (('Doh', D4, 'o', 1.00, 2.0), ('Ray', E4, 'e', .94, 1.9), ('Me Too', G4, 'u', .90, 2.0), ('Far', A4, 'a', .92, 2.05), ('Gladys', G3, 'a', 1.22, 2.2))		# Gladys is the lowest and the proudest
def mouth_sings(i, more=0.0): _, f, v, size, secs = MOUTHS[i]; pride = 1.9 if i == 4 else 1.0; a, b = (rubber(secs - .1 + more, f * c, v, size * s, pride=pride) for c, s in ((1, 1), (1.0024, 1.05))); return norm(a) + .30 * norm(b)
for i in range(5): keep('un_sing_%d' % (i + 1), room(put(MOUTHS[i][4], (mouth_sings(i), 0, 1), (click(.05, 160, 700, .012, .008), .015, .10)), .75, 2600, .26), -18.0, 7500, secs=2.6)
keep('un_cue', room(put(4.9, *[(mouth_sings(i, 2.2 - at), at, k) for i, at, k in ((4, 0, 1.0), (0, .28, .72), (1, .50, .66), (2, .72, .74), (3, .94, .66))]), 1.8, 3000, .50), -18.0, 8000, secs=6.3)

# ---- the door -------------------------------------------------------------------------------------------------------------------------------------------------
glint = lambda f, secs, die: bell(secs, [(f, 1, 1), (f * 2.0, .22, .6), (f * 3.01, .10, .35), (f * 5.93, .12, .10), (f * 1.003, .4, 1)], die)
def bloom(secs, peak): n = span(secs); t = np.arange(n) / SR; e = line(n, (0, 0), (peak, 1), (1, 0)) ** 1.6; return sum(a * np.sin(turns(f * (1 + .0012 * slow(n, 1.5)))) for f, a in ((G2, 1), (G2 * 1.004, .7), (D3, .8), (G3, .42), (A3, .20), (D4, .14), (E4, .06))) * e + .10 * norm(band(hiss(n), 180, 900)) * e ** 1.5
back = norm(sum(k * glint(f, 1.35, .42) for f, k in ((A5, 1), (D6, .7), (E6, .5))))[::-1]
opens = put(2.2, (norm(bloom(2.1, .62)), 0, 1), (back * np.linspace(0, 1, len(back)) ** 1.2, .02, .30), (glint(E5, .8, .28), 1.36, .10))
keep('un_door_in', room(opens, 1.0, 2600, .30)[:span(2.35)], -20.0, 7000); keep('un_door_out', room(put(2.35, (norm(opens[::-1]), 0, 1)), 1.0, 2600, .30)[:span(2.5)], -20.0, 7000)
n = span(8); t = np.arange(n) / SR; tune = round_(n, *[(glint(f, 3.4, .85), at, k) for f, at, k in ((E5, .55, 1), (A4, 2.27, .8), (D5, 3.12, .95), (G4 * .99, 4.88, .8), (E5, 4.9 + .85 * 2.3, .16))]); hum = sum(a * np.sin(2 * np.pi * round(f * 8) / 8 * t + a * 9) * (1 + .25 * np.sin(2 * np.pi * k / 8 * t + k)) for f, a, k in ((G2, 1, 1), (G2 + .25, .8, 2), (D3, .6, 3), (G3, .35, 1), (A3, .18, 2)))
wood = lambda x: (lambda y: y[n:2 * n])(band(np.tile(x, 3), 90, 1100, 1)); near = wood(norm(tune) * .8 + norm(hum) * .55) + .05 * endless(n, lambda m: norm(band(hiss(m), 120, 700, 1)) * (1 + .3 * slow(m, .8))); echo_ = np.roll(near, span(.23)) * .3 + np.roll(near, span(.41)) * .2; keep('un_door_near', near + echo_, -31.0, 2600, True)

# ---- the herd -------------------------------------------------------------------------------------------------------------------------------------------------
def creak(secs, a, b, where, rate=(22, 58)): n = span(secs); z = lips(line(n, (0, rate[0]), (.45, rate[1]), (1, rate[0] * 1.2)) * (1 + .08 * slow(n, 14)), .16); return norm(ring(z, line(n, (0, a), (.5, b), (1, a * 1.1)) * where, 8) + .5 * ring(z, line(n, (0, a * 2.3), (.6, b * 2.1), (1, a * 2.2)) * where, 10)) * line(n, (0, 0), (.15, 1), (.8, .7), (1, 0))
def springs(secs, f, die=.35): n = span(secs); u = np.arange(n) / SR; return sum(a * np.sin(turns(f * k * (1 + .035 * np.sin(2 * np.pi * 7.5 * u + k) * np.exp(-u / .3)))) * np.exp(-u / (die / k ** .5)) for k, a in ((1, 1), (1.52, .6), (2.31, .45), (3.27, .3), (4.6, .16))) * np.minimum(u / .012, 1) ** 2
def moo(secs, f, size, bend=1.0): n = span(secs); t = np.arange(n) / SR; f0 = f * line(n, (0, .86), (.22, 1.03 * bend), (.62, 1.0), (1, .80)) * (1 + .010 * np.sin(2 * np.pi * 4.3 * t) * np.clip(t / .8, 0, 1)); loud = line(n, (0, 0), (.14, .7), (.40, 1), (.78, .8), (1, 0)); return norm(throat(f0, [line(n, *zip((0, .16, .42, .8, 1), v)) / size for v in ((230, 300, 430, 340, 240), (700, 720, 860, 740, 680), (2100, 2100, 2200, 2100, 2000))], loud, .08 * loud, wide=1.4, bright=.55, open_=.46))
keep('un_chair_moo_1', room(put(2.5, (creak(.55, 380, 620, .8), 0, .16), (springs(.9, 172), .22, .14), (moo(1.75, G2, 1.25), .32, 1), (springs(.7, 210), 1.75, .09)), .6, 1500, .25), -19.0, 3200)
keep('un_chair_moo_2', room(put(2.2, (springs(.8, 196), 0, .16), (moo(1.45, A2 * 1.02, 1.15, 1.08), .18, 1), (creak(.42, 420, 700, .9), 1.35, .15)), .6, 1500, .25), -19.0, 3200)
keep('un_chair_moo_3', room(put(2.9, (creak(.7, 300, 520, .8, (16, 40)), 0, .20), (moo(2.05, G2 * .89, 1.35, .96), .42, 1), (springs(1.0, 150, .45), .50, .13)), .6, 1300, .25), -19.0, 2800)
keep('un_chair_step', room(put(.34, (thump(104, .22, 1.5, .016), 0, 1), (click(.10, 120, 850, .022, .010), .004, .40), (creak(.16, 520, 640, 1), .05, .05)), .22, 900, .15), -27.0, 1800)
def bleat(secs, f, size): n = span(secs); t = np.arange(n) / SR; shake = np.sin(2 * np.pi * 8.8 * t); f0 = f * line(n, (0, .90), (.18, 1.06), (.7, 1), (1, .84)) * (1 + .035 * shake); loud = line(n, (0, 0), (.10, 1), (.7, .8), (1, 0)) * (.66 + .34 * shake); return norm(throat(f0, [line(n, *zip((0, .15, .7, 1), v)) / size for v in ((260, 520, 560, 420), (1100, 1700, 1650, 1300), (2300, 2600, 2600, 2400))], loud, .05 * loud, bright=.8))
keep('un_calf_1', room(put(1.0, (bleat(.70, E4, .72), .05, 1), (springs(.5, 420, .16), 0, .13)), .4, 2500, .18), -20.0, 5000); keep('un_calf_2', room(put(1.15, (bleat(.26, G4, .70), .03, .7), (bleat(.62, D4 * 1.02, .72), .33, 1), (springs(.5, 470, .16), .30, .12)), .4, 2500, .18), -20.0, 5000)
n = span(1.3); u = np.arange(n) / SR; keep('un_quilt', put(1.5, (thump(58, .7, 1.7, .030), 0, 1), (norm(band(hiss(n), 90, 620, 1)) * line(n, (0, 0), (.05, 1), (.22, .45), (1, 0)), 0, .75), (norm(band(hiss(n), 900, 3400, 1)) * line(n, (0, 0), (.12, .8), (.35, 1), (1, 0)) * np.clip(.6 + .4 * slow(n, 12), 0, 2), .06, .10), (springs(.6, 92, .2), .03, .16)), -21.0, 3600)

# ---- sugar ----------------------------------------------------------------------------------------------------------------------------------------------------
n = span(2); u = np.arange(n) / SR; p = 2 * np.pi * (206 * u + 1.6 * np.sin(2 * np.pi * u) / (2 * np.pi) * 4 + .8 * np.sin(2 * np.pi * 3.5 * u) / 3.5); beat = .62 + .38 * np.sin(p / 8 + .4 * np.sin(2 * np.pi * u)); y = sum(np.sin(p * k + k * k) / k ** 1.15 * (1 if k < 9 else .5) for k in range(1, 15)) * beat
tick = lambda: glint(float(rng.choice((D6, E6, G6, A6))) * 2, .16, .030); keep('un_sugar_buzz', norm(y) + .07 * norm(round_(n, *[(tick(), float(rng.uniform(0, 2)), float(rng.uniform(.3, 1))) for _ in range(16)])), -26.0, 5200, True)
grit = lambda n, k: (lambda g: band(g, 1900, 7500))(np.where(rng.random(n) < k / SR, hiss(n), 0)); n = span(.30); keep('un_sugar_catch', room(put(.95, (norm(grit(n, 700)) * line(n, (0, 0), (.1, 1), (.4, .6), (1, 0)), 0, .30), (glint(D6, .7, .16), .05, .55), (glint(A6, .7, .16), .13, .45), (thump(300, .1, 1.3), 0, .25)), .5, 5000, .2), -22.0, 9500)

# ---- small matters ---------------------------------------------------------------------------------------------------------------------------------------------
n = span(.09); u = np.arange(n) / SR; cork = put(.16, (np.sin(turns(420 + 620 * np.exp(-((u - .05) / .03) ** 2))) * np.exp(-u / .024) * np.minimum(u / .010, 1), 0, 1), (click(.05, 300, 1600, .012, .008), 0, .30), (thump(150, .12, 1.4), .003, .5)); n = span(.95); sigh = throat(E4 * 1.02 * line(n, (0, 1.12), (.25, 1.05), (1, .74)), [line(n, (0, 520), (.3, 640), (1, 380)) / .72, line(n, (0, 1500), (.4, 1250), (1, 900)) / .72, np.full(n, 3300.0)], line(n, (0, 0), (.22, .55), (1, 0)), line(n, (0, 0), (.15, .9), (.5, .6), (1, 0)))
keep('un_tuesday', room(put(2.1, (cork, 0, .75), (glint(G6 / 2, 1.3, .34), .36, .42), (glint(D6, 1.0, .22), .37, .12), (norm(sigh), .86, .40)), .7, 4000, .22), -21.5, 7500)
hand = lambda k: bell(1.5, [(A5, 1, 1), (A5 * 2.01, .50, .6), (A5 * 2.76, .42, .45), (A5 * 4.07, .16, .22), (A5 * 1.004, .5, 1), (A5 * .5, .20, .8)], .34, .005) * k; keep('un_bell', room(put(2.1, *[(hand(1), at, k) for at, k in ((0, .6), (.17, 1), (.36, .7), (.55, .95), (.76, .5))]), .9, 4500, .25), -23.0, 7500)
n = span(2.6)
def squeal(f): m = span(.34); return norm(ring(lips(line(m, (0, f), (.5, f * 1.15), (1, f * .90)) * (1 + .02 * slow(m, 25)), .3), line(m, (0, f * 2), (1, f * 2.3)), 6)) * line(m, (0, 0), (.35, 1), (1, 0))
keep('un_rope', room(put(2.9, *[(creak(.52, 210, 330, 1, (15, 34)), at, 1) for at in (0, .60, 1.20, 1.78)], *[(squeal(f), at, .10) for f, at in ((430, .22), (455, .82), (420, 1.42), (465, 2.0))], (thump(66, .5, 1.3, .03), 2.22, .8), (norm(band(hiss(n), 200, 1400, 1)) * np.clip(.4 + .5 * slow(n, 7), 0, 1.6) * line(n, (0, 0), (.15, 1), (.85, .8), (1, 0)), 0, .12)), .9, 1600, .3), -21.0, 4000)
P = []
for i in range(11):		# they have all kept their gloves on
	t = float(rng.uniform(0, 1.1)); every = float(rng.uniform(.235, .315)); f = float(rng.uniform(260, 620)); k = float(rng.uniform(.25, 1)); stop = float(rng.uniform(4.1, 5.5))
	while t < stop: P.append((click(.12, f * .55, f * 2.1, .020, .009), t, k * float(rng.uniform(.7, 1)) * min(1, t / .8 + .25) * min(1, (stop - t) / 1.4 + .12))); t += every * float(rng.uniform(.93, 1.08))
keep('un_applause', room(put(5.6, *P), 1.0, 1500, .32)[:span(6.3)], -23.0, 2600)
china = lambda f: bell(2.0, [(f, 1, 1), (f * 2.32, .50, .55), (f * 4.25, .22, .30), (f * 6.63, .10, .18), (f * 1.006, .5, .9), (f * .5, .30, .5)], .36, .020) * np.linspace(1, 0, span(2.0)) ** .5
for i, f in enumerate((D4, G3, A3)): keep('un_saucer_%d' % (i + 1), room(put(2.0, (china(f), 0, 1), (thump(f * .37, .3, 1.4, .020), 0, .7), *[(glint(f * 6.63 * (1 + .01 * j), .22, .035), .10 + .052 * j * (1 + .12 * j), .10 * .72 ** j) for j in range(5)]), .8, 3000, .22), -20.0, 5200)
def drops(secs, rate, f, spread, long, up=1.5): return [((lambda n, f1: np.sin(turns(f1 * (1 + (up - 1) * np.linspace(0, 1, n)))) * np.exp(-np.linspace(0, 5, n)) * np.minimum(np.arange(n) / 90, 1))(span(long * float(np.exp(rng.normal(0, .4)))), f * float(np.exp(rng.normal(0, spread)))), float(rng.uniform(0, secs) ** 1.4), float(rng.uniform(.2, 1))) for _ in range(int(secs * rate))]
n = span(1.2); u = np.arange(n) / SR; gulp = np.sin(turns(line(n, (0, 88), (.10, 62), (.22, 118), (.5, 205), (1, 190)))) * line(n, (0, 0), (.05, 1), (.16, .55), (.26, .8), (.5, .15), (1, 0)); keep('un_milk', room(put(1.9, (gulp, 0, 1), (norm(band(hiss(n), 130, 950, 1)) * line(n, (0, 0), (.05, 1), (.2, .5), (1, 0)), 0, .55), *[(s, .20 + a, k * .20) for s, a, k in drops(1.1, 26, 330, .45, .10, 1.7)]), .7, 1400, .25), -20.0, 2600)

# ---- the spare moon, asleep ----------------------------------------------------------------------------------------------------------------------------------------
def breath(secs, humps, loud, tone=0.0, f=G2): n = span(secs); w = hiss(n); e = line(n, *loud); air = norm(ring(w, line(n, *humps[0]), 2.2) + .55 * ring(w, line(n, *humps[1]), 3.5) + .12 * band(w, 1200, 3200, 1)) * e; low = norm(band(hiss(n), 38, 110, 1)) * e; hum_ = np.sin(turns(np.full(n, f) * (1 + .004 * slow(n, 2)))) + .5 * np.sin(turns(np.full(n, f * 1.5) * (1 + .004 * slow(n, 2)))) + .2 * np.sin(turns(np.full(n, f * 2.0))); return air + .45 * low + tone * hum_ * e ** 1.5
keep('un_moon_in', room(breath(3.0, (((0, 260), (.7, 480), (1, 560)), ((0, 700), (.7, 1250), (1, 1500))), ((0, 0), (.35, .5), (.80, 1), (1, 0))), 1.2, 1400, .3)[:span(3.3)], -24.0, 3000)
keep('un_moon_out', room(breath(3.0, (((0, 430), (.3, 340), (1, 210)), ((0, 1000), (.3, 780), (1, 520))), ((0, 0), (.16, 1), (.5, .6), (1, 0)), .30), 1.2, 1200, .3)[:span(3.3)], -23.0, 2400)
n = span(4.3); t = np.arange(n) / SR; f0 = line(n, (0, 78), (.18, 98), (.42, 147), (.58, 131), (.85, 73), (1, 62)) * (1 + .012 * np.sin(2 * np.pi * 4.1 * t)); loud = line(n, (0, 0), (.16, .35), (.40, 1), (.60, .85), (.86, .35), (1, 0)); keep('un_moon_yawn', room(throat(f0, [line(n, *zip((0, .2, .42, .62, .88, 1), v)) for v in ((240, 330, 560, 520, 300, 230), (620, 700, 860, 800, 620, 560), (1900, 1950, 2050, 2000, 1900, 1900))], loud, line(n, (0, 0), (.12, .9), (.4, .35), (.7, .5), (.9, .7), (1, 0)), wide=1.3, bright=.6, open_=.5), 1.6, 1500, .4)[:span(4.7)], -20.0, 2800)
n = span(10); t = np.arange(n) / SR; y = np.zeros(n)
for i, (f, a, z, k) in enumerate(((G2, 0, 4.6, 1), (D3, 1.3, 6.2, .9), (G3, 3.0, 8.0, .85), (A3, 4.6, 9.0, .5), (D4, 5.4, 10, .8), (E4, 6.6, 10, .42), (G4, 7.4, 10, .36))):		# it does not slide, it hands itself on from one good note to the next
	e = np.clip((t - a) / 1.9, 0, 1) * np.clip((z - t) / 2.0, 0, 1); e = np.sin(e * np.pi / 2) ** 2
	for c in (-4, 0, 5): y += k * e * throat(f * 2 ** (c / 1200) * (1 + .004 * np.sin(2 * np.pi * (4.2 + .1 * i) * t + c + i)), [line(n, (0, 250), (.5, 330), (.85, 520), (1, 400)), line(n, (0, 640), (.5, 720), (.85, 980), (1, 800)), np.full(n, 2300.0)], np.ones(n), np.zeros(n), bright=.6, open_=.5) / 3 / np.sqrt(f / G2)
air = norm(ring(hiss(n), line(n, (0, 260), (.8, 900), (1, 700)), 1.6)) * line(n, (0, 0), (.45, .5), (.82, 1), (1, 0)); keep('un_moon_rise', room(norm(y) * line(n, (0, .35), (.75, 1), (.88, 1), (1, 0)) + .13 * air, 2.0, 2200, .45)[:span(10.6)], -21.0, 4200)

# ---- leaves, canvas, and nobody -----------------------------------------------------------------------------------------------------------------------------------
n = span(1.35); g = np.where(rng.random(n) < 1500 / SR, hiss(n), 0) * rng.uniform(.2, 1, n); leaves = band(g, 1500, 6500, 1); leaves = norm(np.tanh(leaves / leaves.std() * .8) + .25 * norm(band(hiss(n), 1400, 5200, 1))) * np.clip(.55 + .5 * slow(n, 6), .05, 1.6) * line(n, (0, 0), (.14, 1), (.6, .75), (1, 0)); keep('un_hedge', room(put(1.6, (leaves, 0, 1), (creak(.85, 330, 560, 1, (15, 34)), .22, .13)), .4, 2500, .18), -24.0, 7500)
def whisper(secs, *marks): n = span(secs); w = hiss(n); T = [m[0] for m in marks]; cols = [[(m[0], m[i]) for m in marks] for i in (1, 2, 3, 4)]; return norm(ring(w, line(n, *cols[0]), 3) * .8 + ring(w, line(n, *cols[1]), 5) + .5 * ring(w, line(n, *cols[2]), 6)) * np.maximum(line(n, *cols[3]), 0)
keep('un_hush', room(whisper(1.9, (0, 600, 1500, 3200, 0), (.10, 500, 1700, 3400, .7), (.24, 420, 1100, 2700, .35), (.36, 650, 1250, 2600, .9), (.50, 350, 800, 2400, .30), (.60, 480, 1750, 3000, .75), (.74, 700, 1150, 2600, .45), (.86, 380, 900, 2500, .5), (1, 350, 800, 2400, 0)), 1.2, 4200, .35)[:span(2.2)], -26.0, 6500)
n = span(1.0); u = np.arange(n) / SR; flap = norm(band(hiss(n), 160, 1500, 1)) * (.5 + .5 * np.sin(turns(line(n, (0, 13), (1, 7))))) * np.exp(-u / .22) * np.minimum(u / .02, 1); keep('un_canvas', room(put(1.35, (thump(82, .55, 1.35, .024), 0, 1), (thump(123, .4, 1.3, .024), .004, .45), (flap, .02, .42), (thump(190, .12, 1.2, .005), .20, .16), (thump(178, .12, 1.2, .005), .31, .10)), .7, 1300, .28), -21.0, 3000)

# ---- what they say: nothing that anybody could understand (so no “no”, and no “boo” either) -----------------------------------------------------------------------------------------------------------
def murmur(name, x, loud, top=5000, secs=.26, wet=.14, dark=2500, long=None): keep(name, room(x, secs, dark, wet), loud, top, secs=long)
USHER = ('wy:.13:1.0 fö:.12:1.05 li:.11:1.05 nö:.20:.94', 'bö:.11:1.12 wy:.13:1.05 mö:.12:1.0 -:.07:1 ly:.12:1.02 fe:.24:.88', 'ho:.16:.98 fy:.15:1.18', 'me:.12:1.0 di:.10:1.0 wö:.12:1.06 -:.06:1 ny:.13:1.0 fy:.10:1.04 lö:.26:1.16')		# thin and formal, and he has a cold
for i, w in enumerate(USHER): murmur('un_say_usher_%d' % (i + 1), say(w, 196, .92, wide=.75, bright=1.35, open_=.27), -21.0, 5500)
TUFFET = ('mo:.26:1.0 bö:.24:1.08 wo:.36:.84', 'bo:.20:.95 lu:.20:1.10 mo:.22:1.0 bö:.34:.82', 'hu:.30:1.10 mm:.40:.86', 'wu:.19:.92 bo:.16:1.0 go:.15:1.12 lo:.20:1.0 mu:.29:.80')		# wide, and well stuffed
for i, w in enumerate(TUFFET): x = say(w, 84, 1.32, wide=1.5, bright=.42, open_=.5); n = len(x); murmur('un_say_tuffet_%d' % (i + 1), norm(x) + .10 * norm(band(hiss(n), 90, 500, 1)) * np.clip(slow(n, 6), 0, 2) / 2, -20.0, 1900, .26, .12, 900)
AUNTS = ('wo:.16:1.0 ho:.14:1.12 lo:.30:.94', 'e:.12:1.10 lu:.14:1.0 di:.12:1.06 wo:.16:1.12 lo:.32:.90', 'u:.16:.94 hu:.38:1.18', 'mö:.13:1.0 le:.12:1.08 mö:.13:1.0 le:.12:1.08 bö:.14:.98 wo:.27:.86')		# three of them, who have always said everything together, or nearly
for i, w in enumerate(AUNTS):
	parts = [(norm(say(w, f, size, .008, bright=b, open_=o)), at + float(rng.uniform(0, .02)), k) for f, size, b, o, at, k in ((D4 * .75, .98, .9, .42, 0, 1), (D4 * 1.0, .84, 1.0, .38, .045, .8), (G4 * .94, .78, 1.1, .34, .085, .55))]; murmur('un_say_aunt_%d' % (i + 1), put(max(len(p[0]) / SR + p[1] for p in parts), *parts), -21.0, 5500)
PAINT = ('ho:.12:1.0 la:.12:1.22 di:.10:1.30 bo:.20:.96', 'wa:.14:1.25 bi:.10:1.1 bo:.13:1.0 -:.06:1 he:.12:1.32 ha:.20:1.12', 'he:.10:1.15 he:.10:1.28 ho:.22:1.05', 'la:.12:.95 di:.10:1.08 la:.12:1.20 di:.10:1.34 mu:.12:1.12 wa:.26:1.40')		# has been singing up a ladder for a very long time
for i, w in enumerate(PAINT): murmur('un_say_paint_%d' % (i + 1), say(w, 148, 1.02, wide=1.2, bright=1.1, open_=.38, rough=.85), -20.5, 5200)
QUEUE = (('ö:.12:1.1 ny:.12:1.0 nö:.12:1.0 -:.04:1 mö:.24:.88', 226, .84, dict(bright=.9)), ('hm:.16:.95 mm:.26:1.12', 118, 1.08, dict(wide=1.3, bright=.6)), ('wa:.12:1.0 fö:.12:1.12 bi:.12:1.2 -:.05:1 ly:.12:1.0 lu:.26:1.1', 292, .76, dict(bright=1.0, open_=.34)), ('bö:.14:1.05 lo:.13:1.0 wö:.13:.95 ne:.12:1.05 mö:.28:.84', 156, .97, dict(wide=.9, bright=1.1)))		# after you. No, after you
for i, (w, f, size, how) in enumerate(QUEUE): murmur('un_say_queue_%d' % (i + 1), say(w, f, size, **how), -22.0, 5000)
MOON = ('mo:.48:1.0 wo:.42:1.09 lo:.72:.86', 'hu:.48:.96 mo:.37:1.12 wa:.39:1.04 mu:.70:.82', 'wo:.44:1.10 mm:.36:1.0 ho:.64:.84')		# there is no hurry
for i, w in enumerate(MOON): murmur('un_moon_say_%d' % (i + 1), say(w, 73.4, 1.48, .006, wide=1.35, bright=.55, open_=.5), -20.0, 2200, .8, .34, 1200, 2.5)


CRC = []
for i in range(256):
	v = i << 24
	for _ in range(8): v = (v << 1 ^ 0x04c11db7 if v & 1 << 31 else v << 1) & 0xffffffff
	CRC.append(v)
def named(at, name):		# whoever writes an OGG gives it a number out of thin air. This one gets a number made of its name instead: the same sound is the same file, to the last bit
	b = bytearray(open(at, 'rb').read()); i = 0
	while i < len(b):
		head = 27 + b[i + 26]; n = head + sum(b[i + 27:i + head]); b[i + 14:i + 18] = zlib.crc32(name.encode()).to_bytes(4, 'little'); b[i + 22:i + 26] = bytes(4); c = 0
		for q in b[i:i + n]: c = (c << 8 & 0xffffffff) ^ CRC[c >> 24 ^ q]
		b[i + 22:i + 26] = c.to_bytes(4, 'little'); i += n
	open(at, 'wb').write(b)


rest = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []; wavs = rest[0] if rest else ''; only = set(rest[1:]); made = {k: v for k, v in made.items() if not only or k in only}; total = 0
for name, x in made.items():
	at = os.path.join(ROOT, 'assets/sounds', name + '.ogg'); x = np.clip(x, -1, 1).astype(np.float32); e = np.sqrt((x[:len(x) // 220 * 220].reshape(-1, 220) ** 2).mean(1)); most = max(e.max(), 1e-9); up = np.argmax(e > most * .5) * 5
	if wavs:
		with wave.open(os.path.join(wavs, name + '.wav'), 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes())
	aud.Sound.buffer(x.reshape(-1, 1), SR).write(at, SR, aud.CHANNELS_MONO, aud.FORMAT_FLOAT32, aud.CONTAINER_OGG, aud.CODEC_VORBIS, 96000); named(at, name); total += len(x) / SR
	print('SOUND %-18s %5.2f s, %5.1f LUFS at its loudest, peak %.2f, half as loud as it gets after %4d ms, %d KB' % (name, len(x) / SR, ear(x), np.abs(x).max(), up, os.path.getsize(at) // 1024))
print('SOUND', len(made), 'in all,', round(total, 1), 's')
