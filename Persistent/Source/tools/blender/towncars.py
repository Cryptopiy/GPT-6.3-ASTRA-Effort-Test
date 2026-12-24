palette()
mat('CabWindow','203b4a',.376,.182)
mat('Pinstripe','fff3db',.26,.492)
mat('Fleet','aac5cd',.32,.32)
mat('Trailer','eeeae0',.22,.365)
mat('FarmGreen','659451',.15,.42)
civilian=[
 ('Mino',4.07,1.773,1.462,2.546,.318),('Courier',5.33,2.01,2.345,3.38,.369),
 ('Freight',7.67,2.423,3.52,4.61,.495),('Shuttle',9.23,2.446,3.112,5.733,.473),
 ('Acre',4.31,2.074,2.641,2.357,.393),('Utility',5.108,1.965,1.792,3.085,.401)]
def daily(idx):
    id,L,W,H,wb,R=civilian[idx]
    start('Traffic',id,((idx-2.5)*4.1,15.,0))
    a=L*.5;b=W*.5
    heavy=idx in [2,3]
    part('Carriage')
    def gritwheel(x,y,z,r,mat0):
        d=1 if x>0 else -1
        depth=r*.647
        o=Vector((x,y,z))
        cyl(o-Vector((d*depth,0,0)),o,r,'Rubber',14)
        cyl(o,o+Vector((.019*d,0,0)),r*.65,mat0,12)
        cyl(o+Vector((.019*d,0,0)),o+Vector((d*.047,0,0)),r*.275,'Graphite',9)
    if idx!=4:
        for side in [-1,1]:
            for y in [-wb*.5,wb*.5]+([-wb*.5+R*2.24] if idx==2 else []):
                gritwheel(side*b,y,R,R,'Forged')
    box((0,0,R+.05),(W*.782,L*.948,.208),'Graphite')
    def loft(data,m):
        verts=[];faces=[]
        for h,x0,back,nose in data:
            u=min(x0*.28,.137)
            verts.extend([(xx,y,h) for xx,y in [(-x0+u,back),(x0-u,back),(x0,back+u),(x0,nose-u),(x0-u,nose),(-x0+u,nose),(-x0,nose-u),(-x0,back+u)]])
        for k in range(len(data)-1):
            q=k*8
            for i in range(8):faces.append((q+i,q+(i+1)%8,q+(i+1)%8+8,q+i+8))
        faces.extend([tuple(range(7,-1,-1)),tuple(range(len(verts)-8,len(verts)))])
        mesh(verts,faces,m)
    if idx==4:
        for side in [-1,1]:
            gritwheel(side*b,-wb*.5,.699,.699,'Badge')
            gritwheel(side*b*.846,wb*.5,.441,.441,'Badge')
            box((side*.773,-wb*.5,1.437),(.507,1.346,.096),'FarmGreen')
            box((side*.653,.134,.419),(.332,.417,.106),'Deep')
        box((0,.568,1.01),(1.271,2.718,.84),'Fleet',bevel=.107)
        box((0,-.816,1.801),(1.365,1.497,1.37),'CabWindow',bevel=.102)
        box((0,-.816,2.531),(1.536,1.668,.159),'FarmGreen',bevel=.064)
        box((0,1.949,.913),(.903,.064,.672),'Graphite')
        for i in range(5):box((0,1.997,.719+i*.078),(.841,.016,.032),'Steel')
        for side in [-1,1]:
            box((side*.653,-.122,1.919),(.075,.065,1.2),'Graphite')
        cyl((.419,.664,1.34),(.419,.664,2.206),.057,'Satin',8)
        cyl((-.458,-.427,2.6),(-.458,-.427,2.759),.078,'Amber',9)
    else:
        if idx==0:
            belt=H*.608
            loft([(.225,b*.91,-a+.106,a-.08),(.522,b*.971,-a,a),(belt,b*.926,-a+.07,a-.084)],'Fleet')
            loft([(belt,b*.922,-a+.172,a*.591),(H-.082,b*.777,-a+.61,a*.147)],'CabWindow')
            box((0,-.557,H-.046),(W*.792,1.792,.102),'Fleet',bevel=.044)
            for s in [-1,1]:
                for y in [-.98,.06]:
                    beam((s*b*.934,y,belt),(s*b*.777,y,H-.062),.055,.044,'Graphite')
                beam((s*b*.929,a*.567,belt),(s*b*.77,a*.104,H-.043),.089,.066,'Fleet')
                box((s*b*.961,.1,belt-.151),(.029,.196,.047),'Steel')
        if idx==1:
            loft([(.245,b*.91,-a+.046,a-.1),(.463,b*.963,-a,a),(1.164,b*.962,-a,a-.067)],'Fleet')
            loft([(1.126,b*.94,-a+.01,2.14),(H-.09,b*.858,-a+.181,1.413)],'CabWindow')
            box((0,-.904,1.656),(W*.948,3.495,1.28),'Fleet',bevel=.111)
            box((0,-.508,H-.083),(W*.913,4.023,.139),'Fleet',bevel=.062)
            for side in [-1,1]:
                box((side*b*.952,-.729,1.521),(.051,3.3,.14),'Pinstripe')
                beam((side*b*.938,2.069,1.16),(side*b*.848,1.357,H-.067),.116,.079,'Fleet')
                box((side*.413,-a-.003,1.617),(.741,.032,.51),'CabWindow')
            box((0,-a-.012,1.263),(.023,.014,1.998),'Graphite')
        if idx==2:
            box((0,-1.143,2.084),(W*.96,L-2.347,2.854),'Trailer',bevel=.081)
            for side in [-1,1]:
                for j in range(9):
                    box((b*side*.971,-a+.201+j*.604,2.12),(.042,.035,2.718),'Steel')
                box((b*side*.974,-1.161,2.44),(.019,L-2.402,.462),'Fleet')
                box((b*side*.974,-1.161,2.084),(.019,L-2.402,.041),'Caliper')
                box((side*.204,-a-.017,2.12),(.039,.038,2.533),'Graphite')
            loft([(.52,b*.93,1.584,a),(1.65,b*.96,1.584,a)],'Fleet')
            loft([(1.65,b*.93,1.611,a-.071),(2.52,b*.881,1.612,a-.303)],'CabWindow')
            loft([(2.52,b*.931,1.616,a-.218),(3.241,b*.881,1.618,a-.845)],'Fleet')
            for side in [-1,1]:
                beam((side*b*.888,a-.145,1.64),(side*b*.844,a-.325,2.52),.108,.104,'Graphite')
            box((0,a+.008,1.199),(1.49,.075,.66),'Graphite',bevel=.036)
            for j in range(6):box((0,a+.053,.944+.091*j),(1.288,.024,.023),'Steel')
        if idx==3:
            loft([(.412,b*.926,-a,a),(1.382,b*.957,-a,a)],'Fleet')
            loft([(1.379,b*.958,-a,a),(H-.276,b*.941,-a+.132,a-.108)],'CabWindow')
            box((0,0,H-.179),(W*.936,L-.146,.241),'Pinstripe',bevel=.109)
            box((0,-.333,H-.018),(1.416,3.199,.273),'Satin',bevel=.051)
            box((0,0,1.208),(W*.969,L*.956,.18),'Pinstripe',bevel=.038)
            for side in [-1,1]:
                for k in range(8):
                    box((side*b*.943,-a+.215+k*1.257,2.062),(.058,.072,1.491),'Fleet')
                box((side*.527,a-.018,2.369),(.736,.075,.183),'Amber')
            for y in [.3,3.61]:
                box((b*.967,y,1.516),(.046,1.146,1.973),'CabWindow')
                box((b*.994,y,1.517),(.051,.052,2.019),'Satin')
        if idx==5:
            loft([(.377,b*.927,-a+.01,a-.013),(1.054,b*.948,-a,a)],'Fleet')
            loft([(1.053,b*.905,-.609,1.344),(H-.086,b*.811,-.545,.734)],'CabWindow')
            box((0,.121,H-.047),(W*.83,1.359,.115),'Fleet',bevel=.037)
            box((0,-1.604,1.062),(W*.81,1.706,.073),'Graphite')
            for s in [-1,1]:
                beam((s*b*.911,1.309,1.014),(s*b*.802,.712,H-.052),.061,.058,'Fleet')
                beam((s*b*.903,-.592,1.031),(s*b*.801,-.556,H-.038),.118,.066,'Fleet')
        for side in [-1,1]:
            box((side*(b+.035),a-(.473 if heavy else 1.17),H*(.662 if not heavy else .574)),(.183,.158,.152 if not heavy else .331),'Graphite',bevel=.03)
            box((side*b*.729,-a-.01,R+.287),(.291,.054,.123),'Tail',bevel=.018)
            box((side*b*.698,a+.012,R+.277),(.327,.121,.127),'LED',bevel=.029)
            box((side*b*.859,a+.017,R+.218),(.069,.072,.142),'Amber')
        box((0,a+.018,R-.011),(W*.884,.157,.145),'Graphite',bevel=.045)
        box((0,-a-.026,R-.011),(W*.863,.119,.124),'Graphite',bevel=.044)
        box((0,-a-.047,R+.188),(.351,.034,.112),'Plate')
        if not heavy:
            box((0,a+.031,R+.219),(.698,.098,.229),'Graphite',bevel=.033)
            box((0,a+.084,R+.24),(.581,.016,.028),'Steel')
    finish()
for idx in range(6):daily(idx)
save()
for row in civilian:export_one(row[0],'traffic')
