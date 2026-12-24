"""MCP readback. Extract the structural upper envelope, excluding detachable trim."""
import bpy, json, pathlib
base = pathlib.Path(ROOT)
rows = []
for idx in range(10):
    obj = bpy.data.objects[f'Body_{idx}']
    # object coordinates omit the offsets used to lay out the fleet in Blender
    half = max(v.co.y for v in obj.data.vertices)
    verts = []
    for part in ('Body','Coachwork','Glass','Break_Hood','Break_Deck'):
        shell = bpy.data.objects.get(f'{part}_{idx}')
        if shell:
            verts.extend((v.co.y,v.co.z) for v in shell.data.vertices)
    heights = []
    for k in range(13):
        y = .95 * half * (1-k/6)
        heights.append(round(max(h for s,h in verts if abs(s-y)<.075),4))
    rows.append(heights)
    print(idx,round(half,3), heights)
assert len(rows)==10 and min(map(min,rows))>.3
(base/'data'/'body_sections.json').write_text(json.dumps(rows,indent=1)+'\n')
