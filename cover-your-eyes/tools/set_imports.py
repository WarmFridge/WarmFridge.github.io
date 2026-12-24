"""Texture import settings for Quest: GPU compressed, mipmapped, normal maps marked as such. Run after adding new art."""
import glob, os, re
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
for f in glob.glob('art/*.png.import'):
    s = t = open(f).read(); n = f.endswith('_n.png.import')
    for k, v in {'compress/mode': 2, 'compress/high_quality': 'true' if f.endswith(('_a.png.import', '_s.png.import', 'weave.png.import')) else 'false', 'compress/normal_map': 1 if n else 0, 'mipmaps/generate': 'true', 'detect_3d/compress_to': 0}.items():
        t = re.sub(r'(?m)^%s=.*$' % re.escape(k), '%s=%s' % (k, v), t)
    if t != s: open(f, 'w').write(t); print(f)
