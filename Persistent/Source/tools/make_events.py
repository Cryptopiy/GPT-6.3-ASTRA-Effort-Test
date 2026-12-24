"""Routes refer to fixed metric arc distances from tools/world/bake.py."""
from pathlib import Path
import json
D=Path(__file__).resolve().parents[1]/'data'/'events'
rows=[
# id, name, category, road, arc distance, sector meters, direction, offset, gold criterion, gate interval
 ('avalanche','Лавина','trap',0,6920,0,1,0,165,0),
 ('salt','Соляная прямая','trap',0,16202,0,1,0,187,0),
 ('launch','Первый свет','trap',1,2065,0,1,0,158,0),
 ('stock','Конюшни','trap',3,1453,0,1,0,169,0),
 ('red','Красный песок','trap',0,1363,0,1,0,174,0),
 ('caravan','Караван','trap',4,671,0,1,0,151,0),
 ('mercury','Меркурий','speed',1,3113,1060,1,0,210,80),
 ('beach','Прибой','speed',0,18502,930,1,0,161,90),
 ('mistral','Мистраль','speed',0,11301,1082,1,0,141,90),
 ('field','Межа','speed',4,1333,621,1,0,147,78),
 ('ribbon','Волчий хвост','drift',0,5444,947,1,0,2950,83),
 ('hairpin','Три шпильки','drift',0,8174,807,1,0,2400,81),
 ('ochre','Охра','drift',0,2218,966,1,0,2860,75),
 ('dust','Меловой след','drift',5,273,713,1,0,1780,82),
 ('curve','Морская змейка','drift',9,1578,872,1,0,2550,77),
 ('karst','Карст','jump',12,626,0,1,2.0,34,0),
 ('clay','Тёплый восход','jump',6,709,0,1,1.98,39,0),
 ('crest','Через гребень','jump',7,448,0,1,1.96,44,0),
 ('sprint','Спринт «Меридиан»','race',1,129,4716,1,0,109,212),
 ('shore','Гран-при бухты','race',0,14788,3200,1,0,93,176),
 ('rally','Ралли «Шафран»','race',6,87,2197,1,0,76,140),
 ('fields','Кросс по лугам','race',14,69,1371,1,0,48,101),
 ('summit','Восхождение','race',2,254,2704,1,0,81,183),
 ('crown','Кольцо ветров','lap',0,37,0,1,0,582,237),
 ('mint','Мята','relic',3,1206,0,1,9,1,0),
 ('copper','Малахит','relic',4,482,0,1,-9,1,0),
 ('opal','Опал','relic',0,9337,0,1,-10,1,0),
 ('amber','Янтарь','relic',10,140,0,1,8,1,0),
 ('jasper','Яшма','relic',0,3768,0,1,10,1,0),
 ('pearl','Жемчуг','relic',0,17247,0,1,-10,1,0),
 ('iris','Ирис','relic',7,222,0,1,9,1,0),
 ('crystal','Лёд','relic',8,573,0,1,-9,1,0),
 ('clifflens','Маяк над морем','photo',1,5144,0,1,0,1,0),
 ('fieldlens','Белые крылья','photo',1,2259,0,1,0,1,0),
 ('oldlens','Старый форт','photo',0,10103,0,1,0,1,0),
 ('dunelens','Каменные столы','photo',5,1432,0,1,0,1,0),
 ('lido','Находка в горах','barn',11,524,0,1,10,1,0),
]
# Run-up distance, player lane offset, target offset across the jump deck (m).
launches={'karst':(78,-.47,-.712),'clay':(103,2.12,.57),'crest':(72,2.88,.216)}
for rec in rows:
    obj=dict(zip(['key','title','kind','road','distance','length','dir','side','gold','checkpoint'],rec))
    with (D/(rec[0]+'.tres')).open('w',encoding='utf8') as f:
        f.write('[gd_resource type="Resource" script_class="EventSpec" load_steps=2 format=3]\n\n[ext_resource type="Script" path="res://data/event_spec.gd" id="1_s"]\n\n[resource]\nscript = ExtResource("1_s")\n')
        for k,v in obj.items():f.write(k+' = '+json.dumps(v,ensure_ascii=False)+'\n')
        if rec[0] in launches:f.write('runup = Vector3(%s, %s, %s)\n'%launches[rec[0]])
(D/'manifest.json').write_text(json.dumps([row[0] for row in rows],indent=2))
