"""What it sounds like when somebody drives a car or a helicopter into something: assets/sounds/crash_*.ogg, car_*.ogg, cap_*.ogg, heli_*.ogg and two for whoever has been thrown out of it. Worked out from pulses, noise, filters and echoes like all the noises of the city; what it takes for that is the first part of tools/city_dress/sounds.py.
Blender -b --factory-startup -P tools/crash/sounds.py [-- folder for .wav copies [only these names …]]"""
import os, re
SHOP = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'city_dress', 'sounds.py')).read(); exec(compile(SHOP[:SHOP.index('# ---- at the door')], 'city_dress/sounds.py', 'exec')); rng = np.random.default_rng(2612)
T = lambda n: np.arange(n) / SR


# ---- sheet metal ---------------------------------------------------------------------------------------------------------------
def sheet(secs, k, die):		# a bonnet that has been struck: many tones that have nothing to do with one another
	return bell(secs, [(f * k, a, r) for f, a, r in ((183, 1, 1), (271, .8, .8), (402, .7, .7), (588, .6, .5), (811, .45, .42), (1190, .35, .3), (1730, .25, .2), (2480, .16, .14))], die)
def crumple(secs, many, k, low=300, high=4200):		# folds that spring over one after another, thick at first and then fewer
	at = np.sort(rng.random(many) ** 1.9) * secs * .86; return put(secs, *[(click(.05, low * float(rng.uniform(.7, 1.6)), high * float(rng.uniform(.5, 1.2)), float(rng.uniform(.003, .013))), t, float(rng.uniform(.3, 1)) * (1 - .75 * t / secs)) for t in at], *[(sheet(.12, k * float(rng.uniform(.8, 2.1)), .02), t, .30 * float(rng.random())) for t in at[::3]])
keep('crash_soft', room(put(.75, (thump(92, .22, 1.8), 0, 1), (sheet(.4, 1.25, .055), 0, .55), (click(.08, 180, 1700, .014), 0, .6), (crumple(.22, 7, 1.4), .015, .25)), .35, 2200, .18), .60, 4200)
keep('crash_mid', room(put(1.15, (thump(74, .34, 2.1), 0, 1), (sheet(.6, 1.0, .09), 0, .60), (click(.16, 120, 1900, .035), 0, .75), (crumple(.50, 24, 1.2), .01, .60), (sheet(.3, 1.7, .05), .21, .22)), .5, 2400, .20), .74, 5200)
bits = put(1.3, *[(bell(.3, [(f, 1, 1), (f * 1.83, .5, .6), (f * 2.71, .3, .4)], .045), t, k) for t, f, k in ((.34, 930, .5), (.47, 1240, .35), (.58, 760, .45), (.71, 1420, .25), (.80, 1010, .3), (.96, 1330, .18), (1.06, 880, .15))])
keep('crash_big', room(put(1.9, (thump(56, .55, 2.4), 0, 1), (thump(88, .3, 1.7), .05, .5), (sheet(.9, .82, .13), 0, .62), (click(.30, 80, 1700, .07), 0, .85), (crumple(.85, 52, 1.0), .01, .80), (bits, .1, .50)), .8, 2300, .24), .86, 5600)
n = span(.85); rub = norm(ring(hiss(n), line(n, (0, 1500), (.4, 2300), (1, 1300)), 5)) + .7 * norm(ring(hiss(n) * (.5 + .5 * np.abs(slow(n, 45))), line(n, (0, 610), (.5, 820), (1, 540)), 8)); keep('car_scrape', room((rub * (.7 + .3 * np.clip(slow(n, 26), -1, 1.5))) * line(n, (0, 0), (.08, 1), (.7, .8), (1, 0)), .3, 2600, .16), .46, 5200)
# A headlamp that goes out: small round tones, nothing that sounds sharp.
keep('car_tinkle', room(put(1.0, *[(bell(.35, [(f, 1, 1), (f * 2.02, .35, .5), (f * 3.1, .12, .3)], .07), t, k) for t, f, k in ((0, 1568, .8), (.05, 2093, .6), (.12, 1760, .55), (.17, 2637, .4), (.27, 2349, .35), (.36, 1976, .3), (.50, 2794, .2), (.61, 2217, .15))], (click(.05, 900, 5200, .008), 0, .5)), .4, 5200, .2), .40, 7600)
# A bumper or a door meets the road, once and once more, and lies.
clang = lambda k: put(.5, (sheet(.45, 1.6 * k, .075), 0, 1), (thump(140 * k, .1, 1.5), 0, .6), (click(.03, 500, 4200, .006), 0, .6)); keep('car_part', room(put(1.25, (clang(1), 0, 1), (clang(1.18), .27, .6), (clang(.92), .44, .38), (clang(1.3), .56, .22), (clang(1.24), .64, .14)), .4, 3200, .18), .60, 5600)


