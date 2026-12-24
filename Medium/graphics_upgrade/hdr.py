import numpy as np,glob
for f in glob.glob('Source/art/*.hdr'):
 i=open(f,'rb')
 while not i.readline().startswith(b'-Y'):pass
 a=np.empty((1024,4,2048),'uint8')
 for j in range(1024):
  i.read(4)
  for k in range(4):
   x=0
   while x<2048:
    n=i.read(1)[0]
    if n>128:
     n-=128;a[j,k,x:x+n]=i.read(1)[0]
    else:a[j,k,x:x+n]=list(i.read(n))
    x+=n
 rgb=a[:,:3].astype(float)*np.exp2(a[:,3:,].astype(float)-136)
 print(f,np.percentile(rgb[250:500],[10,50,80,95,99,100]),rgb[460].mean(axis=1))
