import json,os
def resource(name,data):
 text='[gd_resource type="Resource" script_class="" load_steps=2 format=3]\n\n[ext_resource type="Script" path="res://code/spec.gd" id="1"]\n\n[resource]\nscript = ExtResource("1")\nvalues = '
 open('data/'+name+'.tres','w').write(text+json.dumps(data,ensure_ascii=False,indent=1)+'\n')
exec(open('tools/cars.py').read().split('def car')[0].split('read())',1)[1])
for i,((name,body,paint,length,width,belt,roof,wheel,front,back,cb,cf,cr,ct),profile) in enumerate(zip(models,[
 ['C 482','FWD',1170,151,207,1.04,.72,.48,36,6600,4,1.04],
 ['B 524','FWD',1480,211,227,1.06,.66,.52,34,6650,4,.87],
 ['A 731','RWD',1740,433,279,1.02,.53,.54,36,6200,8,.68],
 ['A 785','RWD',1290,335,282,1.22,.62,.46,37,7800,6,1.01],
 ['S 841','RWD',1640,504,318,1.24,.5,.48,31,7600,8,.89],
 ['S 956','AWD',1440,620,358,1.37,.43,.4,33,8600,10,1.05],
 ['A 770','AWD',1250,295,248,1.13,1.09,.51,40,7900,4,1.17],
 ['B 577','AWD',2200,291,208,.98,1.2,.8,36,6000,6,.77],
 ['B 596','RWD',2410,341,228,.96,1.05,.85,33,5800,8,.71],
 ['D 345','RWD',920,82,171,.9,.61,.45,41,5900,4,.91]])):
 rating,drive,mass,kw,vmax,grip,off,cg,lock,redline,cyl,tone=profile
 ratios=[.262,.406,.565,.704,.858,1.035] if i not in [2,9] else [.32,.535,.775,1.035]
 resource(str(i),dict(name=name,body=body,paint=paint,length=length,width=width,belt=belt,roof=roof,wheel=wheel,wb=front-back,ct=ct,rating=rating,drive=drive,mass=mass,kw=kw,vmax=vmax,grip=grip,off=off,cg=cg,lock=lock,redline=redline,cyl=cyl,tone=tone,ratios=ratios,torque=[.61,.86,1.,.98,.81],spring=10+grip*4-cg*6,damper=1.08-.32*cg,aero=grip**2*.0015,bias=.52+.09*cg,traction=[1,.96,.59+.32*off,.48+.36*off,.37+.30*off,.29+.32*off,.785]))
resource('options',dict(surfaces=['Асфальт','Бетон','Грунт','Гравий','Трава','Песок','Мокрый асфальт'],upgrades={'Мотор':.23,'Шины':.125,'Подвеска':.21,'Тормоза':.19,'Снижение массы':.12,'Аэродинамика':.38},tuning=['Главная пара','Давление шин','Развал','Пружины','Амортизаторы','Стабилизатор','Прижимная сила','Баланс тормозов'], weather={'clear':[0.,0.,.0005,1.0],'cloudy':[.74,.0,.001,1.0],'rain':[.83,.7,.0022,.82],'fog':[.82,.16,.009,.94],'storm':[1.,1.,.004,.7]},skies=['Ясно','Облачно','Дождь','Туман','Гроза']))