# ---- the engine ----------------------------------------------------------------------------------------------------------------
def putt(k, f=62): m = span(.16); u = T(m); return norm(thump(f * k, .16, 1.9) + .55 * mouth(hiss(m) * np.exp(-u / .03), (420 * k, .6, 1), (1100 * k, .5, .5)))
keep('car_cough', room(put(1.05, (putt(1.0), 0, .8), (putt(.86), .13, 1), (putt(1.3), .21, .45), (putt(.72), .38, .9), (norm(ring(hiss(span(.32)), line(span(.32), (0, 700), (1, 380)), 2.2)) * line(span(.32), (0, 0), (.12, 1), (1, 0)), .42, .30), (putt(1.05), .74, .4)), .35, 1500, .2), .66, 2800)
# A kettle: first it only breathes, then it finds its note, and that climbs.
n = span(3.2); u = np.linspace(0, 1, n); f0 = line(n, (0, 900), (.18, 1480), (.42, 1980), (.82, 2560), (1, 2680)) * (1 + .010 * np.sin(2 * np.pi * 6.1 * T(n)) + .004 * slow(n, 12)); ph = 2 * np.pi * np.cumsum(f0) / SR; tone = np.sin(ph) + .22 * np.sin(2 * ph + .4) + .10 * np.sin(1.498 * ph)
rattle = put(3.2, *[(bell(.12, [(620 * k, 1, 1), (1090 * k, .6, .6), (1870 * k, .3, .4)], .018), t, .55) for t, k in zip(np.sort(rng.uniform(.4, 2.9, 34)), rng.uniform(.9, 1.15, 34))]); gurgle = norm(ring(hiss(n), 240 * (1 + .5 * np.clip(slow(n, 14), -1, 1)), 6)) * line(n, (0, .3), (.2, 1), (1, .8))
keep('car_kettle', room(tone * line(n, (0, 0), (.16, .22), (.40, .85), (.92, 1), (1, 0)) + .28 * norm(ring(hiss(n), f0, 7)) * line(n, (0, .6), (.3, 1), (1, .3)) + .22 * gurgle + .20 * rattle[:n], .5, 3600, .2), .50, 6400)
n = span(1.6); keep('car_steam', norm(ring(hiss(n), line(n, (0, 2300), (.2, 3300), (1, 2500)), 1.2)) * line(n, (0, 0), (.06, 1), (.4, .6), (1, 0)), .30, 7000)


# ---- whoomp --------------------------------------------------------------------------------------------------------------------
# Deep, round and soft: a very big cushion that somebody has let go of. No bang, nothing that hurts in the ears.
n = span(2.9); u = T(n); body = np.sin(2 * np.pi * np.cumsum(38 + 44 * np.exp(-u * 9)) / SR) * np.minimum(u / .012, 1) * np.exp(-u / .42); air = band(hiss(n), 40, 700) * np.minimum(u / .020, 1) * np.exp(-u / .30); roll = band(hiss(n), 30, 210) * (.6 + .4 * np.clip(slow(n, 7), -1, 1.5)) * line(n, (0, 0), (.08, 1), (.4, .5), (1, 0))
keep('car_burst', room(put(3.3, (body, 0, 1), (norm(air), 0, .62), (norm(roll), .05, .40), (thump(66, .5, 1.6), .16, .35)), 1.3, 900, .34), .92, 2600)
def boing(k, secs=1.35, wob=9.0): n = span(secs); u = T(n); f = 196 * k * (1 + .42 * np.exp(-u * 2.2) * np.sin(2 * np.pi * wob * u * (1 + .5 * u)) + .16 * u); ph = 2 * np.pi * np.cumsum(f) / SR; return (np.sin(ph) + .55 * np.sin(2.76 * ph) * np.exp(-u * 3) + .30 * np.sin(5.4 * ph) * np.exp(-u * 6)) * np.exp(-u / .38) * np.minimum(u / .003, 1)
keep('car_boing', room(put(2.0, (boing(1), .10, 1), (boing(1.5, .9, 12), .46, .45), (boing(2.05, .7, 14), .78, .25), (bits, .55, .30)), .5, 3800, .2), .62, 5600)


