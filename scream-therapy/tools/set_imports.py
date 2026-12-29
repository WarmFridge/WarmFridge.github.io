#!/usr/bin/env python3
"""Texture import settings for Quest: compressed for the graphics chip, with smaller copies for the distance, normal maps marked as such. Run it after adding new art; it only touches what is not right yet.
A picture that was imported any other way takes four times the memory, flickers in the distance and holds everything up while it is unpacked, so nothing may be left at Godot's own settings: tools/set_imports.py --check fails if something is."""
import glob, os, re, struct, sys
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
EXACT = {'hurt_a', 'hurt_b', 'spat', 'needle_shadow', 'snake_skins_a'}          # numbers rather than pictures: every value has to arrive as it was
ONCE = {'holes', 'snake_ids'}                                               # the same, and read dot by dot, so without smaller copies
ALONE = {'under_pit'}                                          # a tiny table of heights, read without smaller copies
FINE = {'hand_t', 'names', 'skin_grain', 'camp_wes'}; FINE_TOO = 'clinic_'               # better compression although the name does not end in _a: masks, and prints with small letters on them
# The app has to stay under 400 MB. What only gives a surface its grain or its shine does with fewer texels than the colour on top of it. Faces and rooms you are close to keep more.
SMALL = {1536: 'farmer_head_n head_a_n head_b_n head_c_n head_d_n hut_in_n boat_n boat_gear_n motel_units_n motel_doors_n motel_room_n motel_bath_n big_body_a clinic_room_a him_head_n pell_head_n morgue_ceil_a',
         1024: 'farmer_body_n squid_n crow_hi_n whale_n title_n gown_n inside_n motel_fridge_n wreck_n wreck_a wall_n big_body_n clinic_room_n clinic_tools_n maw_n maw_a jaw_n jaw_a dark_bed_n dark_quilt_n him_lean_n skin_board_n storm_den_n storm_cellar_n morgue_ceil_n morgue_wall_n morgue_room_n morgue_things_n morgue_front_n morgue_drawer_n morgue_lamp_n',
         512: 'legs_his_a legs_his_n legs_his_r legs_hers_a legs_hers_n legs_hers_r'}
BENT = 'snake_viper snake_colubrid snake_python camp_bag camp_tent'.split()     # models that a shader bends: no simpler copies for the distance, which come apart when they are bent, and every place as exact as it was made
LIMIT = {n: k for k, v in SMALL.items() for n in v.split()}
def main():
    bad = 0
    for f in sorted(glob.glob('art/*.png.import')):
        s = t = open(f).read(); name = os.path.basename(f)[:-11]
        if name in ALONE: continue
        size = max(struct.unpack('>II', open(f[:-7], 'rb').read(24)[16:24])); most = LIMIT.get(name, 1024 if name.endswith('_r') and name != 'hand_r' else 0)
        want = {'mipmaps/generate': 'true', 'detect_3d/compress_to': 0, 'process/size_limit': most if size > most else 0}
        if name in EXACT: want['compress/mode'] = 0
        elif name in ONCE: want.update({'compress/mode': 0, 'mipmaps/generate': 'false', 'process/fix_alpha_border': 'false'})
        else: want.update({'compress/mode': 2, 'compress/high_quality': 'true' if name.endswith(('_a', '_s', 'weave')) or name in FINE or name.startswith(FINE_TOO) and not name.endswith(('_n', '_r')) else 'false', 'compress/normal_map': 1 if name.endswith('_n') else 0})
        for k, v in want.items(): t = re.sub(r'(?m)^%s=.*$' % re.escape(k), '%s=%s' % (k, v), t)
        if t == s: continue
        bad += 1; print(name)
        if '--check' not in sys.argv: open(f, 'w').write(t)
    for f in sorted(glob.glob('art/*.glb.import')):
        name = os.path.basename(f)[:-11]; s = t = open(f).read()
        # a second copy of every model just for the shadows is a quarter of its size, and nothing shows it was there
        for k, v in {'meshes/create_shadow_meshes': 'false', **({'meshes/generate_lods': 'false', 'meshes/force_disable_compression': 'true'} if name in BENT else {})}.items(): t = re.sub(r'(?m)^%s=.*$' % re.escape(k), '%s=%s' % (k, v), t)
        if t != s:
            bad += 1; print(name)
            if '--check' not in sys.argv: open(f, 'w').write(t)
    if '--check' in sys.argv and bad: sys.exit('%d files are not imported the way they should be: run tools/set_imports.py' % bad)
if __name__ == '__main__': main()
