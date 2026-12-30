#!/usr/bin/env python3
"""How far everybody's mouth is open in the doll shop, thirty times a second, from how loud they are: SPOKEN=<folder> python3 tools/build_doll_says.py
Writes episodes/no_strings_attached/says.json, for the grandmother (episodes/meet_your_match/him.gd) and for the dolls (doll.gd)."""
import json, os
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfiltfilt
HERE = os.path.dirname(os.path.abspath(__file__)); out = {}
for k in json.load(open(os.path.join(HERE, 'doll_lines.json')))['lines']:
    f = os.path.join(os.environ['SPOKEN'], k + '.wav')
    if not os.path.exists(f): print('no', k); continue
    r, x = wavfile.read(f); x = sosfiltfilt(butter(2, [250, 2800], 'band', fs=r, output='sos'), x.astype(float)); n = r // 30; e = np.sqrt([(x[i:i + n] ** 2).mean() for i in range(0, len(x) - n // 2, n)]); e = np.clip(e / np.quantile(e, .94), 0, 1) ** .75; e = np.convolve(np.pad(e, 1, 'edge'), [.2, .6, .2], 'valid'); out[k] = [round(float(v), 2) for v in e] + [0.0]
json.dump(out, open(os.path.join(HERE, '../episodes/no_strings_attached/says.json'), 'w')); print(len(out), 'lines')
