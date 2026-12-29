#!/usr/bin/env python3
"""Packs the finished app again, tighter: the same files, squeezed harder, so that it stays under 400 MiB. It has to be aligned and signed afterwards.

Usage: python3 tools/pack_app.py in.apk out.apk [half name ...]     (pip install deflate numpy numba)
"half" leaves out the largest copy of the textures named after it.
"""
import re, struct, sys, zipfile, zlib
from multiprocessing import Pool
import deflate

SRC = sys.argv[1]; HALF = sys.argv[4:] if sys.argv[3:4] == ['half'] else []
# Relief of cloth and wreckage that is nothing but fine grain: nobody sees the largest copy of it, and it does not zip
GRAINY = ['him_body_n', 'camp_tent_n', 'storm_wreck_n', 'storm_adrift_n']
def halve(d):
    """A Godot .ctex without its first mip. Eight bits a pixel (ASTC 4x4, ETC2 with two channels), or four (ETC2 without transparency)."""
    assert d[:4] == b'GST2'; v = list(struct.unpack('<8I', d[4:36])); f, w, h, n, form = struct.unpack('<IHHII', d[36:52]); big = w * h // (2 if form == 30 else 1); assert form in (28, 30, 35) and w == v[1] and h == v[2] and n > 4 and len(d) - 52 >= big * 4 // 3, (v, f, w, h, n, form, len(d))
    v[1], v[2] = w // 2, h // 2; return b'GST2' + struct.pack('<8I', *v) + struct.pack('<IHHII', f, w // 2, h // 2, n - 1, form) + d[52 + big:]
CLOSE = re.compile(r'hand_|hands?$|(\w*_)?head_|patient_|holes|title|names|consent|notice|tag_|form|clinic_(form|chart|next|section|colour|file)|sign|tickets|storm_(note|cards)')      # what you hold up to your face, and what has letters on it, strays less
def thrifty(name, d):
    """The same picture in the same format, with blocks that repeat each other where nobody can tell. See tools/thrift.py."""
    import numpy as np, thrift
    form = struct.unpack('<I', d[48:52])[0]; x = np.frombuffer(d[52:], np.uint8); near = CLOSE.match(name) is not None
    if form == 35: y = thrift.astc(x, 45. if near else 130., 2048)[0]
    elif form == 28: y = thrift.eac(x, 48. if near else 100., 4096)[0]
    else: return d
    return d[:52] + y.tobytes()
def squeeze(name):
    d = zipfile.ZipFile(SRC).read(name); m = re.search(r'imported/(.+?)\.png-.*ctex$', name)
    if m and d[:4] == b'GST2':
        if m.group(1) in HALF or m.group(1) in GRAINY: d = halve(d)
    if m and d[:4] == b'GST2' and len(d) > 20000: d = thrifty(m.group(1), d)
    return name, zlib.crc32(d), len(d), deflate.deflate_compress(d, 12)
def main():
    z = zipfile.ZipFile(SRC); I = [i for i in z.infolist() if not re.match(r'META-INF/.*\.(SF|RSA|MF)$', i.filename)]; keep = lambda i: i.filename == 'resources.arsc' or i.file_size < 64 or i.filename.endswith(('.png', '.webp')) and i.compress_type == 0
    with Pool() as p: got = {n: (c, l, b) for n, c, l, b in p.imap_unordered(squeeze, [i.filename for i in I if not keep(i)], 4)}
    with open(sys.argv[2], 'wb') as o:
        cd = b''; count = 0
        for i in I:
            n = i.filename.encode(); at = o.tell()
            if keep(i): d = z.read(i.filename); c, l, b, how = zlib.crc32(d), len(d), d, 0
            else:
                c, l, b = got[i.filename]; how = 8
            o.write(struct.pack('<IHHHHHIIIHH', 0x04034b50, 20, 0x800, how, 0, 0x5021, c, len(b), l, len(n), 0) + n + b); count += 1
            cd += struct.pack('<IHHHHHHIIIHHHHHII', 0x02014b50, 20, 20, 0x800, how, 0, 0x5021, c, len(b), l, len(n), 0, 0, 0, 0, 0, at) + n
        at = o.tell(); o.write(cd + struct.pack('<IHHHHIIH', 0x06054b50, 0, 0, count, count, len(cd), at, 0))
if __name__ == '__main__': main()
