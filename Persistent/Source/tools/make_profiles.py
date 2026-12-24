"""Rebuild editable text resources from independently authored size and dynamometer profiles."""
from pathlib import Path
import math,sys,json
sys.path.insert(0,str(Path(__file__).parent/'blender'))
from fleet import FLEET
base=Path(__file__).resolve().parent.parent/'data'
def save(kind,cls,sub,name,fields):
    p=base/sub/(name+'.tres')
    with p.open('w',encoding='utf8') as f:
        f.write(f'[gd_resource type="Resource" script_class="{cls}" load_steps=2 format=3]\n\n[ext_resource type="Script" path="res://data/{kind}_spec.gd" id="1_spec"]\n\n[resource]\nscript = ExtResource("1_spec")\n')
        for k,v in fields.items():
            if isinstance(v,str) and v.startswith('!'):s=v[1:]
            elif isinstance(v,tuple):s='Vector3('+', '.join(str(round(t,5)) for t in v)+')'
            elif isinstance(v,list):s='PackedFloat32Array('+', '.join(str(round(t,5)) for t in v)+')'
            else:s=json.dumps(v,ensure_ascii=False)
            f.write(k+' = '+s+'\n')
def color(h):return '!Color('+', '.join(str(round(int(h[i:i+2],16)/255,5)) for i in [0,2,4])+', 1)'
# kg, power kW, torque Nm, rpm, v, grip, dirt affinity, front ratio, lock, travel, springs frequency, damping factor, downforce, drag, brake balance, cylinders, turbo, gears
profiles=[
 ('Хот-хэтч','B 625',1150,157,283,6850,232,1.09,.99,1,.28,.171,2.02,.69,.24,.382,.635,4,True,[3.18,2.09,1.52,1.19,.963,.808]),
 ('Седан','C 531',1505,143,244,6550,218,1.018,.94,1,.22,.186,1.79,.73,.17,.387,.628,4,False,[3.65,2.21,1.52,1.16,.925,.78]),
 ('Маслкар','A 718',1645,346,601,6510,274,1.085,.897,0,.66,.153,1.984,.634,.41,.497,.595,8,False,[3.08,2.081,1.487,1.132,.876,.667]),
 ('Спорткупе','S 822',1375,332,482,7870,302,1.253,.93,0,.51,.15,2.21,.731,.785,.369,.591,6,True,[3.33,2.24,1.655,1.29,1.058,.872,.731]),
 ('Гран-турер','S 850',1687,408,676,7340,321,1.205,.887,.314,.38,.15,2.043,.76,.712,.342,.604,8,True,[3.55,2.44,1.8,1.435,1.154,.962,.806,.682]),
 ('Суперкар','X 955',1292,546,719,8870,363,1.357,.82,.342,.536,.136,2.49,.765,1.38,.367,.566,10,False,[3.09,2.101,1.61,1.313,1.062,.91,.779]),
 ('Ралли','A 793',1210,258,444,7480,246,1.142,1.32,.465,.595,.241,2.08,.685,.665,.439,.592,4,True,[3.004,2.243,1.707,1.347,1.056,.854]),
 ('Вездеход','B 641',2105,267,579,6350,211,1.01,1.36,.485,.684,.306,1.705,.695,.248,.716,.619,6,True,[4.011,2.556,1.77,1.304,1.037,.857,.732]),
 ('Пикап','B 607',2290,283,594,5980,207,.982,1.257,.296,.616,.298,1.581,.682,.196,.739,.633,8,False,[4.1,2.48,1.66,1.226,.925,.729]),
 ('Родстер','C 443',891,99,161,6340,195,1.036,.909,0,.244,.183,1.759,.663,.12,.453,.574,4,False,[3.28,2.096,1.433,1.164,.933])]
