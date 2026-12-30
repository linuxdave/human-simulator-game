"""What it sounds like when a street falls over: assets/sounds/loose_*.ogg. Worked out from pulses, noise, filters and echoes like all the others; what it takes for that is the first part of tools/city_dress/sounds.py, and the sums at the end that write the files are its last.
Each of them is one blow and what it sets ringing. How loud and how high it is played says how hard the blow was and what was hit (Rumble._sound).
Blender -b --factory-startup -P tools/city_dress/loose_sounds.py [-- folder for .wav copies [only these names …]]"""
import os
SHOP = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'sounds.py')).read(); exec(compile(SHOP[:SHOP.index('# ---- at the door')], 'sounds.py', 'exec')); rng = np.random.default_rng(826)
T = lambda n: np.arange(n) / SR
def hops(secs, one, *when):		# it bounces: (when, how loud, how high)
	return put(secs, *[(one(k), t, a) for t, a, k in when])
def modes(secs, base, ratios, loud, die, spread=.55):		# something that rings: each part of the sound dies the sooner the higher it is
	return bell(secs, [(base * r, a, 1 / r ** spread) for r, a in zip(ratios, loud)], die)

# A chair of iron and slats: it comes down on one leg, then on another, and folds.
leg = lambda k: put(.30, (modes(.30, 395 * k, (1, 2.32, 3.71, 5.93, 8.7), (.8, 1, .75, .5, .3), .060), 0, .8), (click(.04, 900, 7000, .006), 0, .7), (thump(150 * k, .10, 1.5), 0, .45))
keep('loose_iron', room(hops(.75, leg, (0, 1, 1), (.075, .55, 1.12), (.17, .70, .90), (.225, .30, 1.25), (.35, .32, 1.05), (.44, .16, 1.18)), .35, 3600, .18), .60, 9000)
# Wood: dry, and soon over.
knock = lambda k: put(.22, (thump(172 * k, .11, 1.5), 0, .8), (modes(.2, 410 * k, (1, 2.1, 3.4, 5.2), (1, .7, .45, .2), .020), 0, .9), (click(.05, 500, 4200, .008), 0, .6))
keep('loose_wood', room(hops(.6, knock, (0, 1, 1), (.10, .42, 1.13), (.21, .26, .92), (.30, .12, 1.2)), .3, 2600, .16), .62, 6000)
# A crate: the boards give, and it comes down on a corner.
n = span(.22); crack = norm(band(hiss(n), 700, 5200) * np.exp(-T(n) / .030) + .8 * band(hiss(n), 300, 1600) * np.exp(-((T(n) - .035) / .012) ** 2))
keep('loose_crate', room(put(.75, (crack, 0, .75), (thump(104, .22, 1.7), .004, 1), (knock(.62), .02, .8), (knock(.75), .13, .6), (knock(.9), .235, .35), (knock(.7), .31, .22)), .38, 2200, .2), .70, 5200)
# A barrel is a drum that somebody has filled with nothing.
boom = lambda k: put(.6, (thump(86 * k, .42, 1.35), 0, 1), (modes(.5, 176 * k, (1, 1.62, 2.55, 3.9), (.9, .6, .35, .18), .085), 0, .6), (click(.05, 200, 2200, .010), 0, .5))
keep('loose_barrel', room(hops(1.0, boom, (0, 1, 1), (.23, .42, 1.07), (.40, .22, .96)), .5, 1500, .22), .72, 3600)
# Stone, and a tub of earth: one blow, and grit.
grit = put(.7, *[(click(.05, 900, 5200, .006), float(t), float(a)) for t, a in zip(np.sort(rng.uniform(.02, .6, 34)), np.linspace(.42, .06, 34) * rng.uniform(.4, 1, 34))])
keep('loose_stone', room(put(.9, (thump(57, .45, 1.9), 0, 1), (click(.2, 60, 620, .045), 0, .8), (modes(.2, 340, (1, 1.9, 3.1), (1, .6, .3), .018), 0, .4), (grit, .03, .5)), .4, 1500, .2), .78, 4200)
# Cups and saucers. They do not break; they complain.
cup_ = lambda k: put(.42, (modes(.42, 1880 * k, (1, 1.53, 2.31, 3.24, 4.4), (1, .7, .5, .35, .2), .085, .8), 0, .9), (click(.02, 2500, 11000, .003), 0, .6))
keep('loose_glass', room(hops(.8, cup_, (0, 1, 1), (.055, .5, 1.17), (.10, .65, .93), (.185, .35, 1.09), (.26, .22, 1.21), (.36, .12, .96)), .3, 5200, .12), .42, 11000)
# A bottle, whole: it hits the kerb and rolls.
flask = lambda k: put(.5, (modes(.5, 1015 * k, (1, 2.03, 2.71, 4.35), (1, .55, .6, .25), .125, .6), 0, 1), (click(.02, 1400, 8000, .004), 0, .7), (np.sin(2 * np.pi * 236 * k * T(span(.3))) * np.exp(-T(span(.3)) / .06), 0, .35))
keep('loose_bottle', room(hops(1.0, flask, (0, 1, 1), (.12, .45, 1.02), (.205, .30, .99), (.265, .20, 1.03), (.31, .13, 1), (.345, .09, 1.01)), .32, 4600, .14), .46, 9000)
# A tin, empty: tock, tock, and it is under a car.
tock = lambda k: put(.16, (modes(.16, 720 * k, (1, 1.83, 2.62, 4.1, 5.8), (1, .8, .6, .45, .25), .022), 0, 1), (click(.03, 1200, 8000, .005), 0, .7), (thump(240 * k, .05, 1.3), 0, .3))
keep('loose_tin', room(hops(.7, tock, (0, 1, 1), (.09, .55, 1.09), (.165, .40, .95), (.225, .28, 1.14), (.27, .18, 1.02), (.30, .10, 1.1)), .28, 4200, .14), .46, 9500)
# The bin itself: a bell that nobody would hang in a tower.
clang = lambda k: put(1.2, (modes(1.2, 134 * k, (1, 1.71, 2.42, 3.55, 5.1, 7.6, 11.3, 16.0), (.9, 1, .85, .8, .6, .42, .26, .14), .30, .62), 0, 1), (thump(78 * k, .30, 1.8), 0, .9), (click(.09, 300, 6500, .016), 0, .8))
keep('loose_bin', room(hops(1.5, clang, (0, 1, 1), (.19, .36, 1.06), (.34, .18, .97)), .55, 3000, .2), .78, 8000)
# Its lid, on its rim: it goes round and round, always lower and always faster, and then it lies.
rim = lambda k: modes(.42, 402 * k, (1, 1.63, 2.44, 3.8, 5.7), (1, .85, .7, .5, .3), .10, .7)
t, gap, L_ = .0, .205, []
while gap > .021: L_.append((t, .30 + .55 * gap / .205, 1.0 + .05 * (len(L_) % 2) + .012 * len(L_))); t += gap; gap *= .885
keep('loose_lid', room(put(t + .55, *[(rim(k), a, q) for a, q, k in L_], (clang(1.9)[:span(.5)], 0, .55), (click(.05, 700, 7000, .010), 0, .7), (clang(2.2)[:span(.4)], t, .35)), .42, 3600, .17), .58, 8500)
# A bag of something soft that is not all soft.
n = span(.5); crinkle = band(hiss(n), 1800, 8500) * np.maximum(slow(n, 55), 0) ** 2 * np.exp(-T(n) / .12); keep('loose_bag', room(put(.6, (thump(74, .22, 1.8), 0, 1), (click(.12, 90, 700, .035), 0, .7), (norm(crinkle), .01, .28)), .25, 1700, .12), .55, 6500)
# A tyre: it says its own name, twice.
bom = lambda k: put(.5, (np.sin(2 * np.pi * np.cumsum(92 * k * (1 + .55 * np.exp(-T(span(.5)) * 24))) / SR) * np.exp(-T(span(.5)) / .085), 0, 1), (modes(.4, 214 * k, (1, 1.48), (1, .45), .06), 0, .5), (click(.04, 150, 1300, .010), 0, .5))
keep('loose_rubber', room(hops(.95, bom, (0, 1, 1), (.27, .55, 1.05), (.47, .30, 1.08), (.62, .15, 1.1)), .3, 1300, .14), .66, 2600)
# A carton.
box_ = lambda k: put(.25, (thump(128 * k, .12, 1.5), 0, 1), (click(.09, 180, 1900, .020), 0, .85), (modes(.1, 300 * k, (1, 1.7), (1, .5), .015), 0, .4)); keep('loose_card', room(hops(.55, box_, (0, 1, 1), (.115, .40, 1.12), (.20, .20, .95)), .25, 1600, .12), .52, 3600)
# Paper that has somewhere to be.
n = span(.55); u = T(n); keep('loose_paper', band(hiss(n), 1500, 8200) * (.35 + .65 * np.abs(np.sin(2 * np.pi * (11 * u + 7 * u * u)))) ** 2 * line(n, (0, 0), (.06, 1), (.4, .6), (1, 0)) + .3 * norm(band(hiss(n), 300, 1500)) * line(n, (0, 0), (.05, .7), (.3, .2), (1, 0)), .30, 9000)
# A cone: it bends, and it does not hold it against anybody.
n = span(.62); u = T(n); f0 = (176 + 92 * (1 - np.exp(-u * 9))) * (1 + .13 * np.sin(2 * np.pi * 13.5 * u) * np.exp(-u * 4.2)); p = 2 * np.pi * np.cumsum(f0) / SR
keep('loose_cone', room(put(.8, ((np.sin(p) + .42 * np.sin(2.01 * p) + .2 * np.sin(3.02 * p) * np.exp(-u * 7)) * np.exp(-u * 6.0) * np.minimum(u / .003, 1), .008, .85), (bom(1.45), 0, .8), (click(.03, 300, 2600, .006), 0, .4)), .25, 2200, .12), .58, 4200)
# Leaves, and the earth they stood in.
n = span(.5); keep('loose_plant', put(.55, (thump(92, .16, 1.6), 0, .8), (click(.1, 120, 900, .03), 0, .5), (norm(band(hiss(n), 2300, 9000) * np.maximum(slow(n, 38), 0) * np.exp(-T(n) / .13)), .004, .6)), .42, 8500)
# An orange.
pock = lambda k: put(.14, (thump(206 * k, .085, 1.7), 0, 1), (click(.03, 250, 1500, .009), 0, .5)); keep('loose_fruit', room(hops(.6, pock, (0, 1, 1), (.14, .45, 1.1), (.245, .24, 1.16), (.32, .12, 1.2)), .2, 1300, .1), .50, 2800)
# A yellow duck.
n = span(.26); u = T(n); f0 = line(n, (0, 640), (.18, 1180), (.55, 1020), (1, 520)) * (1 + .02 * slow(n, 40)); quack = mouth(lips(f0, .30), (1250, .5, 1), (2900, .4, .6)) + .16 * band(hiss(n), 1500, 6000) * .4; one = quack * line(n, (0, 0), (.08, 1), (.7, .7), (1, 0)); keep('loose_duck', room(put(.62, (norm(one), 0, 1), (norm(one)[::1] * .8, .27, .45)), .2, 3000, .1), .42, 7000)
# An alarm clock that thinks it is seven.
n = span(.62); strike = put(.62, *[(modes(.25, 2030 * (1.0 if i % 2 else 1.06), (1, 2.74, 5.2), (1, .5, .25), .055, .5), .042 * i, .9 - .05 * i) for i in range(13)]); keep('loose_bell', room(strike, .25, 5200, .10), .36, 11000)
# A sign on a long steel post: everybody hears it, down to the harbour.
n = span(1.6); u = T(n); w = 1 + .022 * np.sin(2 * np.pi * 7.2 * u) * np.exp(-u * 1.7); post = sum(a * np.sin(2 * np.pi * np.cumsum(f * w) / SR + i) * np.exp(-u / d) for i, (f, a, d) in enumerate(((93, 1, .50), (257, .85, .36), (505, .6, .26), (832, .42, .17), (1246, .28, .11), (2050, .15, .06))))
keep('loose_pole', room(put(1.7, (norm(post) * np.minimum(u / .002, 1), 0, .85), (thump(70, .3, 1.8), 0, .8), (click(.06, 400, 5200, .010), 0, .7)), .5, 2800, .18), .72, 6500)
# Canvas: whoomp.
n = span(.7); u = T(n); keep('loose_cloth', room(put(.8, (norm(band(hiss(n), 60, 720)) * (np.exp(-((u - .06) / .045) ** 2) + .55 * np.exp(-((u - .24) / .05) ** 2) + .3 * np.exp(-((u - .42) / .06) ** 2)), 0, 1), (thump(64, .25, 1.6), .03, .7), (norm(band(hiss(n), 900, 4200)) * np.exp(-((u - .07) / .03) ** 2), 0, .25)), .3, 1400, .15), .55, 3800)
# Somebody small says what he thinks of it, on the way out.
n = span(.40); u = T(n); peep = lambda a, b: norm(mouth(lips(line(n, (0, a), (.35, b), (1, a * .82)) * (1 + .05 * np.sin(2 * np.pi * 31 * u)), .3), (2500, .4, 1), (4200, .35, .6))) * line(n, (0, 0), (.1, 1), (.6, .7), (1, 0)); keep('loose_squeak', put(.75, (peep(1500, 2150)[:span(.16)] * line(span(.16), (0, 1), (.7, 1), (1, 0)), 0, .8), (peep(1650, 2300)[:span(.13)] * line(span(.13), (0, 1), (.7, 1), (1, 0)), .19, .7), (peep(1420, 1950), .34, 1)), .30, 9000)
# A chicken, who has nothing to do with it: buk, buk, bukaaak.
def buk(secs, a, b, wide=.34): n = span(secs); z = lips(line(n, (0, a), (.30, b), (1, a * .78)) * (1 + .03 * np.sin(2 * np.pi * 26 * T(n))), wide); return norm(mouth(z, (980, .5, 1), (1750, .45, .8), (3300, .35, .4)) + .10 * band(hiss(n), 900, 4500)) * line(n, (0, 0), (.07, 1), (.7, .8), (1, 0))
keep('loose_cluck', room(put(1.35, (buk(.085, 430, 520), 0, .6), (buk(.085, 440, 540), .15, .65), (buk(.09, 430, 560), .29, .75), (buk(.52, 470, 930, .30), .44, 1)), .22, 2800, .1), .46, 7500)
# A piano says everything it knows, at once.
def strings(notes, secs):
	n = span(secs); u = T(n); s = np.zeros(n)
	for k in notes:
		f = 27.5 * 2 ** (k / 12); s += sum(np.sin(2 * np.pi * f * h * np.sqrt(1 + .0005 * h * h) * u + rng.uniform(0, 6.28)) * .74 ** h * np.exp(-u * (1.0 + .42 * h) * (f / 180) ** .45) for h in range(1, 9) if f * h < 8000)
	return norm(s) * np.minimum(u / .003, 1)
