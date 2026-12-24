from pathlib import Path
src=Path(__file__).parent.parent/'Source'
o=src.parent/'graphics_upgrade/original'
def edit(file,ls,original=True):
 p=src/file
 s=((o/file) if original else p).read_text('utf-8-sig')
 for a,b in ls:
  if a not in s:print('no match',file,a[:80])
  s=s.replace(a,b)
 p.write_text(s,'utf8')
edit('code/tour.gd',[
('f.get_buffer(count*12).to_vector3_array()', 'vectors(f,count,TYPE_PACKED_VECTOR3_ARRAY,12)'),
('f.get_buffer(count*8).to_vector2_array()', 'vectors(f,count,TYPE_PACKED_VECTOR2_ARRAY,8)'),
('static func kit(','''static func vectors(f:FileAccess,count:int,type:int,stride:int):
	var hdr=PackedInt32Array([type,count]).to_byte_array()
	hdr.append_array(f.get_buffer(count*stride))
	return bytes_to_var(hdr)

static func kit('''),
('"detail":"cliff_n.jpg"','"detail":"cliff_n.jpg","occlusion":"cliff_arm.jpg"')],False)
edit('5.tres',[],False) if False else (src/'data/5.tres').write_text((o/'5.tres').read_text('utf8').replace('ff5224','c5c6c7'),'utf8')
edit('code/drive.gd',[
('for m in visual.get_children():','''var kit=preload("res://code/tour.gd").kit("coupe") if spec.name=="Astra" else {}
	for m in visual.get_children():
		var id=String(m.name).get_slice("_",0)
		if kit.has(id):m.mesh=kit[id]'''),
('mat.cull_mode=BaseMaterial3D.CULL_DISABLED','''if title.begins_with("Paint"):
				mat=preload("res://code/tour.gd").get_material("Paint").duplicate()
				mat.set_shader_parameter("lacquer",Color(cfg.color))
				mat.set_shader_parameter("finish",int(cfg.finish))
				m.set_surface_override_material(j,mat)
				continue
			mat.cull_mode=BaseMaterial3D.CULL_DISABLED'''),
('''			if title.begins_with("Paint"):
				mat.albedo_color=Color(cfg.color)
				mat.metallic=[.24,.04,.72][int(cfg.finish)]
				mat.roughness=[.205,.845,.29][int(cfg.finish)]
				mat.clearcoat_enabled=cfg.finish!=1
''',''),
('mat.metallic=.54\n				mat.roughness=.16','mat.metallic=.48\n				mat.roughness=.124')])
edit('code/damage.gd',[
('var mat:StandardMaterial3D=replacements[j]\n			mat.vertex_color_use_as_albedo=total>0.', '''var mat=replacements[j]
			if mat is StandardMaterial3D:
				mat.vertex_color_use_as_albedo=total>0. or mat.vertex_color_is_srgb'''),
('colors[j]=Color(tint,tint,tint,1.)','''var original=arrays[Mesh.ARRAY_COLOR]
			colors[j]=Color(tint,tint,tint,1.)*(original[j] if original!=null else Color.WHITE)''')])
edit('code/main.gd',[('var colors=["ff5224"','var colors=["c5c6c7","ff5224"'),
('var path=ProjectSettings.globalize_path("res://../shot"+token_for_preview()+".png")','''var base=OS.get_executable_path().get_base_dir() if OS.has_feature("template") else ProjectSettings.globalize_path("res://..")
		var path=base.path_join("shot"+String(token_for_preview()).get_file()+".png")''')])
