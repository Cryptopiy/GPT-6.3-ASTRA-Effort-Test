setup_studio()
sc.cycles.samples=4
sc.render.resolution_x=584;sc.render.resolution_y=328
for idx in range(10):
    ident=FLEET[idx][0]
    t=FLEET[idx][2]/4.48
    render_asset(ident,tuple(q*t for q in (-4.34,-6.85,2.425)),(0,-.296,FLEET[idx][4]*.488),'_edition')
    render_asset(ident,tuple(q*t for q in (5.12,6.39,2.19)),(0,.183,FLEET[idx][4]*.488),'_face')
save()
