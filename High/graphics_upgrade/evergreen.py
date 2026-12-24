# Spruce boughs, decreasing in span up the trunk.
for label,height,spread in [('Fir',12,2.52),('Slim',8.5,1.23)]:
 m=model(label)
 m.tube((0,-.52,0),(0,height,0),.24,'937351',6,8,.031)
 for j in range(14):
  f=j/14
  o=up*(height*(.18+.801*f))
  for i in range(7):
   a=tau*i/7+j*1.837+r.uniform(-.12,.12)
   d=rotate(a);tangent=rotate(a+pi*.5)
   l=(1-f*.91)*R(.79,1.19)*spread
   p=o+up*.29
   b=o+d*l-up*l*.29
   c=r.choice(['86a49a','829d79','6f9082','708a74'])
   m.leaf(p,b,l*1.14,0,c,tangent,unit(d+up*1.34))
   m.leaf(o-up*.69,b+up*.34,l*.94,0,c,tangent*.68+up*.59,unit(d+up*.93))
