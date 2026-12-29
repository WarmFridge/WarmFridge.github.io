#!/usr/bin/env python3
"""The figure in the window of the dark, cut out: r he stands straight, g he holds his head to one side, b and a how light falls on each of the two.
Usage: python3 tools/build_menu_night.py stills.png      (stills.png: two pictures of 1000 x 1000 side by side with a clear background, 1.98 m high, from the front)"""
import sys, os
import numpy as np
from PIL import Image, ImageFilter
HERE = os.path.dirname(os.path.abspath(__file__))
im = Image.open(sys.argv[1]).convert('RGBA'); out = []
for i in (0, 1):
    q = im.crop((i * 1000 + 250, 0, i * 1000 + 750, 1000)).resize((512, 1024), Image.LANCZOS); a = np.asarray(q, float) / 255; m = Image.fromarray((a[..., 3] * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.1))
    l = (a[..., :3] * (.35, .45, .20)).sum(-1) * a[..., 3]; out.append((np.asarray(m), np.clip(l ** .8 * 255, 0, 255).astype(np.uint8)))
Image.merge('RGBA', [Image.fromarray(x) for x in (out[0][0], out[1][0], out[0][1], out[1][1])]).save(os.path.join(HERE, '..', 'art', 'night_man.png'), optimize=True)
