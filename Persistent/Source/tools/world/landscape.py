from bake import *
from scipy.ndimage import distance_transform_edt
import zlib
def carve():
    global grid_x,grid_z,nn,distances
    cm=np.linspace(-HALF,HALF,COUNT)
    grid_x,grid_z=np.meshgrid(cm,cm)
    terrain=height(grid_x,grid_z)
    mark('landscape')
    points=np.concatenate([r.p for r in roads])
    nn=cKDTree(points)
    distances=np.empty((COUNT,COUNT))
    nearest=np.empty((COUNT,COUNT),np.int32)
    for j in range(0,COUNT,128):
        distances[j:j+128],nearest[j:j+128]=nn.query(np.stack([grid_x[j:j+128],grid_z[j:j+128]],axis=2))
    mark('distance map')
    def flatten(field):return np.concatenate([getattr(r,field) for r in roads])
    tall=flatten('h')
    fx,fz=flatten('f').T
    width=flatten('widths')
    tube=flatten('tunnel')
    bank=flatten('bank')
    slope=np.concatenate([np.gradient(r.h)/np.maximum(.1,np.linalg.norm(np.gradient(r.p,axis=0),axis=1)) for r in roads])
    blend=np.concatenate([smooth((distance_transform_edt(r.bridge)*DS)/34) for r in roads])
    dx=grid_x-points[nearest,0];dz=grid_z-points[nearest,1]
    cross=fx[nearest]*dz-fz[nearest]*dx
    along=fx[nearest]*dx+fz[nearest]*dz
    surface=tall[nearest]+slope[nearest]*along+bank[nearest]*cross
    distance=distances-width[nearest]
    normal_road=1-blend[nearest]
    # Carry road elevation through the larger landform first. Blend cuts back into the
    # base relief over a smaller radius. The same height samples feed render and physics.
    pinch=smooth((9-distance)/7)*normal_road
    def spread(a):
        return gaussian_filter(a[::4,::4],5.7,mode='nearest')
    coarse_blend=spread(pinch)
    coarse_bias=spread((surface-terrain)*pinch)
    bias=coarse_bias/(coarse_blend+.038)
    from scipy.ndimage import zoom
    hs=zoom(bias,(COUNT/len(bias),COUNT/len(bias)),order=1)
    sea_off=smooth((terrain+2)/18)
    terrain+=hs*.791*sea_off
    # Make broad shoulders, fair embankments and clear roadbed margin.
    extent=23.+np.clip(np.abs(terrain-surface)*.456,0,45)
    cut=smooth((extent-distance)/(extent-4.25))*normal_road
    cut=np.where(tube[nearest],smooth((12.-distance)/8.),cut)
    soft=gaussian_filter(cut*(surface-terrain),2.85)
    terrain+=soft
    terrain=terrain*(1-cut)+cut*(surface-.137-smooth((distance-.86)/7.5)*.168)
    # Clear the center of a span, retain a stone landing at each abutment.
    over=blend[nearest]
    opening=smooth((22-distance)/13)*over
    terrain=np.minimum(terrain,terrain+(surface-.215-terrain)*opening)
    # Overburden for the two tunnel scenery strips, where the bore is a separate roof.
    terrain+=tube[nearest]*25*smooth((distance-4.3)/23)*smooth((82-distance)/41)
    terrain=gaussian_filter(terrain,.58)
    near=distance<4.01
    terrain[near]=np.minimum(terrain[near],surface[near]-.128)
    # Guarantee underpass clearance at lateral edges and wherever a branch overlaps.
    for r in roads:
        for lateral in np.arange(-1.0,1.1,.2):
            for frac in [0.,.5]:
                center=r.p+r.side*(r.widths[:,None]*lateral)
                y=r.h+r.bank*r.widths*lateral
                if frac>0:
                    center=mix_sample(center)
                    y=mix_sample(y)
                xx,zz=((center.T+HALF)/RES)
                g=map_coordinates(terrain,[zz,xx],order=1)
                above=g-y+.075
                affected=above>.001
                if affected.any():
                    for dx0,dz0 in [(0,0),(1,1),(1,0),(0,1)]:
                        pairs=(zz[affected].astype(int)+dz0,xx[affected].astype(int)+dx0)
                        np.minimum.at(terrain,pairs,terrain[pairs]-above[affected])
    return terrain.astype(np.float32)
def mix_sample(x):return (x[1:]+x[:-1])*.5
def write(terrain,junctions):
    (D/'relief.lfb').write_bytes(terrain.astype('<f4').tobytes())
    (ROOT/'backups').mkdir(exist_ok=True)
    (ROOT/'backups'/'base-relief.lfb').write_bytes(terrain.astype('<f4').tobytes())
    data={'seed':SEED,'res':RES,'count':COUNT,'half':HALF,'roads':[],'nodes':[list(map(lambda v:round(float(v),3),n['p'])) for n in junctions]}
    gap_min=100
    for i,r in enumerate(roads):
        # Cache road deck elevations and frames with a tiny rendering bias for secondary alignments.
        samples=[]
        for j,((x,z),h,(fx,fz),bank,width,curve,cross,span,tunnel,node,distance) in enumerate(zip(r.p,r.h,r.f,r.bank,r.widths,r.curv,r.jdist,r.bridge,r.tunnel,r.nodes,r.km)):
            samples.append([round(x,3),round(h,4),round(z,3),round(fx,6),round(fz,6),round(bank,5),round(width,3),round(curve,6),int(min(cross,200)),2 if tunnel else (1 if span else 0),int(node),round(distance,3)])
        data['roads'].append({'id':r.id,'title':r.title,'width':r.width,'speed':r.speed,'kind':r.kind,'closed':r.closed,'samples':samples})
        for side in [-.94,-.54,0,.54,.94]:
            x,z=((r.p+r.side*(r.widths*side)[:,None]).T+HALF)/RES
            h0=map_coordinates(terrain,[z,x],order=1)
            gap_min=min(gap_min,(r.h+r.bank*r.widths*side-h0).min())
    print('Minimum measured road clearance',gap_min,flush=True)
    (D/'network.json').write_text(json.dumps(data,ensure_ascii=False,separators=(',',':')),encoding='utf-8')
    mark('written')
def noises():
    # Periodic noise octaves stored in independent channels for stone, asphalt and clouds.
    from scipy.ndimage import zoom
    n=512
    def noise(res):return zoom(R.normal(0,1,(res,res)),n/res,order=3,mode='grid-wrap',grid_mode=True)
    g=(noise(4)*.62+noise(8)*.427+noise(16)*.271+noise(32)*.157+noise(64)*.098+noise(128)*.048)
    h=noise(256)*.37+noise(512)*.74+noise(64)*.14+noise(32)*.14
    b=(noise(8)*.61+noise(16)*.477+noise(32)*.324+noise(64)*.176+noise(128)*.075)
    img=np.stack([g,h,b],axis=2)
    Image.fromarray(np.uint8(np.clip(.5+img*.205,0,1)*255)).save(ROOT/'art'/'mineral.png')
if __name__=='__main__':
    junctions=align()
    heightfield_network(junctions)
    terrain=carve()
    write(terrain,junctions)
    plot(junctions,terrain)
    noises()
    mark('complete')
