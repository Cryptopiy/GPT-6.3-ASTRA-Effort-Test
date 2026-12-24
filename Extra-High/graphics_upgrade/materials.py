from geometry import *
import shutil,cv2
d=root/'graphics_upgrade/cc0'
for key,short in zip('asphalt_02 worn_asphalt grass_path_2 gravel_road rock_face_03 worn_brick_wall stone_brick_wall_001 cobblestone_floor_03 concrete_pavement rusty_metal_02 palm_tree_bark'.split(),'road aggregate scrub dust cliff brick stone pavers walk rust bark'.split()):
 for code,suffix in [('diff',''),('nor_gl','_n'),('arm','_arm')]:
  for f in d.glob(key+'_'+code+'_*.jpg'):
   shutil.copyfile(f,out/(short+suffix+'.jpg'))
for p,name in [('kloofendal_48d','summer'),('kloofendal_over','marine'),('kloppenheim_06','honey')]:
 f=next(d.glob(p+'*.hdr'))
 a=cv2.imdecode(np.fromfile(f,'u1'),-1)
 # Store only the visible upper hemisphere, soft-clip the solar core. Sun is dynamic.
 a=np.clip(a[:len(a)//2],0,6)
 cv2.imencode('.hdr',a)[1].tofile(out/(name+'.hdr'))
print('maps ready')
