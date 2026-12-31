#!/usr/bin/env python3
"""Generates the program stubs for each dimension and zips the pack.  usage: build.py [output dir to also unpack into]"""
import pathlib, shutil, sys, zipfile
R = pathlib.Path(__file__).parent; S = R/'src'; O = R/'build/shaders'; VERSION = '1.0'
G = {'basic':'UNTEXTURED PARTICLE_OUT','textured':'PARTICLE','textured_lit':'PARTICLE','terrain':'TERRAIN','block':'BLOCK','entities':'ENTITY',
     'hand':'HAND','water':'WATER','hand_water':'HAND','weather':'WEATHER PARTICLE_OUT','spidereyes':'GLOWING PARTICLE_OUT','armor_glint':'PARTICLE_OUT','beaconbeam':'GLOWING PARTICLE_OUT'}
shutil.rmtree(R/'build', ignore_errors=True); shutil.copytree(S, O)
def w(folder, name, dim, defs, prog, vsh=None):
    for st in ('vsh','fsh'):
        inc = vsh if st == 'vsh' and vsh else prog
        d = ''.join(f'#define {x}\n' for x in [st.upper(), *dim, *defs.split()])
        (folder/f'{name}.{st}').write_text(f'#version 330 compatibility\n{d}#include "/program/{inc}.glsl"\n')
for sub, dim in (('', []), ('world-1', ['NETHER']), ('world1', ['END'])):
    f = O/sub; f.mkdir(exist_ok=True)
    for n, d in G.items(): w(f, 'gbuffers_'+n, dim, d, 'gbuffers')
    for n in ('skybasic','skytextured'): w(f, 'gbuffers_'+n, dim, '', 'skyvoid')
    for n in ('deferred','deferred1','composite','composite1','final'): w(f, n, dim, '', n, 'screen.vsh')
    if not dim: w(f, 'shadow', dim, '', 'shadow')
z = R/f'build/DarkFantasy-{VERSION}.zip'
with zipfile.ZipFile(z, 'w', zipfile.ZIP_DEFLATED) as a:
    for p in sorted(O.rglob('*')):
        if p.is_file(): a.write(p, p.relative_to(R/'build'))
    if (R/'LICENSE').exists(): a.write(R/'LICENSE', 'LICENSE')
print(z, z.stat().st_size)
if len(sys.argv) > 1:
    t = pathlib.Path(sys.argv[1])/'shaders'; shutil.rmtree(t, ignore_errors=True); shutil.copytree(O, t)
