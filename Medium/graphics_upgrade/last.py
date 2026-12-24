from pathlib import Path
def edit(path,*pairs):
 p=Path(path)
 a=p.read_text()
 for old,new in pairs:
  assert old in a,old
  a=a.replace(old,new)
 p.write_text(a)
p=Path("Source/scripts/art.gd")
s=p.read_text()
a=s.index('    mat.vertex_color_use_as_albedo=false')
b=s.index('   elif idx>=0:',a)
s=s[:a]+'''    mesh.surface_set_material(k,material("canopy",{"leaf":texture("sprig"),"pine":n=="Pine"}))
'''+s[b:]
p.write_text(s)
edit("Source/scripts/art.gd",("beam(cable,prev,here,.027,.027)","beam(cable,prev,here,.048,.048)"),('var label=Label3D.new()', '''var panel=MeshInstance3D.new()
     panel.mesh=BoxMesh.new()
     panel.mesh.size=Vector3(3.88,.8,.166)
     panel.material_override=standard(["224742","432021","453729","583431"][kind])
     panel.position=base-side*.58+up*3.54
     panel.rotation.y=yaw
     panel.visibility_range_end=144
     w.add_child(panel)
     var label=Label3D.new()'''),('label.position=base-side*.66','label.position=base-side*.685'),('label.pixel_size=.009','label.pixel_size=.011'),('   if i%5==1 and kind!=3 and i%6!=3 and i%13!=2:', '   if i%5==1 and kind!=3 and i%6!=3 and i%13!=2:'),('   if kind==3 or i%7==0:', '''   if i%4==0 and kind!=3 and i%6!=0 and i%13!=2:
    w.add_prop("Local"+str((i/4+signum)%3),a+side*9.1+up*.16,1.02,yaw-1.6)
   if kind==3 or i%7==0:'''),('var p=a.lerp(b,rng.randf())+x*rng.randf_range(5.96,9.3)','var p=a.lerp(b,rng.randf())+x*rng.randf_range(5.73,9.3)'),('if coast and s>0 and i%2==0 and abs(i-38)>5:', '''if coast and s<0 and i%2==0:
     for j in 3:
      var q=a+x*(11.+j*3.6)
      q.y=w.ground(q)
      if q.y>1.:w.add_prop("Heath",q,1.45+j*.45,i+j)
    if coast and s>0 and i%2==0 and abs(i-38)>5:'''),('w.add_prop("Bluff",p,rng.randf_range(4.5,7.6),rng.randf()*6.)','''w.add_prop("Bluff",p,rng.randf_range(4.5,7.6),rng.randf()*6.)
     for j in 3:
      var q=a+x*(12.5+j*1.41)
      q.y=w.ground(q)+1.4+j*1.13
      w.add_prop("Heath",q,3.+j*.64,i+j)'''),('rust=standard("ffa27a"','rust=standard("ca9972"'))
edit("Source/scripts/main.gd",('environment.fog_light_energy=.52','environment.fog_light_energy=.45'),('environment.tonemap_exposure=1.045','environment.tonemap_exposure=1.07'),('daylight*2.62*cloud','daylight*2.72*cloud'),('Color("ffe5c4")','Color("ffdab0")'),('-.18-daylight*.52','-.18-daylight*.43'),('environment.adjustment_saturation=.98','environment.adjustment_saturation=1.06'))
edit("Source/scripts/paving.gdshader",('float patch','float patch'),('road*(1.-wet*.51)','road*(1.-wet*.63)'),('n.x*.084,1.,n.y*.084','n.x*.084*(1.-pool*wet*.91),1.,n.y*.084*(1.-pool*wet*.91)'),('ROUGHNESS=mix(.83-.2*patches,.32-.276*pool','ROUGHNESS=mix(.83-.2*patches,.43-.401*pool'))
edit('Source/scripts/landscape.gdshader',('vec3(.57,.84,1.31)','vec3(.78,1.05,1.48)'),('ALBEDO=mix(grass*col,cliff,m)','ALBEDO=mix(grass*col,cliff,m)') if False else ('NORMAL=normalize(NORMAL+vec3(perturb,.0)*(.2+m))','NORMAL=normalize(NORMAL+vec3(perturb,.0)*(.2+m*1.56))'))
edit('Source/scripts/shop.gdshader',('ALBEDO=COLOR.rgb*(.43+.4*g.r)','ALBEDO=COLOR.rgb*(.26+.2*g.r)'),('METALLIC=.46','METALLIC=.62'))
edit('Source/scripts/world.gd',(' var key=Vector3i(floori(p.x/256)',''' var key=Vector3i(floori(p.x/256)'''),('   obj.visibility_range_end=115','   obj.visibility_range_end=136'))
edit('graphics_upgrade/capture.gd',('"shore":29','"shore":36'))