keep('loose_piano', room(put(2.6, (strings((7, 14, 19, 20, 26, 31, 33, 38, 45), 2.5), 0, 1), (thump(58, .4, 1.8), 0, .75), (knock(.55), .004, .6), (strings((24, 25, 29, 36, 41, 42, 49), 2.0), .23, .52), (knock(.7), .23, .35), (strings((50, 57, 58, 64), 1.4), .43, .26)), .5, 2600, .2), .70, 6500)
# A gas bottle, empty since Tuesday: bong.
bong = lambda k: put(1.3, (modes(1.3, 262 * k, (1, 1.51, 2.27, 2.98, 4.1, 5.8), (1, .75, .5, .4, .22, .12), .34, .5), 0, 1), (thump(96 * k, .16, 1.5), 0, .6), (click(.03, 500, 6000, .006), 0, .5))
keep('loose_gas', room(hops(1.7, bong, (0, 1, 1), (.21, .42, 1.03), (.37, .20, .99), (.48, .10, 1.02)), .45, 3200, .18), .60, 7000)
# A hydrant goes: a bolt, the iron, and then a great deal of water that has waited for this.
n = span(1.5); u = T(n); keep('loose_break', room(put(1.7, (thump(62, .4, 1.9), 0, 1), (clang(1.55), 0, .7), (clang(.8)[:span(.5)], .05, .35), (norm(band(hiss(n), 220, 5200, 1)) * line(n, (0, 0), (.05, .2), (.22, 1), (.6, .7), (1, 0)), .05, .6)), .5, 2600, .2), .82, 7000)
# The water, as long as it stands there: it never ends.
n = span(3.2); keep('loose_water', endless(n, lambda m: norm(band(hiss(m), 380, 7200, 1)) * (1 + .22 * slow(m, 11)) + .85 * norm(band(hiss(m), 70, 380)) * (1 + .35 * slow(m, 7)) + .25 * norm(band(hiss(m), 28, 90)) * (1 + .4 * slow(m, 5))), .62, 7500, loop=True)

exec(compile(SHOP[SHOP.index("rest = sys.argv"):], 'sounds.py', 'exec'))
