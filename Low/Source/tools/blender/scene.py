import bpy,sys,json
from pathlib import Path
root=Path(__file__).resolve().parents[2]
master=root/'Opus55ForzaUltracodeEffort.blend'
action,args=json.loads(sys.argv[-1])
if action=='init':
    if master.exists() or master.is_symlink(): raise FileExistsError(master)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(master),check_existing=True)
if bpy.data.filepath!=str(master): raise RuntimeError('Unexpected Blender file')
if action=='sierra':
    script=Path(__file__).with_name('art.py')
    exec(compile(script.read_text(),str(script),'exec'))
if action=='mesh':
    verts,faces=args['vertices'],args['faces']
    if not verts or not faces or any(len(v)!=3 for v in verts) or any(len(f)<3 or min(f)<0 or max(f)>=len(verts) for f in faces):
        raise ValueError('Invalid geometry')
    mesh=bpy.data.meshes.new(args['name'])
    mesh.from_pydata(verts,[],faces)
    if mesh.validate(): raise ValueError('Invalid mesh')
    obj=bpy.data.objects.new(args['name'],mesh)
    bpy.context.scene.collection.objects.link(obj)
    if 'FINISHED' not in bpy.ops.wm.save_as_mainfile(filepath=str(master)): raise RuntimeError('Save failed')
if action=='export':
    if not bpy.data.objects: raise ValueError('Scene is empty')
    if 'FINISHED' not in bpy.ops.export_scene.gltf(filepath=str(root/'Sierra.glb'),export_format='GLB'):raise RuntimeError('Export failed')
print('RESULT='+json.dumps(dict(file=bpy.data.filepath,version=bpy.app.version_string,scene=bpy.context.scene.name,objects=[o.name for o in bpy.context.scene.objects])))
