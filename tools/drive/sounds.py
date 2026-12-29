"""What the bridge to New Nibbling sounds like: assets/sounds/bridge_*.ogg. Worked out from pulses, noise, filters and echoes like those of the city; what it takes for that (line, band, ring, bell, room and so on) is the first part of tools/city_dress/sounds.py.
Blender -b --factory-startup -P tools/drive/sounds.py [-- folder for .wav copies [only these names …]]"""
import os, re
SHOP = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'city_dress', 'sounds.py')).read(); exec(compile(SHOP[:SHOP.index('# ---- at the door')], 'city_dress/sounds.py', 'exec')); rng = np.random.default_rng(705)
T = lambda n: np.arange(n) / SR

# The bell on the mast: brass, not large, struck once with a wooden clapper. It has two seconds until the next stroke, so it may ring.
keep('bridge_bell', room(put(2.4, (bell(2.3, [(311, .35, 1.5), (622, 1, 1), (746, .55, .8), (933, .35, .6), (1244, .60, .55), (1866, .22, .30), (2620, .10, .18), (624.2, .5, 1)], .52), 0, 1), (click(.05, 500, 3200, .006), 0, .22), (thump(155, .09, 1.4), 0, .25)), .7, 3600, .20), .46, 7000)
# The gates: a little motor, and the arm that rattles in its joint until it lies.
n = span(2.4); f0 = line(n, (0, 60), (.12, 148), (.86, 152), (1, 70)); z = lips(f0, .22); chat = put(2.4, *[(click(.05, 700, 3400, .008), t, float(rng.uniform(.25, .7))) for t in np.arange(.25, 2.1, .118)])
keep('bridge_gate', room(put(2.7, (norm(ring(z, 640, 3) + .6 * ring(z, 1480, 5)) * line(n, (0, 0), (.08, 1), (.88, .9), (1, 0)), 0, .55), (chat, 0, .45), (thump(120, .2, 1.7), 2.22, .8), (click(.07, 250, 2400, .012), 2.22, .6)), .35, 2600, .2), .40, 4200)
# The big wheels take hold: a clunk, the slack goes out of the teeth, and the load comes on.
tooth = lambda k: put(.4, (thump(88 * k, .34, 1.7), 0, 1), (bell(.3, [(233 * k, 1, 1), (411 * k, .6, .6), (870 * k, .25, .35)], .05), 0, .5), (click(.06, 200, 1900, .012), 0, .6))
n = span(1.5); groan = ring(lips(line(n, (0, 31), (.5, 44), (1, 39)) * (1 + .05 * slow(n, 11)), .2), line(n, (0, 260), (.5, 390), (1, 320)), 7) * line(n, (0, 0), (.25, 1), (.7, .7), (1, 0))
keep('bridge_start', room(put(2.0, (tooth(1), 0, 1), (tooth(1.12), .21, .6), (tooth(.94), .37, .75), (norm(groan), .30, .42)), .8, 1700, .28), .62, 3200)
keep('bridge_stop', room(put(1.4, (tooth(.9), 0, 1), (tooth(1.05), .13, .35), (click(.35, 90, 700, .11), .03, .35)), .8, 1500, .28), .58, 2800)
# Both leaves lie again: a great soft thud, a second one, and what is loose on them.
rattle = put(1.0, *[(bell(.2, [(f, 1, 1), (f * 1.9, .4, .5)], .02), t, .5 * .8 ** i) for i, (t, f) in enumerate(((.05, 420), (.13, 510), (.20, 390), (.31, 470), (.42, 440), (.60, 500)))])
keep('bridge_shut', room(put(2.0, (thump(52, .75, 1.6), 0, 1), (thump(64, .5, 1.5), .16, .55), (click(.5, 50, 420, .14), 0, .7), (rattle, .06, .22)), 1.0, 1100, .30), .78, 2400)
# The lever: a pawl over its teeth, and it is home.
keep('bridge_lever', room(put(.9, *[(put(.08, (click(.05, 900, 5000, .005), 0, .8), (thump(300, .05, 1.2), 0, .4)), t, .8) for t in (0, .075, .145, .21, .27)], (tooth(1.6), .35, 1)), .35, 2800, .18), .52, 5200)
# An arm that somebody has pushed aside: a plank that swings and does not mind.
n = span(1.1); u = T(n); f0 = 74 * (1 + .20 * np.exp(-u * 3.5) * np.sin(2 * np.pi * 7.5 * u)); wob = ring(lips(f0, .25), 330 * (1 + .5 * np.exp(-u * 2.5) * np.sin(2 * np.pi * 7.5 * u)), 6) * np.exp(-u / .30); keep('bridge_arm', room(put(1.3, (norm(wob), .01, .8), (thump(170, .14, 1.5), 0, .8), (click(.05, 500, 2600, .008), 0, .5)), .35, 2400, .16), .50, 4200)
# Off: the wheels stop humming, and there is nothing but air, going up.
n = span(1.5); u = np.linspace(0, 1, n); air = hiss(n); f = line(n, (0, 380), (.55, 1500), (1, 700)); keep('bridge_jump', room((norm(ring(air, f, 1.6)) + .5 * norm(ring(air, f * 2.1, 2.2))) * line(n, (0, 0), (.12, .7), (.5, 1), (1, 0)) + .35 * np.sin(2 * np.pi * np.cumsum(line(n, (0, 190), (.6, 520), (1, 610))) / SR) * line(n, (0, 0), (.1, .5), (.6, .35), (1, 0)) ** 1.5, .5, 3200, .18), .46, 5200)
# And down: four tyres, four springs.
n = span(.7); u = T(n); squeak = ring(lips(line(n, (0, 420), (.3, 610), (1, 480)), .14), 1250, 6) * np.exp(-((u - .20) / .10) ** 2); keep('bridge_land', room(put(1.0, (thump(68, .36, 2.0), 0, 1), (thump(82, .26, 1.8), .07, .6), (click(.14, 90, 1100, .035), 0, .8), (norm(squeak), .06, .16), (norm(squeak), .28, .07)), .35, 1700, .2), .72, 3600)
# The motors, as long as the leaves move: a hum, the teeth that come round, and it never ends.
n = span(3.0); u = T(n); hum = sum(k * np.sin(2 * np.pi * f * u + i) for i, (f, k) in enumerate(((49, 1), (98, .8), (147, .35), (196, .3), (294, .14)))); teeth = round_(n, *[(put(.16, (thump(118, .13, 1.4), 0, 1), (click(.03, 300, 1800, .006), 0, .5)), t, .5 + .12 * (i % 3)) for i, t in enumerate(np.arange(0, 3.0, .25))])
whine = np.sin(2 * np.pi * 392 * u + .6 * np.sin(2 * np.pi * 4 * u)) * (.75 + .25 * np.sin(2 * np.pi * 2 / 3 * u)); keep('bridge_motor', .30 * hum + .42 * teeth + .06 * whine + .05 * norm(endless(n, lambda m: band(hiss(m), 200, 1500, 1))), .42, 2200, loop=True)
# The boat with the long passenger: two toots, please.
def toot(secs, k): n = span(secs); f0 = 233 * k * line(n, (0, .90), (.12, 1), (.9, 1), (1, .95)); z = lips(f0, .30); return norm(mouth(z, (480, .45, 1), (930, .35, .7), (1900, .4, .25)) + .5 * mouth(lips(f0 * 1.498, .3), (700, .45, 1), (1400, .4, .4))) * line(n, (0, 0), (.08, 1), (.85, .9), (1, 0))
keep('bridge_toot', room(put(1.6, (toot(.32, 1), 0, .9), (toot(.72, 1), .46, 1)), 1.1, 1900, .30), .50, 3600)

exec(compile(SHOP[SHOP.index("rest = sys.argv"):], 'city_dress/sounds.py', 'exec'))
