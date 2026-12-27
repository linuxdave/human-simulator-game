"""The noises of the dump: assets/sounds/dump_*.ogg. No recording, no music and no generator: like those of tools/make_sounds.py they are worked out from pulses, noise, filters and echoes.
Blender -b --factory-startup -P tools/landfill/sounds.py [-- folder for .wav copies]"""
import os, sys, wave
import numpy as np
import aud
SR = 44100; ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); rng = np.random.default_rng(2202)


def span(s): return int(s * SR)
def line(n, *points): x = np.linspace(0, 1, n); p = np.array(points, float); i = np.clip(np.searchsorted(p[:, 0], x, side='right') - 1, 0, len(p) - 2); t = np.clip((x - p[i, 0]) / np.maximum(p[i + 1, 0] - p[i, 0], 1e-9), 0, 1); t = t * t * (3 - 2 * t); return p[i, 1] + (p[i + 1, 1] - p[i, 1]) * t
def band(x, a, b, o=2):      # soft edges, no phase to speak of
    f = np.fft.rfftfreq(len(x), 1 / SR); k = np.ones_like(f)
    if a: k *= 1 / np.sqrt(1 + (a / np.maximum(f, 1e-3)) ** (2 * o))
    if b: k *= 1 / np.sqrt(1 + (f / b) ** (2 * o))
    return np.fft.irfft(np.fft.rfft(x) * k, len(x))
def hiss(n): return rng.standard_normal(n)
def slow(n, hz): x = band(hiss(n + SR), 0, hz)[SR // 2:SR // 2 + n]; return x / max(x.std(), 1e-9)
def norm(x): return x / max(np.abs(x).max(), 1e-9)
def ring(x, f, q):      # a resonance that can move while it sounds
    f = np.broadcast_to(np.asarray(f, float), x.shape); g = np.tan(np.pi * np.clip(f, 20, 9000) / SR); k = 1 / q; a = 1 / (1 + g * (g + k)); y = np.empty_like(x); s1 = s2 = 0.0
    for i in range(len(x)): v3 = x[i] - s2; v1 = a[i] * s1 + a[i] * g[i] * v3; v2 = s2 + g[i] * a[i] * s1 + g[i] * g[i] * a[i] * v3; s1 = 2 * v1 - s1; s2 = 2 * v2 - s2; y[i] = v1 * k
    return y
def bubbles(n, rate, f, spread=.6, long=.05, up=1.6, shape=None, wrap=False):
    y = np.zeros(n + SR * 2); t = 0.0; end = n / SR
    while True:
        r = rate if shape is None else max(rate * np.interp(t / end, np.linspace(0, 1, len(shape)), shape), .5); t += rng.exponential(1 / r)
        if t >= end: break
        d = long * np.exp(rng.normal(0, .4)); m = span(d * 5); f1 = f * np.exp(rng.normal(0, spread)); u = np.arange(m) / SR; i = span(t); s = np.sin(2 * np.pi * np.cumsum(f1 * (1 + (up - 1) * np.minimum(u / (d * 3), 1))) / SR) * np.exp(-u / d) * np.minimum(u / .002, 1); m = min(m, len(y) - i); y[i:i + m] += s[:m] * np.exp(rng.normal(-.5, .5))
    if wrap: y[:SR * 2] += y[n:n + SR * 2][:min(SR * 2, n)] if n >= SR * 2 else 0
    return y[:n]
def thump(f, secs, drop=2.0): n = span(secs); u = np.arange(n) / SR; return np.sin(2 * np.pi * np.cumsum(f * (1 + (drop - 1) * np.exp(-u * 30))) / SR) * np.exp(-u / (secs * .22)) * np.minimum(u / .004, 1)
def room(x, secs=.6, dark=2500, wet=.25): n = span(secs); h = band(hiss(n) * np.exp(-np.linspace(0, 6.9, n)), 0, dark); h /= np.sqrt((h * h).sum()); m = len(x) + n; y = np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(h, m), m) * wet; y[:len(x)] += x; return y
def put(n, *parts):
    y = np.zeros(span(n))
    for s, at, k in parts: i = span(at); m = min(len(s), len(y) - i); y[i:i + m] += s[:m] * k
    return y


