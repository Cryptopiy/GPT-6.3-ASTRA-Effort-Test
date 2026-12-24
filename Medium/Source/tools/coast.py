import os
src=open(os.path.dirname(bpy.data.filepath)+'/tools/models.py').read()
exec(src[:src.index('for obj in list')]+src[src.index('def collection'):src.index('cars=[')])
colors.update(Sea='149896',Blue='236499',Cream='fff0ca',Sand='b78556')
for i,n in enumerate(['Shuttle','Courier','Station','Diner','Fort','Sloop','Compass','Gull','Torch','RoadSign','Lorry','Tractor']):
 collection(n)
 for o in list(group.objects):
  if o.get('vela'):D.objects.remove(o,do_unlink=True)
 start()
 if i in (0,1,10,11):
  l,w,h,paint={0:(4.4,1.18,3.16,'Sea'),1:(2.68,1,2.54,'White'),10:(4.6,1.18,3.65,'Blue'),11:(1.98,.89,2.57,'Red')}[i]
  if i==11:
   box((0,.47,1.08),(1.23,2.91,.97),paint)
   box((0,-.65,1.84),(1.5,1.57,1.45),'Glass')
   box((0,-.65,2.6),(1.78,1.8,.15),paint)
   for s in [-1,1]:
    box((s*.73,-.65,1.88),(.09,1.59,1.41), 'Dark')
    box((s*.79,-1.1,1.51),(.58,1.41,.14),paint)
   cyl((.45,1.2,1.98),.065,1.2,'Dark')
  else:
   box((0,0,.65),(2*w,l*2,.67),paint)
   cab=l if i==0 else 1.07
   box((0,l-cab,1.95),(2*w-.08,2*cab,2.1 if not i else 1.45),paint)
   box((0,l-cab,2.17 if not i else 1.88),(2*w-.04,cab*2+.026,1.18 if not i else .84),'Glass')
   box((0,l-cab,3.02 if not i else 2.59),(2*w,cab*2,.18),'White')
   if i:
    box((0,-cab,h/2+.37),(w*2.01,(l-cab)*2,h-.6),'Cream')
    box((0,-cab,h*.67),(w*2.04,(l-cab)*2,.47),paint if i==10 else 'Gold')
    for j in [-1,1]:box((j*.45,-l-.02,h*.56),(.034,.042,h-.87),'Rim')
   else:
    for j in range(-4,5):
     box((0,j*.99,2.17),(2*w,.081,1.31),'Dark')
    box((0,0,1.15),(2*w+.04,l*2,.27),'Gold')
    box((0,0,3.18),(1.41,3,.33),'Rim')
  box((0,l+.039,.61),(1.99*w,.13,.19),'Dark')
  box((0,l+.063,1),(.93,.076,.38),'Rubber')
  for s in [-1,1]:
   box((s*w*.72,l+.091,.91),(.35,.1,.18),'Lamp')
   box((s*w*.71,-l-.05,.85),(.18,.1,.32),'Tail')
   box((s*w*1.06,l-.27,1.95),(.17,.19,.32),'Dark')
  end(n+'Body')
  for s in [-1,1]:
   for j in [-1,1]:
    r=(.73 if j==-1 else .47) if i==11 else (.36 if i==1 else .49)
    cyl((0,0,0),r,.32,'Rubber',20,axis='X')
    cyl((s*.17,0,0),r*.61,.05,'Rim' if i!=11 else 'Gold',16,axis='X')
    cyl((s*.2,0,0),r*.25,.07,'Dark',12,axis='X')
    end('Wheel_'+n,(s*(w-.09),l*j*.59,r))
 elif i==2:
  box((0,0,-.58),(19,12,1.21),'Stone')
  for x in [-5,0,5]:
   box((x,0,2.58),(.48,.66,5.32),'Sea')
   for y in [-1,1]:
    box((x,y,.88),(.88,.64,1.78),'White')
    box((x,y*1.34,1.36),(.69,.05,.38),'Dark')
    box((x,y*1.34,.45),(.9,.061,.71),'Red')
  box((0,0,5.2),(17,8.5,.74),'Red');box((0,0,5.25),(17.16,8.58,.22),'Gold')
  cyl((8,4,4.32),.19,9,'Rim');cyl((8,4,8.8),1.53,.45,'Sea',12,axis='Y')
  for j in (-1,1):box((8+.32*j,4,8.8),(.26,.53,1.66),'White',.45*j,'Y')
 elif i==3:
  box((0,0,1.54),(15,8,5.72),'Cream')
  box((0,0,2.39),(15.1,8.08,1.86),'Glass')
  for x in range(-7,8,2):box((x,0,2.4),(.11,8.16,1.95),'Rim')
  box((0,0,4.51),(16,9,.43),'Sea')
  for j in range(22):
   box((j*.7-7.35,-4.8,3.41),(.7,2,.12),'Red' if j%2 else 'White',.31)
  box((0,-4.1,1.63),(2,.22,3.3),'Sea')
  for j in range(3):box((j*1.6-1.6,0,5.45),(.47,.49,2.35),'Gold',.43,'Y')
 elif i==4:
  for x,y,h in [(-12,0,18),(12,0,13),(2,10,24)]:
   cyl((x,y,h/2-2),5,h+5,'Stone',14,4.2)
   for j in range(11):
    a=j*2*pi/11
    box((x+3.86*cos(a),y+3.86*sin(a),h+.98),(1,1.2,1.94),'Wall',a,'Z')
    box((x+4.48*cos(a),y+4.48*sin(a),h-5),(.29,.49,2),'Dark',a,'Z')
  box((0,0,3),(23,2.4,13),'Stone')
 elif i==5:
  cyl((0,0,6),.09,12,'Wood')
  box((0,0,.41),(2.79,8.4,.9),'White');box((0,0,.26),(2.84,8.5,.29),'Blue')
  for s in [-1,1]:
   mesh([(0,s*.21,1.6),(0,s*4,1.6),(0,s*.21,11.75 if s>0 else 9),(.15,s*.4,2)],[(0,1,2),(1,2,3),(0,2,3),(0,1,3)],'White' if s==1 else 'Gold')
 elif i==6:
  for j in range(12):
   a=pi*j/6;box((.83*sin(a),0,.83*cos(a)),(.48,.11,.08),'Gold',a,'Y')
  for j in [-1,1]:box((j*.22,0,0),(.135,.19,1.05),'Gold',.48*j,'Y')
 elif i==7:
  for j in [-1,1]:
   box((j*.32,0,.13),(.74,.23,.09),'White',-j*.36,'Y')
   box((j*.83,0,.18),(.42,.15,.054),'Dark',j*.28,'Y')
  box((0,0,0),(.15,.65,.12),'White')
 elif i==8:
  cyl((0,0,3),.106,6.6,'Dark');box((0,.8,6.2),(.18,2,.16),'Dark');box((0,1.6,6.06),(.55,.83,.13),'Lamp')
 elif i==9:
  box((0,0,1.25),(.14,.12,3.3),'Rim')
  box((0,0,2.67),(3.35,.19,1.48),'Sea')
  box((0,0,2.67),(2.3,.23,.14),'White')
  for j in [-1,1]:box((.85,0,2.67+j*.22),(.75,.24,.15),'White',j*.66,'Y')
 if i not in (0,1,10,11):end(n)
 export(n)
 for o in group.objects:o.location+=Vector(((i%5)*34,78+(i//5)*37,0))
bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath,compress=True)
