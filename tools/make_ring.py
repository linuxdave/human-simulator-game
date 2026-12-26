"""A round patch of sand in the lawn behind the house, for Shove.   python3 make_ring.py <project folder>     (after make_world.py; once is enough)"""
import sys, numpy as np
from PIL import Image
P = sys.argv[1].rstrip('/') + '/assets/terrain/control.png'; AT, R = (114.0, 66.0), 5.6
im = np.array(Image.open(P)).astype(float); yy, xx = np.mgrid[0:im.shape[0], 0:im.shape[1]]; d = np.hypot(xx / 2 - 200 - AT[0], yy / 2 - 250 - AT[1])      # half a metre a dot; the picture starts at -200, -250
w = np.clip((R - d) / .7, 0, 1)[..., None]; Image.fromarray((im * (1 - w) + np.array([0, 255, 0, 0.]) * w).round().astype('uint8')).save(P); print('sand at', AT)
