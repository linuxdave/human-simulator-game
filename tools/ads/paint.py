"""Paints the advertisements of the six friends: the boards along the road, those on the roofs, and what hangs at their shops.
  <Blender>/Contents/Resources/<version>/python/bin/python3 tools/ads/paint.py [--only board_otto,roof_dax] [--at once, 5]
Nobody needs to know that: tools/paint_signs.gd calls it, and also when a friend has been given another name (data/friends/friends.json). What the friends and their shops are called stands there and nowhere else; what they shout stands in brands.json;
and the street of each shop is the one in which its house really stands (data/city_dress/plan.json).
It writes assets/signs/<sheet>.webp with its relief (_n), and data/friends/ads.json: who stands in front of which sheet, and where something is written on it."""
import json, os, subprocess, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import campaigns, press, shops
from ink import *
from paper import *

SAYS = os.path.join(ROOT, "data", "friends", "ads.json")
SIX = ("otto", "ciaran", "dax", "roland", "turtle", "ottobot")
# sheet -> campaign, how wide and high it is drawn, metres in the world for each metre of the drawing, dots to the metre of the drawing, the torn corner
SHEETS = {"board_" + q: (q, 12.0, 5.0, 1.0, 256.0, t) for q, t in zip(SIX + ("all", "home"), ((0.1, 4.95, 0.5), (11.95, 4.95, 0.45), (11.9, 0.05, 0.5), (0.05, 0.05, 0.35), (11.95, 0.05, 0.5), (11.95, 4.9, 0.45), (11.95, 4.95, 0.6), (11.95, 0.05, 0.45)))}
SHEETS.update({"roof_" + q: (q, 10.0, 5.0, 0.64, 204.8, None) for q in SIX})
# the shops themselves: what is over the door is as wide as the house can carry
SHEETS.update({"shop_" + q: (q, 12.0, 3.0, w / 12.0, 2048 / 12.0, None) for q, w in zip(SIX, (4.4, 5.0, 4.4, 4.4, 5.0, 5.2))}); SHEETS.update({"hang_" + q: (q, 3.4, 3.0, 0.30, 320.0, None) for q in SIX}); SHEETS.update({"poster_" + q: (q, 2.0, 3.0, 0.17, 256.0, None) for q in SIX})
SHEETS["poster_unplace"] = ("unplace", 2.0, 2.9, 0.24, 340.0, None)        # the travel poster that used to hang on two of the big boards
BY = {"shop": lambda q: shops.FRONT[q], "hang": shops.hang, "poster": lambda q: shops.holiday if q == "unplace" else shops.poster(q)}


def streets():
    """In which street each of the six houses stands."""
    plan = json.load(open(os.path.join(ROOT, "data", "city_dress", "plan.json"))); at = {h["id"]: h["street"] for p in plan["plots"] for h in p["houses"]}; return {q: at[f["house"]] for q, f in FRIENDS.items()}


def told(who, street): f = dict(FRIENDS[who]); f.update({k: BRANDS[who][k] for k in ("line", "small", "poster")}, street=street[who]); return f


def ghost(s, figures, near):
    """The soft shadow that each of the plywood friends always leaves on the paper behind it."""
    cut = json.load(open(os.path.join(ROOT, "data", "friends", "cutouts.json")))
    for who, cx, cy, z, flip, low in figures:
        a = np.array(cut[who]["outline"]).reshape(-1, 2) * z * [-1 if flip else 1, 1] + [cx, cy]; m = pen.fill(s.w, s.h, [(a * s.k, True)]) * (s.Y < low); m = s.soft(s.move(m, near * 0.05, near * 0.10), near * 0.085); s.a *= 1 - 0.50 * m[..., None]


