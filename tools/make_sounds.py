"""Makes the noises of 0.17.0: assets/sounds/*.ogg. No music, no recording and no generator is used: every one of them is worked out below from noise, pulses, filters and echoes.
   python3 make_sounds.py <project folder>          (needs numpy, scipy and ffmpeg)"""
import os, subprocess, sys, tempfile, wave
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
SR = 44100
root = sys.argv[1] if len(sys.argv) > 1 else '.'
rng = np.random.default_rng(1987)


# ---- tools ------------------------------------------------------------------------------------------------------------
def span(s): return int(s * SR)
def line(n, *points):      # (0..1, value) points joined by smooth curves
    x = np.linspace(0, 1, n); p = np.array(points, float); i = np.clip(np.searchsorted(p[:, 0], x, side='right') - 1, 0, len(p) - 2); t = np.clip((x - p[i, 0]) / np.maximum(p[i + 1, 0] - p[i, 0], 1e-9), 0, 1); t = t * t * (3 - 2 * t); return p[i, 1] + (p[i + 1, 1] - p[i, 1]) * t
def low(x, f, o=2): return sosfilt(butter(o, f, 'low', fs=SR, output='sos'), x)
def high(x, f, o=2): return sosfilt(butter(o, f, 'high', fs=SR, output='sos'), x)
def band(x, a, b, o=2): return sosfilt(butter(o, [a, b], 'band', fs=SR, output='sos'), x)
def hiss(n): return rng.standard_normal(n)
def slow(n, hz): return low(hiss(n + SR), hz)[SR:] / max(np.std(low(hiss(SR * 4), hz)), 1e-9)      # wanders about, about -2..2
def ring(x, f, q):      # a resonance that can move while it sounds
    f = np.broadcast_to(np.asarray(f, float), x.shape); q = np.broadcast_to(np.asarray(q, float), x.shape); g = np.tan(np.pi * np.clip(f, 20, 9000) / SR); k = 1 / q; a = 1 / (1 + g * (g + k)); y = np.empty_like(x); s1 = s2 = 0.0
    for i in range(len(x)): v3 = x[i] - s2; v1 = a[i] * s1 + a[i] * g[i] * v3; v2 = s2 + g[i] * a[i] * s1 + g[i] * g[i] * a[i] * v3; s1 = 2 * v1 - s1; s2 = 2 * v2 - s2; y[i] = v1 * k[i]
    return y
def cords(f0, rough=.02, open_=.6):      # what a throat does before the mouth shapes it
    n = len(f0); f = f0 * (1 + rough * slow(n, 30) + rough * .6 * slow(n, 7)); ph = np.cumsum(f) / SR; p = ph % 1; pulse = np.where(p < open_, .5 - .5 * np.cos(np.pi * np.clip(p / (open_ * .66), 0, 1)), 0) * np.where(p > open_ * .66, np.cos(np.pi / 2 * np.clip((p - open_ * .66) / (open_ * .34), 0, 1)), 1)
    return np.diff(pulse, prepend=0) * SR / np.maximum(f, 20) * .06, pulse
def mouth(src, shapes, qs=(5, 7, 9), gains=(1, .6, .35)): return sum(ring(src, f, q) * g for f, q, g in zip(shapes, qs, gains))
def hall(x, secs=2.2, dark=1800, wet=.35, gap=.02):      # a very large, wet room
    n = span(secs); h = hiss(n) * np.exp(-np.linspace(0, 6.9, n)); h = low(h, dark, 1); h[:span(gap)] = 0; h /= np.sqrt(np.sum(h * h)); y = np.concatenate([x, np.zeros(n)]) * (1 - wet * .4); far = fftconvolve(x, h) * wet * 1.6; y[:len(far)] += far; return y
