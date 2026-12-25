#!/usr/bin/env python3
"""How far a mouth is open during every line, from how loud it is: one letter for each 1/25 second, a shut to z wide. Writes core/mouths.gd.
    SPOKEN=<folder> python3 tools/mouths.py field_lines.json speaker ..."""
import json, os, sys
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfiltfilt
HERE = os.path.dirname(os.path.abspath(__file__)); RATE = 25; j = json.load(open(os.path.join(HERE, sys.argv[1]))); out = []
for k, (who, text) in j['lines'].items():
    if who not in sys.argv[2:]: continue
    r, x = wavfile.read(os.path.join(os.environ['SPOKEN'], k + '.wav')); x = x.astype(float); x = sosfiltfilt(butter(2, [250, 2800], 'band', fs=r, output='sos'), x); n = r // RATE
    e = np.sqrt([(x[i:i + n] ** 2).mean() for i in range(0, len(x) - n // 2, n)]); e = np.clip(e / np.quantile(e, .94), 0, 1) ** .75; e = np.convolve(np.pad(e, 1, 'edge'), [.2, .6, .2], 'valid'); out.append(f'\t"{k}": "' + ''.join(chr(97 + int(round(v * 25))) for v in e) + '",')
open(os.path.join(HERE, '..', 'core', 'mouths.gd'), 'w').write('class_name Mouths\n## How far open a mouth is while a line is spoken. Written by tools/mouths.py.\n\nconst RATE := 25.0\nconst SAID := {\n' + '\n'.join(out) + '\n}\n'); print(len(out), 'lines')