# ---- a hub cap -----------------------------------------------------------------------------------------------------------------
# It rolls for 3.3 seconds, slower and slower, and then it turns on its edge for one and a half more: wowowowow, ever faster and flatter, until it lies. As long as MuseHubCap takes for it.
n = span(3.3); u = np.linspace(0, 1, n); go = 1 - .85 * u; hum = norm(ring(hiss(n), 1150 * (.8 + .25 * go), 9) + .8 * ring(hiss(n), 2050 * (.85 + .2 * go), 11)) * (.45 + .55 * np.abs(np.sin(np.pi * np.cumsum(3.2 * go) / SR))) * line(n, (0, 0), (.04, 1), (.7, .6), (1, .5))
m = span(1.55); v = np.linspace(0, 1, m); rate = 6.0 + 30 * v ** 2.2; ph = 2 * np.pi * np.cumsum(rate) / SR; wow = np.maximum(np.sin(ph), 0) ** 3; plate = bell(1.55, [(870, 1, 9), (1390, .7, 9), (2210, .45, 9), (3170, .2, 9)], 1.0) * wow * (1 - v) ** .5; scrub = norm(ring(hiss(m), 1700 + 700 * v, 5)) * wow * (1 - v) ** .4
keep('cap_roll', room(put(5.3, (hum, 0, .42), (norm(plate), 3.3, .85), (scrub, 3.3, .30), (bell(.3, [(870, 1, 1), (1390, .6, .7), (2210, .4, .5)], .05), 4.84, .5)), .35, 4200, .14), .52, 6400)


# ---- whoever has been thrown out ------------------------------------------------------------------------------------------------
keep('thud_soft', room(put(.45, (thump(84, .26, 1.9), 0, 1), (click(.10, 90, 900, .022), 0, .5), (norm(ring(hiss(span(.18)), 520, 1.6)) * np.exp(-T(span(.18)) / .04), .015, .22)), .22, 1200, .14), .66, 1900)
def tweet(k, secs=.16, up=1.0): n = span(secs); f = 2500 * k * line(n, (0, .82), (.35, 1.18 * up), (1, .92)) * (1 + .03 * np.sin(2 * np.pi * 38 * T(n))); ph = 2 * np.pi * np.cumsum(f) / SR; return (np.sin(ph) + .12 * np.sin(2 * ph)) * line(n, (0, 0), (.15, 1), (.6, .8), (1, 0))
keep('daze_birds', room(put(2.5, (tweet(1), 0, .8), (tweet(1.12, .12), .19, .7), (tweet(.94, .20), .34, .8), (tweet(1.05), .80, .6), (tweet(1.18, .11), .97, .55), (tweet(1.18, .11), 1.10, .5), (tweet(.92, .22), 1.26, .6), (tweet(1.02), 1.74, .4), (tweet(1.14, .12), 1.91, .35), (bell(1.2, [(1318, 1, 1), (1975, .5, .7)], .3), .02, .16), (bell(1.2, [(1568, 1, 1), (2349, .5, .7)], .3), .82, .12)), .5, 5200, .2), .40, 7600)