def drops(n, rate, f, spread=.6, long=.06, up=1.6, shape=None):      # bubbles: little falling or rising whistles
    y = np.zeros(n + SR); t = 0.0; end = n / SR
    while True:
        r = rate if shape is None else max(rate * np.interp(t / end, np.linspace(0, 1, len(shape)), shape), .5); t += rng.exponential(1 / r)
        if t >= end: return y[:n]
        d = long * np.exp(rng.normal(0, .4)); m = span(d * 5); f1 = f * np.exp(rng.normal(0, spread)); u = np.arange(m) / SR; s = np.sin(2 * np.pi * np.cumsum(f1 * (1 + (up - 1) * np.minimum(u / (d * 3), 1))) / SR) * np.exp(-u / d) * np.minimum(u / .002, 1); i = span(t); m = min(m, len(y) - i); y[i:i + m] += s[:m] * rng.uniform(.3, 1) * min(1, (500 / f1) ** .3)
def thump(f, secs, drop=2.0): n = span(secs); u = np.arange(n) / SR; return np.sin(2 * np.pi * np.cumsum(f * (1 + (drop - 1) * np.exp(-u * 30))) / SR) * np.exp(-u / (secs * .22)) * np.minimum(u / .004, 1)
def put(n, *parts):      # (sound, at second, how loud)
    y = np.zeros(span(n)); 
    for s, at, k in parts: i = span(at); m = min(len(s), len(y) - i); y[i:i + m] += s[:m] * k
    return y