def sheet(name):
    t = time.time(); what, W, H, real, k, torn = SHEETS[name]; street = streets(); s = Paper(W, H, k); who = {"all": "otto", "home": "otto", "unplace": "otto"}.get(what, what); kind = name.split("_")[0]; figures = (BY[kind](what) if kind in BY else campaigns.ALL[what])(s, told(who, street), BRANDS[who]); ghost(s, figures, {"board": 1.0, "roof": 1.5625}.get(kind, 0.75))
    a, n = press.enamel(s.a, s.up, k, sum(ord(c) * (i + 3) for i, c in enumerate(name)), 0.0 if kind == "poster" else 1.0) if kind in BY else press.weather(s.a, s.up, k * 1.0, sum(ord(c) * (i + 3) for i, c in enumerate(name)), 6 if W > 11 else 4, 0.5, s.lines, torn); a = np.dstack([a, s.cut]) if hasattr(s, "cut") else a; save(OUT + name + ".webp", a, 96); save(OUT + name + "_n.webp", n, 95)
    side = min(min(l[0], l[1], W - l[0] - l[2], H - l[1] - l[3]) for l in s.lines); friends = [q[0] for q in figures]
    out = {"campaign": what, "size": [round(W * real, 3), round(H * real, 3)], "friends": friends, "names": [FRIENDS[q]["sign"] for q in friends or [what] if q in FRIENDS], "street": street[who] if what not in ("all", "unplace") else "", "worn": [list(torn)] if torn else [], "figures": [[q[0], round(q[1] * real, 4), round(q[2] * real, 4), round(q[3] * real, 7), bool(q[4]), round(q[5] * real, 3)] for q in figures], "lines": [[round(v * real, 4) for v in l] for l in s.lines]}
    print("%-14s %d x %d dots, %.2f x %.2f m, nearest to the edge %.2f m, %.0f s" % (name, a.shape[1], a.shape[0], *out["size"], side * real, time.time() - t), flush=True); return out


def main():
    a = sys.argv[1:]; only = a[a.index("--only") + 1].split(",") if "--only" in a else list(SHEETS); at_once = int(a[a.index("--at") + 1]) if "--at" in a else 5
    if "--one" in a: json.dump(sheet(a[a.index("--one") + 1]), open(a[a.index("--one") + 2], "w")); return
    todo = [q for q in only if q in SHEETS]; busy = []; say = json.load(open(SAYS)) if os.path.exists(SAYS) else {"what": "Written by tools/ads/paint.py: which of the friends stand sawn out of plywood in front of which advertisement (who, x and y of the middle of the face from the upper left corner, metres to a point of data/friends/cutouts.json, mirrored, how far down the wood goes), and where something is written on it (x, y, wide, high). Metres. fronts: the colours of the six shops. plate: where the plate with the name lies on a round sign (parts of its drawing, 3.4 wide).", "sheets": {}}; bad = 0
    tmp = lambda q: os.path.join(ROOT, "tools", "ads", ".%s.json" % q)
    while todo or busy:
        while todo and len(busy) < at_once: q = todo.pop(0); busy.append((q, subprocess.Popen([sys.executable, os.path.abspath(__file__), "--one", q, tmp(q)])))
        for q, p in list(busy):
            if p.poll() is None: continue
            busy.remove((q, p)); bad += p.returncode != 0
            if os.path.exists(tmp(q)): say["sheets"][q] = json.load(open(tmp(q))); os.remove(tmp(q))
        time.sleep(0.1)
    say["sheets"] = {q: say["sheets"][q] for q in SHEETS if q in say["sheets"]}; say["fronts"] = {q: {"wood": BRANDS[q]["wood"], "cloth": BRANDS[q]["cloth"], "house": FRIENDS[q]["house"]} for q in SIX}; say["plate"] = list(shops.PLATE); json.dump(say, open(SAYS, "w"), indent=1); print("ADS | %d sheets painted%s" % (len(only) - bad, ", %d FAILED" % bad if bad else "")); sys.exit(1 if bad else 0)


if __name__ == "__main__": main()
