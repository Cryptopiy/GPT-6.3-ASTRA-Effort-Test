from pathlib import Path
src=Path('Source')
def change(name,*pairs):
 p=(Path(name) if '/' in name else src/'code'/name)
 s=p.read_text('utf-8-sig')
 for a,b in pairs:
  if a not in s:print('no match',name,a)
  s=s.replace(a,b)
 p.write_text(s,'utf-8')
change('world.gd',('surface(a,asphalt).visibility_range_end=1360','var strip=surface(a,asphalt)\n		strip.visibility_range_end=1360\n		strip.layers=2'))
change('day.gd',
 ('Vector3(-cos(a),sin(a),-.43).normalized()','Vector3(-cos(a),sin(a),-.43).normalized().rotated(Vector3.UP,.68)'),
 ('Color(1,.916,.787)','Color(1,.896,.748)'),
 ('env.adjustment_saturation=.97-.114*cl','env.adjustment_saturation=.962-.104*cl'),
 ('paint_probe.intensity=.93','paint_probe.intensity=.896'),
 ('paint_probe.rotation.y+=.0001','paint_probe.rotation.y=wrapf(paint_probe.rotation.y+.0001,-PI,PI)'),
 ('env.fog_height_density=seaward*.012*cl','env.fog_height_density=seaward*.005*cl'),
 ('head.light_energy=10','head.light_energy=9.4'))
change('road.gdshader',('1.-shade*.951','1.-shade*.843'), ('(.29+rain*.28)','(.295+rain*.238)'))
change('main.gd',('if OS.has_feature("template") else','if not OS.has_feature("editor") else'))
change('graphics_upgrade/avenue.py',
 ("if island or j%3==2:","if (island and j%2==1) or j%3==2:"),
 ("sign(m,j+kind*12,w*.36,3.55,1.814,2.24,.99,True)","sign(m,48+[2,3,4,5,6,7,10,12][j%8] if island else kind*12+8+(j%4),w*.36,3.55,1.814,2.24,.99,True)"),
 ("m.oval((0,1.183,0),(.208,.346,.131),shirt,'trim',9,6,.76)","""m.oval((0,1.218,0),(.213,.282,.134),shirt,'trim',12,8,.69)
 m.oval((0,.965,.005),(.184,.134,.122),pants,'trim',10,7,.64)
 m.oval((0,1.026,0),(.197,.037,.134),'31251c','trim',9,4,.72)
 m.oval((0,1.423,-.052),(.106,.06,.092),scale(shirt,.73),'trim',8,5)"""),
 ("m.pole(a,b,.094,shirt,'trim',.063)","""m.oval(a,(.087,.085,.089),shirt,'trim',8,5)
  m.pole(a,b,.087,shirt,'trim',.061)
  m.oval(b,(.061,.066,.059),skin,'trim',8,5)
  m.oval(knee,(.091,.089,.092),pants,'trim',7,5)"""),
 ("if j%3==0:m.oval((0,1.626,.068),(.134,.194,.11),hair,'trim',7,5)","""if j%3==0:m.oval((0,1.626,.068),(.134,.194,.11),hair,'trim',7,5)
 if j in [1,3,4]:
  m.oval((0,1.732,-.025),(.132,.076,.147),scale(shirt,.7),'trim',9,5)
  m.oval((0,1.72,-.131),(.119,.017,.101),shirt,'trim',9,5)
 if j in [2,6]:
  m.oval((0,1.274,.136),(.183,.216,.122),'48382a','trim',9,6,.59)
  for sx in [-1,1]:m.pole((sx*.13,1.389,-.113),(sx*.165,1.099,-.117),.023,'463329','trim')"""))
