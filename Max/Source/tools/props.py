# compact vertex-colour kits, Y forward
def prop(group,tag):
 begin(group,tag)
 return Part()
def finish(p):
 p.end('Mesh')
 export()
for i,tag in enumerate(['Ash','Poplar','Pine','Fir','Palm','Scrub','Rock','Mesa','Meadow','Cactus','Wheat','Blossom']):
 p=prop('Nature',tag)
 bark='614133'
 if i<2 or i==11:
  ht=[6,10][min(1,i)] if i!=11 else 4
  p.tube(bark,(0,0,-.62),(0,0,ht*.82),ht*.047,.12,7)
  for j in range(7):
   a=j*2.4;r=1.67 if i==0 else (.57 if i==1 else 1.2)
   loc=(r*cos(a),r*sin(a),ht*(.60+.077*j))
   p.tube(bark,(0,0,ht*.35),loc,.123,.062,5)
   tmp=['43682b','588037','76a137','92af39'] if i!=11 else ['db6562','ff9875','ffbea3','ffceae']
   p.ball(tmp[int(j*.51)],loc,(r*1.34,r*1.23,r*1.14+(1.9 if i==1 else 0)),7,4,.231)
 elif i in [2,3]:
  p.tube(bark,(0,0,-.53),(0,0,10),.355,.058,7)
  for j in range(6):
   c=['173935','194a39','225239','246044','337151','568457'][j]
   p.tube(c,(0,0,1.85+1.18*j),(0,0,6.7+1.031*j),2.67-j*.305,.01,9)
   if i==3:p.tube('ebf6ff',(0,0,3.26+1.18*j),(0,0,6.91+1.031*j),2.11-j*.243,.01,9)
 elif i==4:
  p.tube('916143',(0,0,-.66),(.72,0,8.23),.328,.182,9)
  for j in range(15):
   a=j*2.4
   def leaf(d,w,z):return (.72+cos(a)*d+sin(a)*w,sin(a)*d-cos(a)*w,8.22+z)
   h=(j%4)*.45
   for s in [-1,1]:
    p.quad(['337042','468741','699e39'][j%3],leaf(0,0,0),leaf(1.92,.61*s,h+.02),leaf(3.96,0,h-.96),leaf(1.63,0,h+.44))
 elif i==5:
  for j in range(4):p.ball(['405c32','4a6b2c','749339','889740'][j],(cos(j*2)*.6,sin(j*2)*.5,.44),(.91,.87,.84),6,4,.196)
 elif i==6:p.ball('8b8376',(0,0,.13),(2,1.39,1.6),7,5,.256)
 elif i==7:
  for j in range(6):p.tube(['9f4f32','ae5834','c07345','e38c50','ae6140','f7b473'][j],(0,0,j*3.5-3),(0,0,j*3.5+1.27),14-j*1.62,12.1-j*1.5,8)
 elif i in [8,10]:
  for j in range(26):
   x=random.uniform(-1.62,1.62);y=random.uniform(-1,1);h=random.uniform(.13,.59)
   c=['809735','899e41','afbd41','aabe53'][j%4] if i==8 else 'eec051'
   p.quad(c,(x-.062,y,-.04),(x+.062,y,-.04),(x+.129,y+.053,h))
   if j%3==0:p.tube(['ffe164','f6faf8','ff9164'][j%5%3] if i==8 else 'ffda78',(x+.12,y,h-.06),(x+.12,y,h+.05),.051,.073,4)
 else:
  for j in [-1,1]:
   p.tube('428458',(j*.66,0,.96),(j*.66,0,1.91+.26*j),.168,n=7)
   p.tube('428458',(0,0,.86),(j*.66,0,1.02),.173,n=7)
  p.tube('479258',(0,0,-.4),(0,0,3),.336,.197,7)
 finish(p)
