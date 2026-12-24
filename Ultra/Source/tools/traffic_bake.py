"""Bake lower-detail AI cars from the project's original garage meshes.
Coordinates, pivots, head/brake lamp slots and scale follow traffic_driver.gd.
"""
import json, struct
from math import sqrt
from collections import defaultdict
from pathlib import Path
root=Path(__file__).resolve().parents[1]/"assets/imported"
palette=[
    ("Fleet_Paint","746c63",.38,.26),
    ("Fleet_Glass","14232a",.64,.179),
    ("Fleet_Head","bdb9ac",.55,.18),
    ("Fleet_Taillight","670f17",.34,.25),
    ("Fleet_Detail","ffffff",.31,.37),
]
def linear(rgb):return [(c/255.)**2.2 for c in bytes.fromhex(rgb)]
def emit(donor,label,size):
    source=(root/"cars"/f"{donor}.glb").read_bytes()
    length=struct.unpack_from("<I",source,12)[0]
    doc=json.loads(source[20:20+length])
    view=memoryview(source)[28+length:]
    def rows(i):
        item=doc["accessors"][i]
        buf=doc["bufferViews"][item["bufferView"]]
        start=buf.get("byteOffset",0)+item.get("byteOffset",0)
        code={5126:"fff",5123:"H",5125:"I"}[item["componentType"]]
        stop=start+struct.calcsize(code)*item["count"]
        return list(struct.iter_unpack("<"+code,view[start:stop]))
    out={"asset":{"version":"2.0"},"scene":0,"scenes":[{"nodes":[]}],"materials":[],
         "meshes":[],"nodes":[],"bufferViews":[],"accessors":[]}
    for name,color,metal,rough in palette:
        out["materials"].append({"name":name,"doubleSided":True,"pbrMetallicRoughness":{
            "baseColorFactor":linear(color)+[1.],"metallicFactor":metal,"roughnessFactor":rough}})
    raw=bytearray()
    def stream(data,index=False):
        at=len(raw)
        if index: raw.extend(struct.pack(f"<{len(data)}H",*data))
        else:
            for v in data:raw.extend(struct.pack("<fff",*v))
        out["bufferViews"].append({"buffer":0,"byteOffset":at,"byteLength":len(raw)-at,"target":34963 if index else 34962})
        raw.extend(b"\0"*(-len(raw)%4))
        item={"bufferView":len(out["bufferViews"])-1,"componentType":5123 if index else 5126,"count":len(data),"type":"SCALAR" if index else "VEC3"}
        if not index:item.update(min=[min(v) for v in zip(*data)],max=[max(v) for v in zip(*data)])
        out["accessors"].append(item)
        return len(out["accessors"])-1
    pieces=defaultdict(lambda:defaultdict(lambda:[[],[],[],[]]))
    pivots={"Body":(0,0,0)}
    for node in doc["nodes"]:
        name=node["name"].rsplit("_",1)[0].removeprefix("Break_")
        if name.startswith(("Disc","Needle","Steering","Lights","Stripes")) or (name=="Interior" and donor!=9): continue
        wheel=name.startswith("Wheel_")
        group=("Wheel_"+("0" if "_F" in name else "1")+name[-1]) if wheel else "Body"
        if wheel:
            pivots[group]=[x*s for x,s in zip(node["translation"],size)]
        for p in doc["meshes"][node["mesh"]]["primitives"]:
            src=doc["materials"][p["material"]]
            tag=src["name"].split("_")[0]
            m={"Paint":0,"Glass":1,"Headlight":2,"Tail":3}.get(tag,4)
            if name=="Body" and tag in ("SatinMetal","HotCeramic","Chrome"):continue
            if name=="Interior" and tag not in ("Cabin","PianoBlack","Paint"): continue
            if name in ("Hood","Deck") and tag=="CF":continue
            base=src["pbrMetallicRoughness"]["baseColorFactor"][:3]
            if tag in ("Tyre","Grille","CF"):base=linear("141718")
            elif tag in ("Rim","Chrome","SatinMetal"):base=linear("878787" if tag!="Rim" else "545353")
            elif tag=="Enamel":base=linear("afa794")
            pos,norm,color,tri=pieces[group][m]
            geom=rows(p["attributes"]["POSITION"])
            normal=rows(p["attributes"]["NORMAL"])
            indices=rows(p["indices"])
            # Cluster interior details and wheel accessories. Keep adjacent
            # painted panel boundaries verbatim for a watertight silhouette.
            lookup={}; ids=[]
            density=(31 if tag in ("Grille","CF","Tyre","Rim") else 55) if m==4 else 2000
            for v,n in zip(geom,normal):
                key=tuple(round(x*density) for x in v)+tuple(round(x*1.35) for x in n)
                if key not in lookup:
                    lookup[key]=len(pos)
                    xyz=tuple(x*y for x,y in zip(v,size))
                    pos.append(xyz);norm.append(n)
                    if m==4:color.append(base)
                    elif m==0:
                        g=min(1.,.51+max(0.,xyz[1]-.12)*.72)
                        color.append((g,g,g))
                ids.append(lookup[key])
            for i in range(0,len(indices),3):
                a,b,c=(ids[j[0]] for j in indices[i:i+3])
                if a!=b and b!=c and a!=c:tri.extend([a,b,c])
    count=0
    for group,materials in pieces.items():
        name="Fleet_"+label+"_"+group
        out["scenes"][0]["nodes"].append(len(out["nodes"]))
        out["nodes"].append({"name":name,"mesh":len(out["meshes"]),"translation":pivots[group]})
        prim=[]
        for m,(pos,norm,color,tri) in materials.items():
            if not tri:continue
            attrs={"POSITION":stream(pos),"NORMAL":stream(norm)}
            if color:attrs["COLOR_0"]=stream(color)
            prim.append({"attributes":attrs,"indices":stream(tri,True),"material":m})
            count+=len(tri)//3
        out["meshes"].append({"name":name,"primitives":prim})
    out["buffers"]=[{"byteLength":len(raw)}]
    meta=bytearray(json.dumps(out,separators=(",",":")).encode())
    meta.extend(b" "*(-len(meta)%4))
    glb=struct.pack("<4sIII4s",b"glTF",2,28+len(meta)+len(raw),len(meta),b"JSON")+meta+struct.pack("<I4s",len(raw),b"BIN\0")+raw
    (root/"traffic"/(label+".glb")).write_bytes(glb)
    print(label,count,"triangles")
if __name__=="__main__":
    emit(0,"Compact",(1.,1.02,.96))
    emit(1,"Saloon",(.96,1.,.865))
    emit(7,"Utility",(1.,1.055,1.05))
    emit(8,"Pickup",(1.,1.,.966))
    emit(9,"Roadster",(1.,1.,1.))
