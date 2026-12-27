"""Puts the single pieces out, shaded, ready for pack.gd: the ones that lie about on their own or are played with.
Blender -b --factory-startup -P tools/landfill/look.py [-- name ...]"""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from pieces import piece, SINGLE

if __name__ == '__main__':
    only = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else list(SINGLE)
    for n in only:
        src, tint, pale = SINGLE[n]; L = [piece(src, i, tint, pale) for i in range(3)]; low = L[0].p[:, 1].min(); size = float(np.ptp(L[0].p, axis=0).max()); L[0].bake(18, 0.5, floor=low - 0.01)
        from mathutils.kdtree import KDTree
        t = KDTree(len(L[0].p)); [t.insert(tuple(p), i) for i, p in enumerate(L[0].p)]; t.balance()
        for g in L[1:]: g.ao = np.array([L[0].ao[t.find(tuple(p))[1]] for p in g.p])
        write('one_' + n, L, [0, 0.006 + size * 0.006, 0.03 + size * 0.03])
    print('ONE %d pieces' % len(only))
