for i in (3,5):build_car(i)
save()
setup_studio()
sc.cycles.samples=5
sc.render.resolution_x=696;sc.render.resolution_y=400
for i in (3,5):
    ident=FLEET[i][0]
    render_asset(ident,(-4.86,-6.86,2.02),(0,-.2,.652),'_aero')
    render_asset(ident,(5.25,6.51,2.35),(0,.12,.636),'_inlet')
vis={o.name:o.hide_render for o in sc.objects}
try:
    for obj in bpy.data.collections['Strale'].objects:
        if '__' in obj.name and obj.name.split('__')[-1] not in ('Body','Engine','Interior','Roof','Steering'):obj.hide_render=True
    render_asset('Strale',(-4.64,-6.65,3.17),(0,-.23,.524),'_undressed')
finally:
    for o in sc.objects:o.hide_render=vis[o.name]
