"""What a walk of flash.tscn is by the words of WCAG 2.2: a flash is a pair of opposing changes of a tenth of full light or more, the darker side below 0.80, and more than three of them in a second are allowed only on less than a quarter of any field of ten degrees.
A field is a third by a third of the picture, 11 by 6 of the 32 by 18 spots, at every place where it fits. Changes count for a field on balance: what gets brighter there less what gets darker. The standard does not say what "at the same time" means, so one to eight frames are tried, and the worst counts.
  "$(path to a Python with numpy)" -I tests/world_polish/by_the_standard.py <folder that flash.tscn wrote with --out> [more folders]
Prints for every walk: how often a quarter of a field changes in the worst second (six are allowed), and the largest part of a field that changes more often than that (a quarter is allowed)."""
import glob
import os
import sys

import numpy as np

W, H, FIELD_W, FIELD_H, STEP, DARK = 32, 18, 11, 6, 0.10, 0.80
SPOTS = FIELD_W * FIELD_H
QUARTER = int(np.ceil(SPOTS / 4))


def turns(light):
    """+1 where a spot has just become brighter by a tenth, -1 where darker, as flash.gd counts it."""
    n = len(light)
    out = np.zeros((n, H, W), np.int8)
    top, low, way = light[0].copy(), light[0].copy(), np.zeros((H, W), np.int8)
    for f in range(1, n):
        v = light[f]
        rising = way >= 0
        top = np.where(rising, np.maximum(top, v), top)
        down = rising & (top - v >= STEP) & (v < DARK)
        falling = (way <= 0) & ~down
        low = np.where(falling, np.minimum(low, v), low)
        up = falling & (v - low >= STEP) & (low < DARK)
        low = np.where(down, v, low)
        top = np.where(up, v, top)
        way = np.where(down, -1, np.where(up, 1, way)).astype(np.int8)
        out[f] = up.astype(np.int8) - down.astype(np.int8)
    return out


def fields(a):
    """Sums over every place of a field."""
    c = np.zeros((a.shape[0], H + 1, W + 1), np.int32)
    c[:, 1:, 1:] = a.cumsum(1).cumsum(2)
    return (c[:, FIELD_H:, FIELD_W:] - c[:, :-FIELD_H, FIELD_W:] - c[:, FIELD_H:, :-FIELD_W] + c[:, :-FIELD_H, :-FIELD_W]).reshape(len(a), -1)


def walk(light):
    a = turns(light)
    n = len(a)
    best = np.zeros(SPOTS + 1, int)          # for so many spots of a field: changes to and fro in the worst second
    where = {}
    sums = np.concatenate([np.zeros((1, H, W), np.int32), a.astype(np.int32).cumsum(0)])
    sizes = np.arange(1, SPOTS + 1)
    for together in range(1, 9):
        first = np.maximum(np.arange(1, n + 1) - together, 0)
        net = fields(sums[1:] - sums[first])
        way = np.zeros((net.shape[1], SPOTS), np.int8)
        when = np.zeros((n, net.shape[1], SPOTS), bool)
        for f in range(n):
            now = np.where(net[f][:, None] >= sizes, 1, np.where(net[f][:, None] <= -sizes, -1, 0)).astype(np.int8)
            new = (now != 0) & (now != way)
            when[f] = new
            way = np.where(new, now, way)
        c = np.concatenate([np.zeros((1,) + when.shape[1:], np.int32), when.astype(np.int32).cumsum(0)])
        second = c[60:] - c[:-60] if n >= 60 else c[-1:]
        top = second.max((0, 1))
        for k in range(1, SPOTS + 1):
            if top[k - 1] > best[k]:
                best[k] = top[k - 1]
                f, place = np.unravel_index(second[:, :, k - 1].argmax(), second.shape[:2])
                where[k] = (int(f), np.flatnonzero(when[f:f + 60, place, k - 1]) + int(f), divmod(int(place), W - FIELD_W + 1), together)
    more = [k for k in range(1, SPOTS + 1) if best[k] > 6]
    k = max(more, default=QUARTER)
    return best[QUARTER], 100.0 * max(more, default=0) / SPOTS, where.get(k)


if __name__ == "__main__":
    bad = 0
    for folder in sys.argv[1:]:
        for path in sorted(glob.glob(os.path.join(folder, "*.luma"))):
            light = np.fromfile(path, "<u2").reshape(-1, H, W) / 65535.0
            often, part, where = walk(light)
            over = often > 6 or part >= 25.0
            bad += over
            print("STANDARD | %s | %-44s | %d changes a second on a quarter of a field, 6 allowed; more often than that at most on %.1f %% of a field, less than 25 allowed" % ("FAIL" if over else "PASS", os.path.basename(folder.rstrip("/")) + "/" + os.path.basename(path)[:-5], often, part))
            if over and where:
                print("STANDARD |      frames %s, columns %d-%d, rows %d-%d, %d frames taken as one" % (" ".join(map(str, where[1])), where[2][1], where[2][1] + FIELD_W - 1, where[2][0], where[2][0] + FIELD_H - 1, where[3]))
    print("STANDARD | %d over" % bad)
    sys.exit(1 if bad else 0)
