import os
source=open(os.path.dirname(bpy.data.filepath)+'/tools/models.py').read()
exec(source[:source.index('for obj in list')]+source[source.index('def collection'):source.index('cars=[')])
for idx,name in enumerate(['Cabin','Ramp']):
 collection(name)
 for o in list(group.objects):D.objects.remove(o,do_unlink=True)
 if idx==0:
  for s in [-1,1]:
   box((s*.78,1,.169),(.11,.15,1.01),'Dark',-s*.49,'Y')
   box((s*.78,1.02,.169),(.125,.08,1.01),'Rubber',-s*.49,'Y')
  box((0,1,.604),(4,.31,.45),'Dark')
  box((.318,.88,.341),(.29,.055,.095),'Rubber')
  box((.318,.849,.341),(.267,.012,.072),'Glass')
  box((.318,.89,.416),(.03,.06,.12),'Rubber')
  box((0,.72,-.36),(1.57,.28,.245),'Dark')
  box((0,.55,-.33),(1.15,.1,.03),'Rim')
  for x in [-.055,.055]:
   cyl((x,.56,-.217),.054,.086,'Rubber',24,axis='Y')
   cyl((x,.51,-.217),.05,.02,'Rim',24,axis='Y')
   cyl((x,.499,-.217),.045,.02,'Dark',24,axis='Y')
   box((x,.483,-.208),(.004,.007,.032),'Tail',.64,'Y')
 else:
  loft([[(-2.4,y,-.15),(2.4,y,-.15),(2.4,y,h),(-2.4,y,h)] for y,h in [(-6,.02),(6,2.32)]],'Dark')
  for s in [-1,1]:
   box((s*2.29,0,1.19),(.17,12.24,.05),'Gold',.189)
   for j in range(3):box((s*.79,j*2.7-2.8,.69+.518*j),(1.9,.38,.065),'White',s*.49,'Z')
 end(name);export(name)
 for o in group.objects:o.location=(idx*10,45,1)
bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath,compress=True)
