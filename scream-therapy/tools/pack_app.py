#!/usr/bin/env python3
"""Packs the finished app again, tighter: the same files, squeezed harder, so that it stays under 400 MiB. It has to be aligned and signed afterwards.

Usage: python3 tools/pack_app.py in.apk out.apk [half name ...]     (pip install deflate)
"half" leaves out the largest copy of the textures named after it.
"""
import re, struct, sys, zipfile, zlib
from multiprocessing import Pool
import deflate

SRC = sys.argv[1]; HALF = sys.argv[4:] if sys.argv[3:4] == ['half'] else []
def halve(d):
    """A Godot .ctex without its first mip. Eight bits a pixel (ASTC 4x4, ETC2 with two channels)."""
    assert d[:4] == b'GST2'; v = list(struct.unpack('<8I', d[4:36])); f, w, h, n, form = struct.unpack('<IHHII', d[36:52]); assert w == v[1] and h == v[2] and n > 4 and len(d) - 52 >= w * h * 4 // 3, (v, f, w, h, n, form, len(d))
    v[1], v[2] = w // 2, h // 2; return b'GST2' + struct.pack('<8I', *v) + struct.pack('<IHHII', f, w // 2, h // 2, n - 1, form) + d[52 + w * h:]
def squeeze(name):
    d = zipfile.ZipFile(SRC).read(name); m = re.search(r'imported/(.+?)\.png-.*ctex$', name)
    if m and m.group(1) in HALF: d = halve(d)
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
