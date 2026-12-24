setup_studio()
sc.cycles.samples=4
sc.render.resolution_x=532;sc.render.resolution_y=308
for idx in range(10):
    id=FLEET[idx][0]
    scale=FLEET[idx][2]/4.53
    render_asset(id,tuple(q*scale for q in (-5.31,6.32,2.04)),(0,0,FLEET[idx][4]*.49),'_nose')
