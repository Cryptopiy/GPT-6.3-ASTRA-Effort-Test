from lineup import lineup
import json,pathlib
def spec(name,d):
 pathlib.Path('data/'+name+'.tres').write_text('[gd_resource type="Resource" load_steps=2 format=3]\n\n[ext_resource type="Script" path="res://code/spec.gd" id="1"]\n\n[resource]\nscript = ExtResource("1")\ndata = '+json.dumps(d,indent=1,ensure_ascii=False)+'\n')
stats=[
 ('Хетчбэк','B 624','FWD',1130,211,226,1.1,1.02,4,32,.12,6950),
 ('Седан','C 540','FWD',1440,182,214,1.03,.94,4,31,.1,6300),
 ('Маслкар','A 748','RWD',1680,506,275,1.04,.94,8,34,.16,6500),
 ('Спорткупе','A 792','RWD',1280,387,282,1.21,1.12,6,36,.32,8250),
 ('Гран-турер','S 831','RWD',1710,594,315,1.2,1.16,12,31,.42,7850),
 ('Суперкар','S 927','AWD',1435,723,342,1.32,1.3,10,33,.62,8900),
 ('Ралли','A 784','AWD',1270,355,244,1.13,.94,4,38,.28,7550),
 ('Внедорожник','B 652','AWD',2090,379,211,1.01,.79,6,35,.1,5900),
 ('Пикап','B 606','RWD',2230,391,212,.99,.76,8,34,.125,5600),
 ('Родстер','D 485','RWD',884,122,192,.994,.885,4,36,.06,6500)]
for i,(t,L,W,B,H,R,A,back,rr,rf,front,paint) in enumerate(lineup):
 role,rank,drive,mass,hp,top,mu,stiff,cyl,lock,aero,red=stats[i]
 dirt=[.72,.68,.65,.67,.64,.62,1.08,1.01,.93,.74][i]
 spec('car'+str(i),dict(id=i,title=t,role=role,rank=rank,drive=drive,mass=mass,hp=hp,top=top,mu=mu,spring=stiff*mass*28,damper=mass*2.51*stiff**.5,cyl=cyl,lock=lock,down=aero,rpm=red,length=L*2,width=W*2,height=H,belt=B,radius=R,axle=L*A,eye=-L*front+1.013,paint=paint,com=H*.335,bias=.57 if drive!='FWD' else .628,gears=[3.98,2.69,1.92,1.49,1.205,1.0] if i!=9 else [3.33,1.97,1.38,1.0],torque=[.75,.87+i%3*.04,.98,1,.88 if i!=2 else .76],grip=[mu,mu*.985,dirt,dirt*.94,dirt*.7,dirt*.635,mu*.793]))
spec('surfaces',dict(names=['АСФАЛЬТ','БЕТОН','ГРУНТ','ГРАВИЙ','ТРАВА','ПЕСОК','МОКРЫЙ АСФАЛЬТ'],drag=[.135,.16,.61,.74,1.43,2.11,.233],sound=[.12,.19,.54,.79,.39,.37,.34]))
spec('upgrades',dict(labels=['Двигатель','Шины','Подвеска','Тормоза','Облегчение','Аэродинамика'],gain=[.21,.137,.22,.235,.123,.68]))
spec('tune',dict(labels=['Главная пара','Давление шин','Развал','Пружины','Амортизаторы','Стабилизатор','Прижим','Баланс тормозов'],units=['%',' бар','°','%','%','%','%','%'],base=[100,2.2,-1,100,100,100,100,58],steps=[2,.1,.25,5,5,5,5,1],low=[80,1.6,-4,65,65,50,50,45],high=[120,3.1,0,140,140,150,150,75]))
spec('weather',dict(ids=['clear','cloudy','rain','fog','storm'],labels=['Ясно','Облачно','Дождь','Туман','Гроза'],sun=[1,.58,.32,.48,.18],fog=[.00079,.00156,.0031,.009,.0049],wet=[0,0,.84,.23,1],cloud=[.36,.69,.89,.73,1]))