for tag in ['House','Villa','Barn','Diner','Fuel','Beacon','Mill','Fort','Dock','Hangar','Boat','Gate','Balloon','Hotel']:
 p=prop('Districts',tag)
 if tag in ('House','Villa','Barn','Hangar','Hotel'):
  h={'House':4.1,'Villa':6.74,'Barn':5.5,'Hangar':5.8,'Hotel':10}[tag]
  c={'House':'f7ddaa','Villa':'f2ebe1','Barn':'ba4d36','Hangar':'637c8a','Hotel':'f19354'}[tag]
  p.box(c,(0,0,h*.5-1.4),(10,8,h+2.8))
  for s in [-1,1]:
   p.box('ad4425' if tag!='Barn' else '414c56',(0,s*2.11,h+1.04),(10.93,4.89,.315),(-s*.452,0,0))
   p.quad(c,(s*5,-4,h),(s*5,4,h),(s*5,0,h+2))
   p.box('fbecd8',(s*4.78,0,h*.5),(.36,8.1,h))
   for j in range(round(h/3.7)):
    for x in [-3.32,0,3.32]:
     p.box('f8faf3',(x,s*4.066,1.84+j*3.12),(2.12,.19,1.82))
     for dx in [-.476,.476]:p.box('345671',(x+dx,s*4.19,1.85+j*3.12),(.843,.152,1.54))
    p.box('263b45',(s*5.08,0,1.87+j*3.12),(.156,2,1.6))
  p.box('674333',(0,-4.21,1.415),(1.95,.21,2.83))
  if tag in ('Barn','Hangar'):
   p.box('e8c593',(0,-4.26,2.37),(4.8,.22,4.76))
   for s in [-1,1]:p.beam('844128',(2*s,-4.4,.22),(-2*s,-4.4,4.44),.156)
  else:p.box('b85838',(2.76,1.2,h+1.6),(.85,1.19,3.3))
 elif tag in ['Diner','Fuel']:
  p.box('eadcc1',(0,3.2,1.43),(14,5.9,5.84))
  p.box('1c4b60',(0,.13,2.32),(13,.34,2.47))
  for j in [-1,1]:
   p.box('e8ddd0',(j*5,-3.1,2.03),(.42,.42,5.03))
   if tag=='Fuel':
    p.box('c83226',(j*3.44,-3.7,.816),(1.07,1.02,1.99))
    p.box(white,(j*3.44,-3.7,1.799),(1.21,1.15,1.085))
    p.box(black,(j*3.44,-4.299,1.84),(.78,.057,.552))
  p.box('ff4832' if tag=='Fuel' else '18b8a9',(0,.24,4.72),(16,13,.81))
  p.box('ffd55a',(0,.24,4.73),(16.12,13.12,.14))
  p.tube(alloy,(-8,-6,-1),(-8,-6,8.4),.156)
  p.tube('ffe055',(-8,-6,7.83),(-8,-6.34,7.83),1.37,n=18)
  p.box('fa4642',(-8,-6.37,7.83),(2,.16,.65),(0,-.6,0))
 elif tag=='Beacon':
  for j in range(6):p.tube('fff5da' if j%2==0 else 'ed3e2b',(0,0,-3+j*4.8),(0,0,1.8+j*4.8),4.5-.32*j,4.18-.32*j,16)
  p.tube('273041',(0,0,25.6),(0,0,26.2),3.87,n=16)
  p.tube('ffe98c',(0,0,26.2),(0,0,29.5),2.265,n=12)
  p.tube('c83122',(0,0,29.5),(0,0,32),3.192,.08,16)
  for j in range(12):p.tube(black,(2.3*sin(j*pi/6),2.3*cos(j*pi/6),26),(2.3*sin(j*pi/6),2.3*cos(j*pi/6),29.6),.129,n=5)
 elif tag=='Mill':
  p.tube('ede6d6',(0,0,-3),(0,0,43),1.77,.79,12)
  p.box('eeeee8',(0,0,43),(2.9,5.76,2.73),b=.74)
  p.tube('e3e9eb',(0,-3,43),(0,-4.9,43),1.41,.13,12)
  for a in [0,2.0944,4.1888]:
   p.tube('fdfbf5',(0,-3.4,43),(25*sin(a),-3.39,43+25*cos(a)),1.384,.18,5)
   p.tube('fa5125',(22*sin(a),-3.4,43+22*cos(a)),(24*sin(a),-3.4,43+24*cos(a)),.39,.23,5)
 elif tag=='Fort':
  for j in range(4):
   x=j*9;h=random.uniform(9,19)
   p.tube('a88c73',(x,0,-12),(x,0,h),5.6,4.56,8)
   for k in range(8):p.box('c7a681',(x+4*cos(k*.785),4*sin(k*.785),h), (1.33,1.59,2.7))
   p.box(black,(x,-4.27,h-3),(.79,.31,2.21))
 elif tag=='Dock':
  for k in range(13):
   p.box('ad8158',(0,k,.78),(5.9,.961,.33))
   for s in [-1,1]:p.tube('705339',(s*2.76,k,-9),(s*2.76,k,1.3),.233,n=6)
 elif tag=='Boat':
  p.loft([[(-1,-3,z),(1,-3,z),(1,1,z),(0,3.6,z),(-1,1,z)] for z in (-.67,.76)],'f8ede1')
  p.tube(alloy,(0,0,0),(0,0,8),.06)
  p.quad('ffac31',(0,0,8),(0,0,1.6),(0,-2.92,1.6))
  p.quad(white,(0,0,7),(0,0,1.33),(0,2.65,1.33))
 elif tag=='Balloon':
  for j in range(16):
   def q(k,z):return (sin(k*pi/8)*z[0],cos(k*pi/8)*z[0],z[1])
   profile=[(1,3),(5.6,9),(6.9,13),(6.1,17),(4.1,19),(1.4,20),(0,20.2)]
   for a,b in zip(profile,profile[1:]):p.quad(['ff5424','ffd539','fff1c3','fa3851'][j%4],q(j,a),q(j,b),q(j+1,b),q(j+1,a))
  p.box('8d452b',(0,0,1),(2.5,2.5,2.4))
 else:
  for s in [-1,1]:
   p.box('1d2441',(s*9,0,3.59),(.87,.96,8.96))
   p.box('ff453d',(s*9,0,3.67),(.91,1,4.21))
   for j in range(6):p.box('fff3e2',(s*(5.13+j*.62),0,7.97),(.266,1.06,1.11),(0,-.4,0))
  p.box('202636',(0,0,7.92),(19.6,1,1.49))
  p.box('ff4749',(0,0,7.18),(19.6,1.04,.168))
 finish(p)
flush()