# ---- a helicopter ---------------------------------------------------------------------------------------------------------------
# A blade meets a wall: it sings, and something clacks.
keep('heli_blade', room(put(1.1, (click(.05, 300, 4800, .009), 0, 1), (bell(.8, [(512, 1, 1), (1180, .7, .7), (2260, .45, .4), (3420, .2, .25)], .11), 0, .7), (thump(98, .16, 1.7), 0, .7), (click(.04, 500, 4200, .007), .09, .55), (click(.04, 400, 3200, .007), .17, .35)), .45, 3200, .2), .70, 6200)
# Its engine gives up: a whine that sinks, blades that beat slower and slower and not evenly, and a groan.
n = span(4.2); u = np.linspace(0, 1, n); f0 = line(n, (0, 640), (.25, 520), (.6, 300), (1, 120)) * (1 + .03 * slow(n, 5)); whine = norm(ring(lips(f0, .3), f0 * 2.02, 5)) * line(n, (0, .4), (.1, 1), (.7, .6), (1, 0)); beat = put(4.2, *[(put(.2, (thump(70, .16, 1.6), 0, 1), (click(.10, 120, 900, .02), 0, .6)), t, .9) for t in np.cumsum(np.linspace(.085, .33, 22) * (1 + rng.uniform(-.25, .25, 22))) if t < 3.9])
groan = norm(ring(lips(line(n, (0, 58), (.5, 41), (1, 30)) * (1 + .06 * slow(n, 9)), .2), line(n, (0, 420), (.5, 300), (1, 220)), 7)) * line(n, (0, 0), (.2, 1), (.8, .8), (1, 0)); keep('heli_fail', room(.42 * whine + .85 * beat[:n] + .40 * groan, .6, 1900, .2), .70, 3600)
# It has been too hard a landing for the skids: they bend, and spring back a little.
n = span(.7); keep('heli_skid', room(put(1.1, (thump(76, .3, 1.8), 0, 1), (sheet(.5, 1.35, .08), 0, .5), (norm(ring(lips(line(n, (0, 210), (.3, 330), (1, 170)), .16), line(n, (0, 900), (.3, 1300), (1, 760)), 8)) * line(n, (0, 0), (.1, 1), (1, 0)), .05, .38)), .4, 2300, .2), .66, 4400)
# Its rotor, round and round: 24 beats in 2.7 seconds, and every fourth one a little heavier, as one blade always is. Soft and low, because whoever flies has music to listen to.
n = span(2.7); u = T(n); whup = lambda k: put(.17, (thump(56 * k, .14, 1.5), 0, 1), (norm(mouth(hiss(span(.15)), (230 * k, .7, 1), (600 * k, .6, .4))) * line(span(.15), (0, 0), (.3, 1), (1, 0)), 0, .55)); beats = round_(n, *[(whup(1.05 if i % 4 == 0 else 1.0), i * 2.7 / 24, 1.0 if i % 4 == 0 else .80) for i in range(24)])
hum = sum(a * np.sin(2 * np.pi * round(f * 2.7) / 2.7 * u + i) for i, (f, a) in enumerate(((93, 1), (186, .55), (279, .30), (373, .16), (745, .05)))); keep('heli_fly', norm(beats) + .11 * hum + .10 * norm(endless(n, lambda m: norm(band(hiss(m), 260, 1500, 1)))), .50, 2400, True)


# ---- what stands there ----------------------------------------------------------------------------------------------------------
# A lamp post that somebody has driven into rings for a while; a tree only rustles, all of its leaves at once.
keep('post_ring', room(put(2.4, (bell(2.3, [(147, 1, 1), (392, .7, .8), (731, .45, .6), (1163, .28, .4), (1748, .14, .25)], .55), 0, 1), (click(.05, 200, 2600, .009), 0, .6), (thump(82, .2, 1.6), 0, .5)), .6, 2600, .22), .50, 4200)
n = span(1.9); keep('tree_shake', room(norm(norm(band(hiss(n), 1500, 7000, 1)) * (.25 + .75 * np.clip(slow(n, 9), 0, 2)) + .45 * norm(band(hiss(n), 500, 2400)) * (.4 + .6 * np.clip(slow(n, 6), 0, 2))) * line(n, (0, 0), (.05, 1), (.3, .55), (.6, .25), (1, 0)), .35, 4200, .12), .40, 8500)

exec(compile(SHOP[SHOP.index("rest = sys.argv"):], 'city_dress/sounds.py', 'exec'))
