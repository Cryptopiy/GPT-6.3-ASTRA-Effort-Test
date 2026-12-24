palette()
mat('Willow','4f7a38',0,.83)
mat('FernTip','a7bb3b',0,.88)
mat('Beach','efd9a8',0,.89)
mat('Ash','7e817d',0,.86)
mat('RustRock','c96934',0,.886)
def vec(x,y,z=0):return Vector((x,y,z))
def ray(a):return vec(cos(a),sin(a))
flora=[]
def begin(id):
    i=len(flora)
    flora.append(id)
    start('Nature',id,(-46.+(i%7)*8.,50.+(i//7)*8.,0))
    part('Detail')
def done():
    finish()
    for ob in coll.objects:
        if ob.name.endswith('__Distance'):ob.hide_set(True)
def shrubs(id,dry=False):
    begin(id)
    R=random.Random(173)
    for j in range(7):
        p=ray(j*2.4)*R.uniform(.3,1.)+vec(0,0,R.uniform(.375,.935))
        w=R.uniform(.495,.874)
        tint=['Willow','Leaf','Bud','FernTip'][j%4] if not dry else ['DryLeaf','Straw','Lichen'][j%3]
        ellip(p,(w,w*.904,w*1.07),tint,6,3,j,.312)
        if j%2==0:cyl((0,0,-.2),p,.064,'Bark',4,.028,False,False)
    part('Distance')
    ellip((0,0,.679),(1.564,1.386,.986),'Leaf' if not dry else 'DryLeaf',6,2,123,.228)
    done()
def cluster(id,mats,y=1.0):
    begin(id)
    R=random.Random(712)
    for i in range(4):
        a=i*2.399
        f=[1.32,.77,.475,.389][i]
        center=vec(0,0,.32*f*y) if i==0 else ray(a)*1.522
        n=7
        v=[]
        for level,spread in [(-.861,.873),(.178,1.08),(.79,.799),(1.14,.54)]:
            v.append([center+vec(-.15*level*f,0,y*level*f+R.uniform(-.16,.13)*f)+ray(j*2*pi/n+.12*level)*spread*f*R.uniform(.89,1.37) for j in range(n)])
        for j in range(3):
            for k in range(n):
                a=v[j];b=v[j+1]
                u=(k+1)%n
                quad(a[k],a[u],b[u],b[k],mats[j] if k%3 else mats[max(0,j-1)])
        mesh(v[-1],[tuple(range(n))],mats[-1])
    part('Distance')
    ellip((0,0,.482*y),(1.9,1.793,y*1.586),mats[1],6,3,2091,.238)
    done()
def tuft(id,count,kind):
    begin(id)
    R=random.Random(count+33)
    for i in range(count):
        a=R.uniform(0,6.28)
        d=ray(a)
        right=ray(a+.5*pi)
        p=vec(R.uniform(-1.45,1.45),R.uniform(-1.,1.),-.185)
        if kind=='reed':
            h=R.uniform(.62,1.43)
            tint='Straw'
            mid=p+vec(0,0,h*.78)+d*.059
            top=p+vec(0,0,h)+d*.13
            side=right*.036
            quad(p-side,p+side,mid+side,mid-side,'Stand')
            mesh([mid-side*1.543,mid+side*1.543,top],[(0,1,2)],tint)
        elif kind=='crop':
            height=R.uniform(.72,1.26)
            end=p+vec(0,0,height)
            side=right*.061
            quad(p-side,p+side,end+side*.35,end-side*.35,'Straw')
            mesh([end-side,end+side,end+vec(.029,0,.29)],[(0,1,2)],'Wheat')
        elif kind=='flower':
            top=p+vec(0,0,R.uniform(.48,.861))+d*.12
            side=right*.029
            quad(p-side,p+side,top+side,top-side,'Leaf')
            n=5
            vertices=[top+ray(k*2*pi/n)*.132+vec(0,0,.058+sin(k*1.575)*.043) for k in range(n)]
            mesh(vertices,[tuple(range(n))],['Petal','Blossom','Flower','Iris','CoralBud'][i%5])
        elif kind=='agave':
            width=right*.148
            p=vec(0,0,-.076)
            mid=p+d*.622+vec(0,0,.331)
            tip=p+d*R.uniform(.644,1.04)+vec(0,0,R.uniform(.613,1.44))
            mesh([p,mid-width,tip,mid+width,mid+vec(0,0,.177)],[(0,1,4),(4,1,2),(0,4,3),(4,2,3)],'Cacti' if i%2 else 'Spines')
        else:
            tint=['Grass','Stand','Sprout','Bud'][i%4] if kind=='green' else ['DryLeaf','Stand','Straw'][i%3]
            w=R.uniform(.058,.127)
            end=p+d*R.uniform(.097,.362)+vec(0,0,R.uniform(.333,.755))
            for s in [-1,1]:
                mesh([p-right*w,p+right*w,end+right*.121*s],[(0,1,2)],tint)
    done()
def knoll():
    begin('Butte')
    R=random.Random(77)
    n=10
    rows=[]
    for h,w in [(-3.18,.96),(.44,1.),(1.94,.857),(2.64,.806),(2.87,.935),(3.76,.825),(6.88,.639),(7.42,.742),(8.09,.73),(8.29,.568)]:
        out=[]
        for k in range(n):
            a=(k+.16)*2*pi/n
            pt=ray(a)*w*R.uniform(3.83,4.85)
            pt.y*=.817
            pt.z=h+pt.x*.086+.11*sin(k*2.831)
            out.append(pt)
        rows.append(out)
    bands=['SandRed','RustRock','Ochre','SandRed','SandTop','Ochre','SandRed','RustRock','SandTop']
    for j,m in enumerate(bands):
        a=rows[j];b=rows[j+1]
        for k in range(n):
            u=(k+1)%n
            quad(a[k],a[u],b[u],b[k],m if k%3!=1 else bands[max(0,j-1)])
    mesh(rows[-1],[tuple(range(n))],'SandTop')
    part('Distance')
    cyl((0,0,-3),(0,0,6.89),4.66,'Ochre',7,2.58,False,False)
    cyl((0,0,6.89),(0,0,8.17),3.273,'SandTop',7,3.097)
    done()
shrubs('Brush')
shrubs('Tumble',True)
cluster('Granite',['Shale','Flint','Ash','StoneTop'])
cluster('Sandstone',['SandRed','Ochre','RustRock','SandTop'],.747)
cluster('Snowrock',['Shale','Flint','Frost','Frost'],1.33)
knoll()
tuft('Meadow',24,'green')
tuft('Stubble',15,'dry')
tuft('Foxtail',32,'crop')
tuft('Wildflower',14,'flower')
tuft('Rush',19,'reed')
tuft('Agave',14,'agave')
save()
group_photo('plants',[(id,((n%6)-2.5)*4.11,(3.-n//6*6.),.421 if id=='Butte' else 1.) for n,id in enumerate(flora)],26.7,1.39,.184,.39)