edit('code/lens.gd',[('2.48+speed*.76','1.91+speed*.79'),('6.49+car.spec.length*.352+speed*1.19','6.68+car.spec.length*.352+speed*1.02'),('61.+speed*19.','47.+speed*22.'),('lerpf(61.,49.','lerpf(47.,49.'),('clock*.25','clock*.25+.56'),('new_fov=53.','new_fov=49.')])
edit('code/roads.gd',[
('"jump":6680','"jump":6680,"headland":610,"bourg":2798,"mill":8100,"central":305,"palm":36'),
('"Трамплин"]','"Трамплин","Морской обрыв","Бельрив","Старая мельница","Главная улица","Пальмовый бульвар"]'),
('var rail=bridge(i)','var rail=(i>=387 and i<705 and u>0) or bridge(i)')])
edit('code/day.gd',[
('sky.shader=preload("res://code/sky.gdshader")','sky=preload("res://code/tour.gd").shader("sky",{"summer":"summer.hdr","marine":"marine.hdr","honey":"honey.hdr"})'),
('Sky.RADIANCE_SIZE_256','Sky.RADIANCE_SIZE_256'),
('Environment.TONE_MAPPER_FILMIC','Environment.TONE_MAPPER_ACES'),
('env.tonemap_white=4.5','env.tonemap_white=5.\n	env.tonemap_exposure=1.05'),
('fog_sky_affect=.23','fog_sky_affect=.11'),
('fog_aerial_perspective=.43','fog_aerial_perspective=.24'),
('saturation=1.13','saturation=.94'),('contrast=1.055','contrast=1.036'),
('sun.shadow_blur=1.23','sun.shadow_blur=1.32\n	sun.light_angular_distance=.68'),
('1.55\n	sun.directional','1.07\n	sun.directional'),
('env.glow_intensity=.46','env.glow_intensity=.29\n		env.glow_bloom=.038'),
('env.ssao_radius=1.12','env.ssao_radius=1.28'),
('env.ssao_intensity=1.7','env.ssao_intensity=2.37'),
('var a=(hour-6)*PI/12','''var a=(hour-6)*PI/12
	var seaward=smoothstep(1470.,1650.,car.xyz.x)*smoothstep(70.,270.,-car.xyz.z)*smoothstep(-1430.,-1180.,car.xyz.z)
	cl=maxf(cl,seaward*.38)
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		env.ssr_enabled=quality and wet>.12
		env.ssr_max_steps=60
		env.ssr_depth_tolerance=.25'''),
('(.26+d*1.86)*(1.-cl*.75)','(.098+d*3.1)*(1.-cl*.923)'),
('Color(1,.958,.844)','Color(1,.924,.835)'),('Color(1,.49,.22)','Color(1,.658,.398)'),
('Color(.43,.53,.83).lerp(Color(.8,.878,1),d)','Color(.49,.61,.92).lerp(Color(.76,.842,.965).lerp(Color(.84,.898,.974),cl),d)'),
('env.ambient_light_energy=.51+d*.37','env.ambient_light_energy=.114+d*(.48+.172*cl)'),
('env.fog_density=w[2]','''env.fog_density=maxf(w[2]*1.36,.00109+.00208*cl+seaward*.00125)
	for k in ["sign","glass","bulb","walk"]:
		if preload("res://code/tour.gd").materials.has(k):
			var mat=preload("res://code/tour.gd").materials[k]
			mat.set_shader_parameter("night",1.-d)
			mat.set_shader_parameter("wet",wet)'''),
('env.fog_light_energy=.33+.83*d','env.fog_light_energy=.12+1.02*d'),
('drop.size=Vector3(.016,.53,.016)','drop.size=Vector3(.008,.37,.008)'),
('Color(.65,.81,1,.45)','Color(.71,.81,.9,.26)')])
edit('code/world.gd',[
('var r\n','const Tour=preload("res://code/tour.gd")\nvar r\n'),
('view.msaa_3d=Viewport.MSAA_2X if high else Viewport.MSAA_DISABLED','''view.msaa_3d=Viewport.MSAA_DISABLED
	view.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA if high else Viewport.SCREEN_SPACE_AA_DISABLED'''),
('''asphalt.shader=preload("res://code/road.gdshader")
	earth.shader=preload("res://code/earth.gdshader")''','''asphalt=Tour.shader("road",{"paving":"road.jpg","chips":"aggregate.jpg","relief":"road_n.jpg","fine":"aggregate_n.jpg","arm":"aggregate_arm.jpg","gravel":"dust.jpg","cobble":"pavers.jpg","cobble_n":"pavers_n.jpg","faults":"faults.png","patina":"patina.png"})
	earth=Tour.shader("earth",{"field_map":"scrub.jpg","det":"scrub_n.jpg","dust":"dust.jpg","dirt_n":"dust_n.jpg","cliff":"cliff.jpg","rock_n":"cliff_n.jpg","noise_map":"patina.png"})'''),
('load_props()\n	if not dummy:', '''if not dummy:
		meshes.merge(Tour.kit("flora"),true)
		meshes.merge(Tour.kit("avenue"),true)
	load_props()
	if not dummy:'''),
('water.mesh.size=Vector2(17000,17000)','water.mesh.size=Vector2(13400,13400)'),
('''water.material_override=ShaderMaterial.new()
		water.material_override.shader=preload("res://code/sea.gdshader")''','''water.material_override=Tour.shader("sea",{"tide":"patina.png","coast":"surf.png"})'''),
('for i in 15:', 'for i in 7:'),
('''var a=FileAccess.get_file_as_bytes("res://data/dress.bin").to_float32_array()''','''scatter("res://data/dress.bin",assets)
	for key in ["verges","blocks"]:
		var prefix=Tour.BASE+key
		if FileAccess.file_exists(prefix+".json"):
			scatter(prefix+".bin",JSON.parse_string(FileAccess.get_file_as_string(prefix+".json")))
	if not dummy:dress(Vector2i(100,100),self)
func scatter(path:String,kinds:Array):
	var a=FileAccess.get_file_as_bytes(path).to_float32_array()'''),
('var key=assets[int(a[i])]','var key=kinds[int(a[i])]'),
('if key=="Lamp"','if key in ["Lamp","Lantern"]'),
('if dummy:continue','if dummy or not meshes.has(key):continue'),
('if not dummy:dress(Vector2i(100,100),self)\nfunc dress','func dress'),
('\n	func dress(', '\nfunc dress('),
('m.visibility_range_end=1150 if cell.x!=100 else 4900','''m.visibility_range_end=670 if cell.x!=100 else 3900
		if key.begins_with("Block"):m.visibility_range_end=530
		if key in ["Pine","Oak","Palm","Bloom","Olive","Cypress"]:m.visibility_range_end=525'''),
('if m.visibility_range_end<500 or cell.x==100:m.cast_shadow=0','''if key in ["Grass","Wheat","Poppy"]:m.visibility_range_end=149
		if key=="Shrub":m.visibility_range_end=226
		if key in ["Grass","Poppy","Wheat","Marker","Drain"] or cell.x==100:m.cast_shadow=0'''),
('earth.set_shader_parameter("wet",wet)','''asphalt.set_shader_parameter("car_pos",p)
	asphalt.set_shader_parameter("car_dir",get_parent().car.forward)
	earth.set_shader_parameter("wet",wet)'''),
('var normals=PackedVector3Array()','var normals=PackedVector3Array()\n		var tangent=PackedFloat32Array()'),
('normals.append(Vector3.UP)','''var dir=r.points[mini(r.ends[i],i+1)]-r.points[maxi(r.first[i],i-1)]
				normals.append(r.sides[i].cross(dir).normalized())
				var ax=r.sides[i].normalized()
				tangent.append_array(PackedFloat32Array([ax.x,ax.y,ax.z,1.]))'''),
('colors.append(Color(smoothstep(7,16,r.junction(i)),0,0))','''var village=smoothstep(2779.,2784.,i)*smoothstep(-2863.,-2858.,-i)
				var town=1. if i<103 or (i>287 and i<350) or village>.0 or (i>8073 and i<8157) else 0.
				colors.append(Color(smoothstep(7,16,r.junction(i)),village,town))'''),
('a[Mesh.ARRAY_NORMAL]=normals','a[Mesh.ARRAY_NORMAL]=normals\n		a[Mesh.ARRAY_TANGENT]=tangent'),
('var colors=PackedColorArray()\n	var n=int','var norms=PackedVector3Array()\n	var n=int'),
('''			var tone=Color(.23,.36,.07)''','''			var ix=(zz+1024)*2049+xx+1024
			var dx=r.land[ix-1]-r.land[ix+1] if abs(xx)<1024 else 0.
			var dz=r.land[ix-2049]-r.land[ix+2049] if abs(zz)<1024 else 0.
			norms.append(Vector3(dx,4.,dz).normalized())
			var tone=Color(.23,.36,.07)'''),
('colors.append(colors[ix])','norms.append(norms[ix])'),
('\n	a[Mesh.ARRAY_COLOR]=colors','\n	a[Mesh.ARRAY_NORMAL]=norms')
])
p=src/'code/world.gd';s=p.read_text()
p.write_text(s[:s.index('			var tone=')]+s[s.index('			if x*z>0:'):])
edit('project.godot',[('shadow/size=2048','shadow/size=4096'),('msaa_3d=1','msaa_3d=0')])