made = {}
def keep(name, x, peak=.8, top=8000, loop=False):
    x = band(np.asarray(x, float), 28, top); x = np.tanh(norm(x) * 1.3) / np.tanh(1.3)
    if not loop: f = min(1800, len(x) // 5); x[-f:] *= np.linspace(1, 0, f) ** 2; x[:40] *= np.linspace(0, 1, 40)
    made[name] = norm(x) * peak


def toot(secs, f, wet=.16):      # two lips, or so, that slap together: irregular, and lower towards the end
    n = span(secs); wob = 1 + .10 * slow(n, 11) + .05 * slow(n, 40); f0 = line(n, (0, f * .9), (.12, f * 1.15), (.55, f), (.85, f * .82), (1, f * .6)) * wob; p = (np.cumsum(f0) / SR) % 1; slap = np.where(p < .34, np.sin(np.pi * p / .34) ** 2, 0) - .25 * (p > .5); x = np.diff(slap, prepend=0) * 60 + slap
    x = x * (1 + .35 * slow(n, 60)) + hiss(n) * wet * (p < .4); return norm(1.0 * ring(x, line(n, (0, 260), (.2, 420), (.8, 330), (1, 230)), 2.6) + .6 * ring(x, line(n, (0, 700), (.3, 980), (1, 620)), 3.4) + .22 * ring(x, 2100, 3)) * line(n, (0, 0), (.04, 1), (.6, .85), (.92, .55), (1, 0))


keep('dump_toot', room(toot(.62, 104), .35, 2200, .12), .72, 5200)
keep('dump_toot_long', room(np.concatenate([toot(.85, 82), toot(.13, 120) * .7, np.zeros(span(.05)), toot(.20, 138) * .6]), .4, 2000, .14), .76, 5000)
n = span(.75); flap = .5 + .5 * np.sign(np.sin(2 * np.pi * np.cumsum(line(n, (0, 34), (.5, 29), (1, 21)) * (1 + .12 * slow(n, 12))) / SR)); s = norm(ring(hiss(n), 540, 1.6) + .5 * ring(hiss(n), 1500, 2)) * flap + .7 * toot(.75, 72, .3); keep('dump_raspberry', s * line(n, (0, 0), (.05, 1), (.75, .8), (1, 0)), .66, 6000)
n = span(.6); u = np.arange(n) / SR; keep('dump_splat', put(.6, (thump(92, .3, 2.4), 0, .9), (norm(band(hiss(n), 240, 3400)) * np.exp(-u / .045) * np.minimum(u / .002, 1), 0, .9), (norm(ring(hiss(n), line(n, (0, 420), (.3, 900), (1, 300)), 3)) * line(n, (0, 0), (.08, 1), (.3, .35), (1, 0)), .02, .6), (norm(bubbles(n, 40, 620, .5, .018, 1.7, [1, .8, .3, 0])), .05, .35)), .78, 6500)
n = span(4.2); w = hiss(n); rush = norm(ring(w, line(n, (0, 300), (.12, 900), (.6, 620), (1, 210)), 1.1)) * line(n, (0, 0), (.06, 1), (.55, .9), (.82, .35), (1, 0)); swirl = norm(ring(w, line(n, (0, 700), (.7, 420), (.88, 760), (1, 240)), 5) * (1 + .7 * np.sin(2 * np.pi * np.cumsum(line(n, (0, 3), (.6, 6), (.9, 13), (1, 16))) / SR))) * line(n, (0, 0), (.35, .3), (.8, 1), (.93, .8), (1, 0)); gl = norm(bubbles(n, 22, 260, .4, .045, 1.8, [0, .1, .3, .8, 1.4])); keep('dump_flush', room(put(4.4, (rush, 0, .8), (swirl, 0, .55), (gl, 0, .5), (thump(64, .5, 1.6), 3.75, .8)), .9, 2600, .3), .82, 7500)
def bell(secs, parts, die): m = span(secs); t = np.arange(m) / SR; return sum(k * np.sin(2 * np.pi * f * t + i) * np.exp(-t / (die * r)) for i, (f, k, r) in enumerate(parts)) * np.minimum(t / .0015, 1)
n = span(.5); u = np.arange(n) / SR; keep('dump_clank', room(put(.8, (bell(.6, [(312, 1, 1), (517, .8, .7), (841, .7, .5), (1370, .5, .35), (2210, .4, .25)], .12), 0, 1), (norm(band(hiss(n), 900, 6000)) * np.exp(-u / .012), 0, .6), (bell(.5, [(270, 1, .8), (455, .7, .6), (1190, .4, .3)], .10), .16, .8), (norm(band(hiss(n), 700, 5000)) * np.exp(-u / .010), .16, .5)), .5, 3000, .2), .62, 8000)
n = span(2.1); f0 = line(n, (0, 420), (.10, 742), (.80, 760), (1, 380)); t = 2 * np.pi * np.cumsum(f0 * (1 + .006 * slow(n, 7))) / SR; keep('dump_whistle', room((np.sin(t) + .7 * np.sin(t * 1.262) + .35 * np.sin(t * 2.01) + .22 * norm(band(hiss(n), 1500, 7000))) * line(n, (0, 0), (.07, 1), (.8, .9), (1, 0)), .8, 3200, .25), .55, 8000)
n = span(.7); f0 = line(n, (0, 620), (.25, 910), (.5, 700), (.75, 1010), (1, 640)) * (1 + .02 * slow(n, 25)); p = (np.cumsum(f0) / SR) % 1; keep('dump_squeak', room((ring((p < .2) * 1.0 - .2, 1900, 4) + .3 * np.sin(2 * np.pi * p)) * line(n, (0, 0), (.1, 1), (.42, .25), (.55, .9), (1, 0)), .3, 4000, .15), .34, 7000)
keep('dump_ding', room(bell(1.0, [(1318, 1, 1), (2637, .35, .6), (3951, .16, .35), (1975, .3, .7)], .26) + np.concatenate([np.zeros(span(.09)), bell(.91, [(1760, .9, 1), (3520, .3, .6)], .26)]), .5, 6000, .15), .42, 9000)
def cry(secs, a, b, c): m = span(secs); f0 = line(m, (0, a), (.22, b), (1, c)) * (1 + .02 * slow(m, 30)); p = (np.cumsum(f0) / SR) % 1; x = np.where(p < .3, np.sin(np.pi * p / .3), 0) - .19; return (ring(x, line(m, (0, 1300), (.3, 2300), (1, 1500)), 3) + .5 * ring(x, 3300, 4)) * line(m, (0, 0), (.08, 1), (.7, .7), (1, 0))
keep('dump_gull', room(put(1.75, (cry(.55, 700, 1150, 720), 0, 1), (cry(.34, 760, 1080, 760), .62, .8), (cry(.30, 740, 1040, 740), 1.0, .7), (cry(.28, 720, 1000, 700), 1.33, .55)), .7, 4500, .2), .40, 8000)
# two that go round and round: the end runs into the beginning
n = span(7.0); y = norm(bubbles(n, 7, 130, .55, .085, 1.5, wrap=True)) + .55 * norm(bubbles(n, 5, 240, .5, .05, 1.8, wrap=True)) + .25 * norm(bubbles(n, 9, 520, .5, .025, 1.6, wrap=True)); keep('dump_bubbles', y, .55, 3000, True)
n = span(4.0); u = np.arange(n) / SR; y = sum(k * np.sin(2 * np.pi * f * u + i) for i, (f, k) in enumerate(((49, 1.0), (98, .7), (147, .35), (196, .22), (294, .12)))) * (1 + .12 * np.sin(2 * np.pi * 3.0 * u)); m = n + SR; w = hiss(m); w = band(w, 200, 1500); r = np.linspace(0, 1, SR); q = w[:n].copy(); q[:SR] = q[:SR] * np.sqrt(r) + w[n:] * np.sqrt(1 - r); y = norm(y) + .32 * norm(q) * (1 + .5 * np.sin(2 * np.pi * 1.5 * u)); keep('dump_hum', y, .5, 2200, True)

wavs = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else ''; total = 0
for name, x in made.items():
    at = os.path.join(ROOT, 'assets/sounds', name + '.ogg'); x = np.clip(x, -1, 1).astype(np.float32)
    if wavs:
        with wave.open(os.path.join(wavs, name + '.wav'), 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes())
    aud.Sound.buffer(x.reshape(-1, 1), SR).write(at, SR, aud.CHANNELS_MONO, aud.FORMAT_FLOAT32, aud.CONTAINER_OGG, aud.CODEC_VORBIS, 96000); total += len(x) / SR
    print('SOUND %-16s %5.2f s, loudest %.2f, on average %.3f, %d KB' % (name, len(x) / SR, np.abs(x).max(), np.sqrt((x * x).mean()), os.path.getsize(at) // 1024))
print('SOUND', len(made), 'in all,', round(total, 1), 's')
