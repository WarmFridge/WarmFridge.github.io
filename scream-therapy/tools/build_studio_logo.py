#!/usr/bin/env python3
"""The name under the fridge, and what comes of it.
Usage: python3 tools/build_studio_logo.py open.png shut.png [logo.png]     (the two pictures are from build_studio.py)
It writes art/studio_a.png, one picture above the other as core/studio.gdshader wants them, and the open one by itself if you ask for it. Needs Chromium with Playwright for the letters."""
import os, subprocess, sys, tempfile
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); F = os.path.join(HERE, 'fonts'); TMP = tempfile.mkdtemp()

def letters(w):
    """White is how much of a letter there is. The edge is eaten a little, like an old print."""
    h = round(w * .625); s = w / 1600
    open(f'{TMP}/w.html', 'w').write(f"""<!doctype html><style>@font-face{{font-family:OS;src:url('file://{F}/old-standard-tt-700.ttf')}}@font-face{{font-family:SE;src:url('file://{F}/special-elite.ttf')}}*{{margin:0}}body{{background:#000}}</style>
<svg width="{w}" height="{h}" viewBox="0 0 1600 1000"><defs><filter id="r" x="-5%" y="-10%" width="110%" height="120%"><feTurbulence type="fractalNoise" baseFrequency=".035" numOctaves="3" seed="4" result="n"/><feDisplacementMap in="SourceGraphic" in2="n" scale="7"/></filter></defs>
<g filter="url(#r)"><text x="804" y="852" font-family="OS" font-size="152" letter-spacing="9" text-anchor="middle" fill="#fff">WARM FRIDGE</text></g><text x="813" y="920" font-family="SE" font-size="43" letter-spacing="26" text-anchor="middle" fill="#fff">GAMES</text></svg>""")
    open(f'{TMP}/w.js', 'w').write("const {chromium}=require('playwright');(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:%d,height:%d}});await p.goto('file://%s/w.html');await p.waitForTimeout(400);await p.screenshot({path:'%s/w.png'});await b.close()})()" % (w, h, TMP, TMP))
    subprocess.run(['node', f'{TMP}/w.js'], check=True, timeout=60); return np.asarray(Image.open(f'{TMP}/w.png').convert('L'), float) / 255

def under(path, w, lit, edge=0.):
    im = np.asarray(Image.open(path).convert('RGB').resize((w, round(w * .625)), Image.LANCZOS), float) / 255; h = im.shape[0]; k = letters(w)[..., None]; y, x = np.mgrid[0:h, 0:w]; x, y = x / w, y / h
    near = np.exp(-(((x - .57) / .34) ** 2 + ((y - .70) / .22) ** 2))[..., None]                   # the light falls on them from above, a little to the right
    big = np.array([.80, .72, .58]) * (.86 + .14 * near) + np.array([.24, .15, .02]) * near; small = np.array([.93, .47, .13]) * (.80 + .30 * near); c = np.where((y > .866)[..., None], small, big)
    if not lit: c = c * np.array([.15, .15, .15])
    if edge: q = np.clip(y / edge, 0, 1); im = im * (q * q * (3 - 2 * q))[..., None]                 # in the game nothing may show where the picture ends
    im = im * (1 - k * .96) + c * k; return Image.fromarray((np.clip(im, 0, 1) * 255 + .5).astype(np.uint8))

if __name__ == '__main__':
    a, b = under(sys.argv[1], 1024, True, .14), under(sys.argv[2], 1024, False, .14); W = Image.new('RGB', (1024, 1280)); W.paste(a, (0, 0)); W.paste(b, (0, 640)); W.save(os.path.join(HERE, '..', 'art', 'studio_a.png'))
    if len(sys.argv) > 3: under(sys.argv[1], Image.open(sys.argv[1]).width, True).save(sys.argv[3])
