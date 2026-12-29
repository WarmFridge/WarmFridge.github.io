import random, math, os
F='/home/user/WarmFridge.github.io/scream-therapy/tools/fonts'
CSS=f"""<style>
@font-face{{font-family:OS;src:url('file://{F}/old-standard-tt-700.ttf')}}
@font-face{{font-family:SE;src:url('file://{F}/special-elite.ttf')}}
*{{margin:0}} body{{background:#050505;width:1600px;height:1000px;overflow:hidden}} svg{{display:block}}</style>"""
ROUGH='<filter id="rough" x="-5%" y="-5%" width="110%" height="110%"><feTurbulence type="fractalNoise" baseFrequency=".035" numOctaves="3" seed="4" result="n"/><feDisplacementMap in="SourceGraphic" in2="n" scale="5"/></filter>'
GRAIN='<filter id="grain" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency=".9" numOctaves="2" seed="8"/><feColorMatrix values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 -1.6 1.05"/><feComposite in="SourceGraphic" operator="in" result="g"/><feComposite in="SourceGraphic" in2="g" operator="over"/></filter>'
def page(name, body, defs=''):
    open(name+'.html','w').write(f'<!doctype html>{CSS}<svg width="1600" height="1000" viewBox="0 0 1600 1000"><defs>{ROUGH}{GRAIN}{defs}</defs>{body}</svg>')
def words(big, small, y, c, c2, size=150, track=8, x=800):
    return f'<g filter="url(#rough)"><text x="{x}" y="{y}" font-family="OS" font-size="{size}" letter-spacing="{track}" text-anchor="middle" fill="{c}">{big}</text></g><text x="{x+13}" y="{y+72}" font-family="SE" font-size="46" letter-spacing="26" text-anchor="middle" fill="{c2}">{small}</text>'

# 1. an old fridge, standing a little open, warm inside, and something holding the door from within
def fridge():
    d='''<radialGradient id="in" cx=".5" cy=".55" r=".75"><stop offset="0" stop-color="#fff0c0"/><stop offset=".35" stop-color="#ffb545"/><stop offset=".8" stop-color="#d4540f"/><stop offset="1" stop-color="#7a2305"/></radialGradient>
    <linearGradient id="spill" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#ff9a2e" stop-opacity=".75"/><stop offset="1" stop-color="#ff7a12" stop-opacity="0"/></linearGradient>
    <linearGradient id="door" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#8f9a92"/><stop offset=".5" stop-color="#b9c2b4"/><stop offset=".93" stop-color="#d9d6bd"/><stop offset="1" stop-color="#ffd58a"/></linearGradient>
    <linearGradient id="body" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#1c2422"/><stop offset="1" stop-color="#37413c"/></linearGradient>
    <radialGradient id="halo" cx=".5" cy=".5" r=".5"><stop offset="0" stop-color="#ff8a1e" stop-opacity=".42"/><stop offset="1" stop-color="#ff6a00" stop-opacity="0"/></radialGradient>'''
    b='<ellipse cx="905" cy="360" rx="560" ry="420" fill="url(#halo)"/>'
    b+='<path d="M868 640 L1420 742 L1180 760 L868 668Z" fill="url(#spill)"/>'                                      # light on the floor
    b+='<path d="M600 172 q0 -72 72 -72 h146 q72 0 72 72 V646 H600Z" fill="url(#body)"/>'                           # the box behind
    b+='<path d="M622 176 q0 -54 54 -54 h138 q54 0 54 54 V628 H622Z" fill="url(#in)"/>'                             # what is inside
    b+='<path d="M640 300 H866 M640 438 H866 M640 556 H866" stroke="#7a2a08" stroke-width="5" opacity=".7"/>'
    # someone in there: only a shape against the light
    b+='<g fill="#1a0802"><path d="M758 628 C752 520 744 470 762 402 C770 372 776 352 782 338 C768 318 766 280 792 262 C822 244 850 266 850 300 C850 322 842 336 834 344 C846 366 858 392 866 420 V628Z"/></g>'
    b+='<path d="M560 158 q0 -66 60 -72 l112 -10 q66 -4 66 66 V690 L560 654Z" fill="url(#door)" filter="url(#grain)"/>'      # the door, swung towards us
    b+='<path d="M798 140 V690" stroke="#ffe2a0" stroke-width="5"/><path d="M561 290 L798 280" stroke="#59645c" stroke-width="7"/>'
    b+='<path d="M764 330 q16 -3 16 14 v112 q0 16 -16 14" fill="none" stroke="#e9e6d4" stroke-width="13" stroke-linecap="round"/><path d="M764 338 q9 0 9 10 v104" fill="none" stroke="#6d766e" stroke-width="3"/>'
    b+='<path d="M600 140 q30 -10 74 -13" stroke="#eef0e2" stroke-width="7" stroke-linecap="round" opacity=".55" fill="none"/>'
    # four fingers round the edge of the door
    for i,(y,l,a) in enumerate(((505,64,-5),(531,74,-1),(557,72,3),(582,58,8))):
        b+=f'<g transform="translate(806 {y}) rotate({a})"><path d="M8 -10 H{-l+12} q-14 0 -14 10 t14 10 H8Z" fill="#cfc2ad" stroke="#4a3626" stroke-width="2.5"/><path d="M{-l+6} -6 q-6 6 0 12 l12 1 v-14Z" fill="#8c2a1c"/><path d="M{-l*.45} -8 v16" stroke="#8d7a66" stroke-width="2"/></g>'
    b+=words('WARM FRIDGE','GAMES',862,'#f3e6c4','#e8842a',146,8)
    page('a_warm_fridge',b,d)


def shut():
    d='''<linearGradient id="door" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#1d211f"/><stop offset=".6" stop-color="#2d322e"/><stop offset="1" stop-color="#4a3a24"/></linearGradient>
    <radialGradient id="halo" cx=".5" cy=".5" r=".5"><stop offset="0" stop-color="#ff8a1e" stop-opacity=".20"/><stop offset="1" stop-color="#ff6a00" stop-opacity="0"/></radialGradient>
    <filter id="soft" x="-200%" y="-20%" width="500%" height="140%"><feGaussianBlur stdDeviation="9"/></filter>'''
    b='<ellipse cx="900" cy="400" rx="250" ry="400" fill="url(#halo)"/>'
    b+='<path d="M600 172 q0 -72 72 -72 h146 q72 0 72 72 V646 H600Z" fill="url(#door)" filter="url(#grain)"/>'
    b+='<path d="M600 292 H890" stroke="#0c0e0d" stroke-width="7"/><path d="M852 330 q16 -3 16 14 v112 q0 16 -16 14" fill="none" stroke="#4d4c42" stroke-width="13" stroke-linecap="round"/>'
    for w,o,f in ((16,.55,'url(#soft)'),(5,1,'none')): b+=f'<path d="M892 178 V646 M640 649 H888" stroke="#ffb040" stroke-width="{w}" opacity="{o}" stroke-linecap="round" filter="{f}" fill="none"/>'
    b+=words('WARM FRIDGE','GAMES',862,'#2a2620','#241a10',146,8)
    page('z_shut',b,d)

import os
os.chdir('/tmp/claude-0/s/459055747523/scratchpad/logo2'); fridge(); shut()
