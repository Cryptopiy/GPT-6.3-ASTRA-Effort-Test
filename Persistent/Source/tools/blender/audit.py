"""Read-only check in Blender. Use studio.py audit.py, with master open."""
from pathlib import Path
import bpy
root_path=Path(bpy.data.filepath).resolve().parent/'assets'/'imported'
inventory=sorted((source.parent.name,source.stem) for source in root_path.glob('*/*.glb'))
expected={'cars':10,'traffic':6,'settlements':43,'props':20,'nature':22}
assert len(inventory)==sum(expected.values())
for category,total in expected.items():
    assert len([name for folder,name in inventory if folder==category])==total
mesh_count=0
for folder,ident in inventory:
    group=bpy.data.collections[ident]
    parent=bpy.data.objects[ident]
    assert parent.name in group.objects
    pieces=[part for part in group.objects if part.type=='MESH']
    assert pieces, ident
    for part in pieces:
        assert part.parent==parent, part.name
        assert len(part.data.uv_layers)>0 and len(part.data.materials)>0 and len(part.data.polygons)>0,part.name
    mesh_count+=len(pieces)
print("MCP AUDIT",len(inventory),"root collections",mesh_count,"meshes",len(bpy.data.objects),"scene objects",expected)
