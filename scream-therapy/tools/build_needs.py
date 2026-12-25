#!/usr/bin/env python3
"""Writes core/needs_list.gd: which files each scene is made of, so that they can be fetched ahead (core/needs.gd). Plays the start of every scene without a screen.
Usage: python3 tools/build_needs.py [path of godot]. Run it again when a scene uses new art."""
import os, re, subprocess, sys
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'); GODOT = sys.argv[1] if len(sys.argv) > 1 else 'godot'; PROJECT = os.environ.get('PROJECT', ROOT)
eps = ['menu'] + re.findall(r'"script": "res://episodes/(\w+)/', open(os.path.join(ROOT, 'main.gd')).read()); run = [subprocess.Popen([GODOT, '--headless', '--path', PROJECT, '--xr-mode', 'off', '--audio-driver', 'Dummy', '--max-fps', '60', '--quit-after', '600', '--', *(['--play', f'--episode={i - 1}'] if i else []), '--cold', '--log', '--needs'], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True) for i in range(len(eps))]
out = ['class_name NeedsList', '## Written by tools/build_needs.py: do not edit.', 'const OF := {']
for e, r in zip(eps, run):
    t = r.communicate()[0]; f = sorted(set(re.findall(r'(?m)^NEEDS (res://\S+)', t))); own = [] if e == 'menu' else [f'res://episodes/{e}/{e}.gd']; f = [q for q in f if not (q.startswith('res://core/') and q.endswith('.gd')) and q not in own] + own; print(e, len(f)); assert len(f) > 5, t[-800:]
    out.append(f'\t"{e}": [' + ', '.join(f'"{q}"' for q in f) + '],')
open(os.path.join(ROOT, 'core', 'needs_list.gd'), 'w').write('\n'.join(out + ['}', '']))
