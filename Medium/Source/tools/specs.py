from pathlib import Path
for j,row in enumerate("""Corsa S RWD 1320 440 305 1.15 1.02 .62 ff4b20 1.1
Pico B FWD 1060 174 218 .95 1.13 .68 32bfbd .88
Linea C FWD 1510 194 223 .92 .96 .65 496fee .78
Rook A RWD 1780 460 273 .87 .94 .58 e6af31 .56
Vento S RWD 1610 505 325 1.08 .93 .64 7c59bf .93
Flux X AWD 1340 621 358 1.22 1.06 .61 58df84 1.32
Terra A AWD 1230 340 255 1.02 1.14 .97 225fea 1.02
Atlas B AWD 2010 351 227 .84 .83 .94 e96137 .61
Bison B AWD 2250 396 236 .79 .78 .91 3ca088 .59
Lido C RWD 880 130 192 .91 1.16 .68 ead7a6 .86""".splitlines()):
 s='[gd_resource type="Resource" load_steps=2 format=3]\n[ext_resource type="Script" path="res://scripts/spec.gd" id="1"]\n[resource]\nscript = ExtResource("1")\n'
 for key,val in zip('title category drive mass power limit grip steering dirt color tone'.split(),row.split()):
  if key=='color':val='Color('+','.join(str(c/255) for c in bytes.fromhex(val))+',1)'
  elif key in ['title','drive','category']:val='"'+val+'"'
  if val.startswith("."):val="0"+val
  s+=f'{key} = {val}\n'
 Path(f'data/car{j}.tres').write_text(s)
 with Path(f'data/car{j}.tres').open('a') as out:
  for key,values in dict(spring=[41000,30500,32500,37000,41000,49000,30500,32400,33600,24700],damper=[3800,2800,3200,3600,3760,4300,3330,3660,4120,2280],roll_bar=[.72,.48,.5,.44,.71,.86,.52,.36,.3,.48],brake_bias=[.56,.64,.63,.62,.59,.55,.6,.65,.65,.58],cg=[.42,.52,.5,.49,.45,.38,.55,.77,.8,.43],aero=[.44,.19,.18,.22,.34,.64,.32,.14,.1,.12]).items():
   out.write(f'{key} = {values[j]}\n')
