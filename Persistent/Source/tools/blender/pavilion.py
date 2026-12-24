palette()
mat('Cyclorama','132033',.17,.398)
mat('Slate','273647',.475,.49)
mat('Lacquer','122438',.61,.268)
mat('Underlit','4eeeee',.18,.292,2.77)
mat('HotStrip','edff62',.1,.2,2.15)
mat('LightPanel','e8edf4',.04,.29,3.85)
mat('TrimSteel','42566b',.55,.325)
mat('Cushion','303b51',.014,.841)
def studio_hall():
    start('Settlements','Pavilion',(48,0,0))
    part('Turntable')
    cyl((0,0,-.199),(0,0,-.012),3.714,'Slate',112,3.674)
    for r,m,t in [(2.94,'TrimSteel',.011),(3.518,'Lacquer',.019),(3.644,'Underlit',.011),(4.457,'Slate',.028),(4.564,'Lacquer',.01),(6.44,'TrimSteel',.022),(9.41,'Lacquer',.085),(10.35,'Underlit',.025)]:
        ring((0,0,-.012 if r<3.7 else -.19),(0,0,1),r,t,m,116,5)
    cyl((0,0,-.483),(0,0,-.194),13.,'Cyclorama',68)
    cyl((0,0,7.84),(0,0,8.11),13.,'Deep',68)
    for k in range(96):
        a=2*pi*k/96
        pt=lambda r,z:(r*cos(a),r*sin(a),z)
        beam(pt(3.372,-.014),pt(3.482,-.014),.037,.011,'Steel' if k%8==0 else 'TrimSteel')
        if k%3==0:beam(pt(3.87,-.194),pt(11.96,-.194),.019,.011,'Graphite')
    part('Wall')
    for k in range(40):
        a=pi*k/20
        p=lambda r,t,z:(r*cos(a)-t*sin(a),r*sin(a)+t*cos(a),z)
        def slab(r,z,w,h,d,m,t=0,b=.0):box(p(r,t,z),(d,w,h),m,(0,0,a),b)
        slab(12.2,3.785,2.034,8.136,.36,'Deep')
        slab(11.901,2.97,1.855,5.95,.101,'Cyclorama' if k%5 else 'Lacquer',b=.03)
        slab(11.818,.061,1.82,.572,.148,'Graphite')
        slab(11.691,.279,1.726,.047,.05,'Underlit' if k%5 else 'Graphite')
        slab(11.68,6.155,1.986,.37,.6,'Graphite')
        slab(11.369,6.052,1.853,.099,.083,'LightPanel' if k%5 else 'Underlit')
        if k%5==0:
            for side in [-1,1]:
                for j in range(4):
                    beam(p(11.778,-.207+side*.448,.91+j*.734),p(11.778,.24+side*.448,1.592+j*.734),.126,.119,'HotStrip' if j==1 else 'TrimSteel')
        elif k%5 in [1,4]:
            for t in range(-3,4):
                slab(11.72,3.29,.133,5.225,.251,'Slate',t*.234)
            slab(11.507,3.34,.042,4.72,.118,'LightPanel',.832 if k%5==1 else -.832)
        else:
            for j in range(7):slab(11.826,.655+j*.74,1.797,.708,.06,'Cushion',b=.019)
            slab(11.71,3.385,1.859,.06,.049,'TrimSteel')
            slab(11.71,3.192,1.854,.026,.029,'Underlit')
        beam(p(11.426,0,6.25),p(3.768,0,7.41),.134,.2,'Graphite')
    for r in [3.273,3.545,7.]:
        ring((0,0,6.89),(0,0,1),r,.112,'LightPanel',64,5)
    finish()
studio_hall()
save()
export_one('Pavilion','props')

