from pathlib import Path
rows="""Vela Суперкар S2 ff4c18 AWD 1390 644 324 1.36 .91 15 10 32 1.26
Pico Хэтчбек B f5d52a FWD 1040 165 205 1.01 1.08 11 4 39 1.49
Forma Седан A 4081ef FWD 1480 258 234 1.07 1 12 6 34 1.45
Riot Маслкар S1 bd242f RWD 1710 528 276 1.03 .94 9 8 32 1.35
Comet Купе S1 6b4bd9 RWD 1220 387 268 1.22 .95 14 6 37 1.31
Linea Гран-турер S1 16978a RWD 1580 542 304 1.27 .9 14 8 32 1.33
Brava Ралли A eeeeEA AWD 1260 321 225 1.13 1.42 11 4 39 1.48
Atlas Внедорожник B b7c488 AWD 2130 319 196 .94 1.57 8 6 34 1.95
Mesa Пикап B df8329 RWD 2250 365 203 .91 1.49 7 8 33 1.82
Perla Родстер C 67dfed RWD 825 115 184 .96 1.12 9 4 42 1.22"""
for i,row in enumerate(rows.splitlines()):
 q=row.split()
 q=["0"+x if x.startswith(".") else x for x in q]
 q[3]='Color('+','.join(str(k/255) for k in bytes.fromhex(q[3]))+',1)'
 for j in (0,1,2,4):q[j]='"'+q[j]+'"'
 Path('cars/%s.tres'%i).write_text('[gd_resource type="Resource" load_steps=2 format=3]\n[ext_resource type="Script" path="res://spec.gd" id="1"]\n[resource]\nscript = ExtResource("1")\n'+''.join(k+' = '+v+'\n' for k,v in zip("title kind grade paint layout mass power vmax traction loose suspension cylinders lock roof".split(),q)))
 for_line = """
bias = 0.61
aero = 0.00025
gears = PackedFloat32Array(3.57, 2.41, 1.79, 1.4, 1.13, 0.93)
surfaces = PackedFloat32Array(1, 0.97, 0.69, 0.62, 0.51, 0.45)
torque = PackedFloat32Array(0.74, 0.91, 1, 0.89)
"""
 with open('cars/%s.tres'%i,'a') as f:f.write(for_line)