for i,(body,perf) in enumerate(zip(FLEET,profiles)):
    name,style,L,W,H,wb,R,T,low,belt,cowl,ra,rb,deck,cw,drop,tailtone,paint,spokes=body
    family,rank,mass,kw,tq,rev,v,g,off,split,lsd,travel,freq,damp,df,drag,bb,cyl,turbo,ratios=perf
    track=W-T*.98-.036
    final_drive=rev*.954*(2*math.pi*R)*3.6/(60*v*ratios[-1])
    curve=[.585,.745,.91,1.,.991,.927,.808] if turbo else [.527,.641,.762,.88,.979,1.,.85]
    stiffness=mass*.25*(2*math.pi*freq)**2
    height=[.401,.397,.402,.363,.384,.328,.458,.589,.625,.361][i]
    save('car','CarSpec','cars',name,dict(model=name,family=family,rank=rank,drive='FWD' if split==1 else 'RWD' if split==0 else 'AWD',paint=color(paint),mass_kg=mass,size=(W,H,L),com=(0,height,-.035 if split>.5 else .019),radius=R,wheelbase=wb,track_width=track,cockpit=(-W*.209,belt+(H-belt)*.607,-(cowl-.861)),hood=(0,belt+.185,-cowl-.056),kw=kw,peak_torque=tq,torque_curve=curve,gears=ratios,final_drive=round(final_drive,4),redline=rev,vmax=v,split=split,lsd=lsd,grip=[g,g*.972,g*off,g*off,g*off,g*off,g*.96],stiffness=round(stiffness),damping=round(2*damp*math.sqrt(stiffness*mass*.25)),roll_bar=round(stiffness*(.171 if off>1.15 else .281)),travel=travel,downforce=df,drag=drag,brake_bias=bb,lock_deg=[35.5,33,38,36.5,33,35,42,38,36,39][i],cylinders=cyl,timbre=[1.09,.861,.695,1.042,.91,1.164,1.044,.775,.654,.831][i],turbo=turbo,ride=low))
for k,t,g,drag,p,h,loose in [
 ('asphalt','Асфальт',1.,.014,1.,'cfd6db',False),('concrete','Бетон',.98,.016,1.09,'bfc3c4',False),
 ('dirt','Грунт',.753,.046,.79,'c99461',True),('gravel','Гравий',.706,.058,1.37,'b8a58e',True),
 ('grass','Трава',.636,.093,.65,'b2ad70',True),('sand','Песок',.524,.148,.71,'f5c583',True),
 ('wet','Мокрый асфальт',.897,.02,1.59,'bad4db',False)]:
 save('surface','SurfaceSpec','surfaces',k,dict(title=t,grip=g,resistance=drag,rolling_tone=p,dust=color(h),loose=loose))
for k,t,a,u in [('engine','Двигатель',.104,'мощность'),('tires','Шины',.055,'сцепление'),('springs','Подвеска',.12,'жёсткость'),('brakes','Тормоза',.13,'тормозной момент'),('weight','Облегчение',-.056,'масса'),('aero','Аэродинамика',.267,'прижим')]:
 save('upgrade','UpgradeSpec','upgrades',k,dict(key=k,title=t,effect=a,units=u))
for k,t,a,b,step,v,u in [('gearing','Главная пара',.78,1.22,.02,1.,'×'),('pressure','Давление',1.4,3.2,.1,2.2,'бар'),('camber','Развал',-4,1,.25,-1.,'°'),('springs','Пружины',.68,1.4,.04,1.,'×'),('damp','Амортизаторы',.64,1.36,.04,1.,'×'),('roll','Стабилизатор',.5,1.6,.05,1.,'×'),('aero','Прижимная сила',.6,1.6,.05,1.,'×'),('bias','Баланс передних',-.1,.1,.01,0.,'Δ')]:
 save('tuning','TuningSpec','tuning',k,dict(title=t,minimum=a,maximum=b,step=step,standard=v,units=u,key=k))
for k,t,h,c,r,g,l,w,tint in [('clear','Ясно',.00052,.206,0,1.,1.,0,'cce3fe'),('cloudy','Облачно',.00096,.687,0,.988,.724,.05,'bdcad4'),('rain','Дождь',.00228,.868,.694,.876,.517,.846,'92adbd'),('fog','Туман',.00742,.632,0,.951,.631,.28,'c9d7d6'),('storm','Гроза',.00336,.98,1,.761,.323,1,'708798')]:
 save('weather','WeatherSpec','weather',k,dict(title=t,haze=h,cloud=c,rain=r,grip=g,light=l,wet=w,tint=color(tint)))