def norm(x): return x / max(np.abs(x).max(), 1e-9)
made = {}
def keep(name, x, peak=.8, top=7000):
    x = low(high(np.asarray(x, float), 24), top); x = np.tanh(norm(x) * 1.35) / np.tanh(1.35); quiet = np.abs(x) > .002; end = len(x) - np.argmax(quiet[::-1]) if quiet.any() else len(x); x = x[:min(end + 400, len(x))]; f = min(1500, len(x) // 4); x[-f:] *= np.linspace(1, 0, f) ** 2; x[:32] *= np.linspace(0, 1, 32); made[name] = x * peak


# ---- out at sea -------------------------------------------------------------------------------------------------------
n = span(4.2); f0 = line(n, (0, 44), (.25, 58), (.6, 51), (1, 36)); s, p = cords(f0, .012); v = mouth(s + hiss(n) * p * .05, (line(n, (0, 120), (.4, 210), (1, 130)), 330, 610), (6, 8, 8), (1, .4, .12)); keep('moan', hall(v * line(n, (0, 0), (.18, 1), (.7, .8), (1, 0)), 4.0, 700, .75), .55, 1400)
n = span(4.6); r = low(hiss(n), 70, 3) * (1 + .5 * slow(n, 9)) * line(n, (0, 0), (.6, .8), (.93, 1), (1, .1)); s, p = cords(line(n, (0, 24), (.8, 31), (1, 38)), .05); keep('growl', hall(norm(r) + .8 * norm(mouth(s, (95, 190, 420), (4, 5, 6), (1, .6, .2))) * line(n, (0, 0), (.5, .4), (.95, 1), (1, 0)), 1.5, 400, .4), .8, 900)
n = span(3.4); w = hiss(n); rush = band(w, 90, 900) * line(n, (0, 0), (.10, 1), (.35, .85), (1, 0)) + high(w, 1200) * .22 * line(n, (0, 0), (.14, 1), (.5, .5), (1, 0)); s, p = cords(line(n, (0, 42), (.2, 78), (.5, 70), (1, 40)), .06, .7); roar = mouth(s + hiss(n) * p * .22, (line(n, (0, 180), (.25, 420), (.7, 380), (1, 200)), line(n, (0, 500), (.3, 860), (1, 520)), 1500), (3.5, 5, 6), (1, .7, .25))
keep('breach', hall(put(3.4, (norm(rush), 0, .75), (norm(roar) * line(n, (0, 0), (.12, .3), (.3, 1), (.7, .8), (1, 0)), 0, .85), (thump(34, 1.6), .05, 1.0), (norm(drops(n, 60, 700, .7, .02, 1.5, [0, .3, 1, 1, .6])), 0, .18)), 2.0, 1800, .4), .92)
n = span(2.4); keep('dive', hall(put(2.4, (thump(38, 1.5), 0, .9), (norm(band(hiss(n), 80, 700)) * line(n, (0, 0), (.05, 1), (.3, .6), (1, 0)), 0, .8), (norm(drops(n, 38, 260, .5, .05, 1.8, [.2, 1, .8, .2])), .1, .35)), 1.6, 1500, .35), .85)
clack = norm(ring(np.r_[hiss(60), np.zeros(span(.25))], 310, 9) + .6 * ring(np.r_[hiss(40), np.zeros(span(.25) + 20)], 720, 12)); keep('chomp', hall(put(1.1, (thump(46, .9, 2.6), 0, 1.0), (clack, 0, .55), (norm(band(hiss(span(.3)), 200, 2400)) * line(span(.3), (0, 1), (.2, .5), (1, 0)), 0, .35)), 1.3, 1400, .35), .92)
n = span(.75); f = line(n, (0, 420), (.5, 900), (1, 2300)); x = ring(hiss(n) * (.55 + .45 * np.sign(np.sin(2 * np.pi * np.cumsum(line(n, (0, 24), (1, 46))) / SR))), f, 4.5); keep('slurp', hall(norm(x) * line(n, (0, 0), (.15, .7), (.9, 1), (1, 0)) + .25 * norm(drops(n, 30, 500, .4, .03)), .7, 2200, .2), .6)
def gulp(k):
    n = span(.62 / k ** .5); a = np.sin(2 * np.pi * np.cumsum(line(n, (0, 210 * k), (.35, 74 * k), (.6, 120 * k), (1, 58 * k))) / SR) * line(n, (0, 0), (.06, 1), (.35, .45), (.55, .9), (1, 0)); b = ring(hiss(n), line(n, (0, 700 * k), (.4, 230 * k), (1, 160 * k)), 5) ; return norm(a + .5 * norm(b) * line(n, (0, 0), (.05, 1), (.3, .2), (.5, .6), (1, 0)))
keep('gulp', hall(put(1.0, (gulp(1.0), 0, 1), (thump(40, .7), .22, .5)), 1.2, 900, .4), .9, 3000); keep('gulp_small', hall(gulp(2.3), .5, 2200, .15), .6)
n = span(1.7); keep('queasy', hall(norm(drops(n, 13, 130, .45, .10, 1.5, [.4, 1, .5, 1, .3])) + .5 * norm(ring(hiss(n), 95 + 25 * slow(n, 4), 7)) * line(n, (0, 0), (.3, 1), (1, 0)), 1.0, 900, .3), .7, 2600)
n = span(.42); keep('hello', norm(ring(hiss(n), line(n, (0, 300), (.3, 800), (.5, 420), (1, 1300)), 6)) * line(n, (0, 0), (.1, 1), (.4, .3), (.6, .9), (1, 0)), .4)
n = span(2.2); keep('inside', hall(put(2.2, (thump(44, 1.2), .0, .9), (norm(low(hiss(n), 420)) * line(n, (0, 0), (.04, 1), (.25, .5), (1, 0)), 0, .7), (norm(drops(n, 26, 190, .5, .07, 1.6, [.2, 1, .7, .3])), .15, .5)), 2.8, 700, .7), .8, 1800)
n = span(1.5); keep('surface', hall(put(1.5, (norm(band(hiss(n), 120, 1300)) * line(n, (0, 0), (.15, 1), (1, 0)), 0, .8), (thump(42, 1.0), .04, .7), (norm(drops(n, 40, 600, .6, .025)) * line(n, (0, 0), (.4, 1), (1, .2)), .1, .3)), 1.2, 2000, .3), .8)
n = span(1.0); puff = norm(band(hiss(n), 160, 1900)) * line(n, (0, 1), (.08, .85), (.35, .4), (1, 0)); s, p = cords(line(n, (0, 95), (.3, 62), (1, 45)), .06, .7); keep('spit', hall(put(1.3, (thump(62, .5, 3.0), 0, .9), (puff, 0, .9), (norm(mouth(s + hiss(n) * p * .3, (330, 620, 1300), (4, 5, 6))) * line(n, (0, 0), (.05, 1), (.5, .4), (1, 0)), .02, .7), (norm(drops(n, 40, 900, .6, .015)), .05, .2)), 1.4, 1800, .35), .92)
n = span(1.4); keep('splashdown', put(1.4, (thump(88, .35, 1.8), 0, .7), (norm(band(hiss(n), 260, 4200)) * line(n, (0, 0), (.015, 1), (.12, .55), (.5, .12), (1, 0)), 0, .9), (norm(drops(n, 55, 900, .6, .02, 1.6, [.2, 1, .8, .4, .2])), .06, .5)), .75, 8000)
n = span(.35); u = np.arange(n) / SR; keep('plop', np.sin(2 * np.pi * np.cumsum(260 + 900 * np.minimum(u / .09, 1) ** 2) / SR) * np.exp(-u / .045) * np.minimum(u / .003, 1) + .2 * norm(band(hiss(n), 700, 3000)) * np.exp(-u / .03), .5)
n = span(1.7); s, p = cords(line(n, (0, 92), (.35, 128), (.55, 118), (.8, 170), (1, 205)), .012); keep('goodbye', hall(mouth(s + hiss(n) * p * .06, (line(n, (0, 260), (.5, 420), (1, 300)), 760, 1500), (6, 8, 8), (1, .4, .15)) * line(n, (0, 0), (.12, 1), (.42, .8), (.5, .25), (.62, 1), (.9, .7), (1, 0)), 2.6, 1200, .55), .55, 2600)
# ---- inside -----------------------------------------------------------------------------------------------------------
keep('heart', hall(put(1.0, (thump(47, .45, 1.5), 0, 1.0), (thump(40, .5, 1.4), .30, .75)), .9, 300, .3), .8, 420)
n = span(2.6); keep('gurgle', hall(norm(drops(n, 9, 150, .5, .12, 1.7, [1, .3, .8, 1, .2])) + .35 * norm(ring(hiss(n), 110 + 35 * slow(n, 3), 8)) * line(n, (0, 0), (.4, 1), (1, 0)), 2.4, 800, .6), .6, 2200)
n = span(3.2); u = np.arange(n) / SR; clicks = np.zeros(n); i = rng.integers(0, n, 5200); clicks[i] = rng.normal(0, 1, 5200) * np.exp(-u[i] / 1.1); keep('fizz', high(clicks, 1800) + .10 * high(hiss(n), 3000) * np.exp(-u / .8) + .5 * norm(drops(n, 45, 1300, .5, .012, 1.5, [1, .8, .4, .2, .1])), .5, 9500)
n = span(.30); u = np.arange(n) / SR; keep('pop', hall(np.sin(2 * np.pi * np.cumsum(520 - 260 * np.minimum(u / .05, 1)) / SR) * np.exp(-u / .028) + .5 * norm(band(hiss(n), 300, 3200)) * np.exp(-u / .012), 1.0, 1500, .3), .7)
n = span(.34); s, p = cords(line(n, (0, 105), (.5, 240), (.8, 350), (1, 390)), .02); hic = norm(mouth(s + hiss(n) * p * .10, (line(n, (0, 260), (1, 480)), line(n, (0, 900), (1, 1350)), 2100), (5, 7, 8), (1, .6, .3)) * line(n, (0, 0), (.25, .6), (.85, 1), (.93, 1), (1, 0))); keep('hiccup', hall(put(1.0, (hic, 0, 1.0), (thump(48, .8, 2.2), .33, .95), (norm(low(hiss(span(.5)), 300)) * line(span(.5), (0, 0), (.05, 1), (1, 0)), .33, .4)), 2.6, 1100, .55), .92, 4200)
n = span(1.0); s, p = cords(line(n, (0, 74), (.7, 104), (1, 118)), .02, .75); keep('ah', hall(mouth(s + hiss(n) * p * .35, (line(n, (0, 300), (1, 560)), line(n, (0, 700), (1, 920)), 1900), (4, 6, 8), (1, .7, .25)) * line(n, (0, 0), (.35, .7), (.9, 1), (1, 0)), 2.4, 1200, .5), .75, 3600)
n = span(1.7); w = hiss(n); s, p = cords(line(n, (0, 66), (1, 126)), .03, .8); keep('inhale', hall(norm(ring(w, line(n, (0, 260), (1, 820)), 2.2) + .4 * ring(w, line(n, (0, 800), (1, 1900)), 3)) * line(n, (0, 0), (.3, .5), (.95, 1), (1, 0)) + .45 * norm(mouth(s, (480, 900, 1800), (4, 6, 8))) * line(n, (0, 0), (.4, .4), (.95, 1), (1, 0)), 1.6, 1300, .35), .75, 4200)
def burp(secs, f, k):
    n = span(secs); wob = 1 + .16 * slow(n, 14); s, p = cords(line(n, (0, f * 1.25), (.12, f * 1.05), (.6, f), (.85, f * .8), (1, f * .62)) * wob, .07, .72); flap = .72 + .28 * np.sign(np.sin(2 * np.pi * np.cumsum(line(n, (0, 25), (1, 17)) * wob) / SR)); flap = low(flap, 160, 1)
    return norm(mouth(s * flap + hiss(n) * p * .22, (line(n, (0, 300 * k), (.2, 560 * k), (.7, 500 * k), (1, 280 * k)), line(n, (0, 760 * k), (.3, 1050 * k), (1, 640 * k)), 2300 * k), (3.6, 5, 7), (1, .7, .25))) * line(n, (0, 0), (.03, 1), (.75, .85), (1, 0))
n = span(2.6); keep('burp', hall(put(2.8, (burp(2.5, 62, .62), 0, 1.0), (norm(band(hiss(n), 70, 420)) * line(n, (0, 0), (.05, 1), (.6, .6), (1, 0)), 0, .55), (thump(38, 1.2), 0, .6)), 3.2, 1300, .5), .95, 4200); keep('burp_small', hall(burp(.55, 150, 1.25), .5, 2500, .15), .6)
n = span(.55); s, p = cords(line(n, (0, 210), (.4, 330), (1, 270)), .02); keep('nom', mouth(s + hiss(n) * p * .08, (line(n, (0, 300), (.35, 620), (.7, 380), (1, 260)), 1100, 2400), (5, 7, 8), (1, .5, .2)) * line(n, (0, 0), (.15, 1), (.7, .7), (1, 0)), .4)

os.makedirs(root + '/assets/sounds', exist_ok=True); total = 0.0
for name, x in made.items():
    with tempfile.NamedTemporaryFile(suffix='.wav') as t:
        with wave.open(t.name, 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((np.clip(x, -1, 1) * 32767).astype('<i2').tobytes())
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', t.name, '-map_metadata', '-1', '-fflags', '+bitexact', '-flags:a', '+bitexact', '-c:a', 'libvorbis', '-q:a', '5', f'{root}/assets/sounds/{name}.ogg'], check=True)
    total += len(x) / SR; print(f'{name:12s} {len(x) / SR:5.2f} s   loudest {np.abs(x).max():.2f}   on average {np.sqrt(np.mean(x * x)):.3f}')
print(len(made), 'sounds,', round(total, 1), 'seconds')
