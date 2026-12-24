extends Node3D
const Fleet=preload("res://fleet.gd")
var land=preload("res://land.gd").new()
var cam=Camera3D.new()
var sun=DirectionalLight3D.new()
var env=Environment.new()
var ui=preload("res://hud.gd").new()
var console=LineEdit.new()
var car
var index=0
var pos=Vector2.ZERO
var vel=Vector2.ZERO
var angle=0.
var steer=0.
var speed=0.
var rpm=0.
var gear=1
var view=0
var menu=0
var hour=16.
var weather=0
var density=.65
var assists={"abs":true,"tc":true,"esp":true,"steer":true}
var bots=[]
var road=[]
var message=""
var timer=0.
var paint=""
var best=0
var score=0.
var sound=AudioStreamPlayer.new()
var phase=0.
var debug=false
var show_speed=true
var test=OS.get_cmdline_user_args().has("test")
var tick=0
var last_gate=-1
var rain=CPUParticles3D.new()
var profile
var engine=0
var tires=0
var brakes=0
var ratio=1.
var finish=0
var mph=false
var surface="ASPHALT"
var roll=0.
var pitch=0.
var flight=preload("res://flight.gd").new()
var lift=0.
var vz=0.
var slide=0.
var takeoff=Vector2.ZERO
var records={"drift":0.,"jump":0.,"zone":0.,"race":0.,"lap":0.}
var clock_running=false
var quality=true
var look=0.
var destination=-1.
var destination_id=0
var dust=CPUParticles3D.new()
var headlights=SpotLight3D.new()
var race=""
var elapsed=0.
var checkpoint=0
var zone_time=-1.
var district=-1
var photo=false
var orbit=0.
var altitude=.39
var zoom=6.
var initialized=false
var demo=OS.get_cmdline_user_args().has("graphics-capture") or OS.get_cmdline_user_args().has("snap") or OS.get_cmdline_user_args().has("gallery") or OS.get_cmdline_user_args().has("bench")
var camber=1.5
var pressure=2.2
var aero_setting=1.
var fields=["camber","pressure","aero_setting","manual","spring_scale","damping","antiroll","locking","bias","quality","clock_running","index","paint","density","best","pos","angle","weather","hour","engine","tires","brakes","finish","ratio","assists","mph","records"]
var trail=preload("res://trail.gd").new()
var nav=preload("res://navigator.gd").new()
var chassis=preload("res://chassis.gd").new()
var manual=false
var spring_scale=1.
var damping=.55
var locking=.45
var antiroll=1.
var bias=.61
var damage=0.
var hit_delay=0.
var paint_state=-1.
var impact=0.
var rewinding=false
var history=[]
var rival
var rival_s=0.
var rival_v=0.
var rival_elapsed=0.
var drift_zone=0.
var in_drift=false
var exhaust=0.
var harmonic=0.
var whistle=0.
var last_sound=0.
var audio_rng=RandomNumberGenerator.new()
var wreck=preload("res://wreck.gd").new()
func hit(amount,direction=Vector2.ZERO):
 if amount<2 or hit_delay>0 or damage>=1.:return
 hit_delay=.65
 damage=minf(1.,damage+amount*.004+maxf(0.,amount-20.)*.009+maxf(0.,amount-60.)*.012)
 wreck.strike(self,amount,direction.normalized())
 if wreck.ruined:
  view=0
  vel=Vector2.ZERO
  speed=0
  rpm=0
  dust.emitting=false
  chassis.throttle=0.
  timer=0.
 impact=minf(1.,amount*.062)
func change_gear(step):
 if not manual:return
 var was=gear
 gear=clampi(gear+step,1,6)
 if gear!=was:chassis.shift=.16
func record():
 var traffic_frame=[]
 for b in bots:traffic_frame.append([b[0].visible,b[1],b[2],b[3],b[4],b[0].transform])
 history.append([pos,angle,vel,gear,damage,lift,vz,takeoff,elapsed,checkpoint,race,rival_s,rival_v,rival_elapsed,zone_time,score,traffic_frame,wreck.dents,hit_delay,view,flight.snapshot()])
 if history.size()>240:history.pop_front()
func rewind():
 if history.is_empty():return
 var state=history.pop_back()
 pos=state[0]
 angle=state[1]
 vel=state[2]
 gear=state[3]
 damage=state[4]
 hit_delay=state[18]
 view=state[19]
 wreck.restore(self,state[17],damage>=1.)
 lift=state[5]
 vz=state[6]
 takeoff=state[7]
 elapsed=state[8]
 checkpoint=state[9]
 race=state[10]
 rival_s=state[11]
 rival_v=state[12]
 rival_elapsed=state[13]
 zone_time=state[14]
 score=state[15]
 for i in bots.size():
  var b=bots[i]
  var snap=state[16][i]
  b[0].visible=snap[0]
  b[0].transform=snap[5]
  for j in range(1,5):b[j]=snap[j]
 speed=vel.length()*3.6
 road=land.near(pos)
 chassis.reset()
 flight.restore(state[20])
 opponent(0.)
 pose()
 land.stream(pos)
 follow(1.)
func opponent(dt):
 if not rival:return
 rival.visible=race!="" and rival_elapsed==0
 if not rival.visible:return
 var length=land.routes[0].get_baked_length()
 var s=fposmod(rival_s,length)
 var p=land.sample(0,s)
 var f=(land.sample(0,fposmod(s+2,length))-p).normalized()
 var target=50.*[1.,.82,.9][weather]
 for lookahead in [20,55,100,155]:
  var a=land.sample(0,fposmod(s+lookahead,length))
  var b=land.sample(0,fposmod(s+lookahead+17,length))
  if f.dot((b-a).normalized())<.982:target=minf(target,sqrt(170+14*maxf(0,lookahead-22)))
 var line=p+f.orthogonal()*2.25
 for b in bots:
  if b[0].visible and b[1]==0 and b[2]>s and b[2]<s+28 and b[3]<0:line=p
 rival_v=move_toward(rival_v,target,dt*(7.9 if target>rival_v else 12.8))
 rival_s+=rival_v*dt
 rival.position=land.xyz(line,.204)
 rival.rotation=Vector3(atan(land.height(line+f)-land.height(line)),-f.angle()-PI/2,0)
 for part in rival.get_children():
  if part.is_in_group("wheel"):part.rotation.x-=rival_v*dt/.34
 if rival_s>=(2500. if race=="SPRINT" else length+310):
  rival_elapsed=elapsed
  notify("RIVAL FINISHED    %.2f s"%elapsed)
 if dt>0 and abs((pos-line).dot(f))<4.25 and abs((pos-line).dot(f.orthogonal()))<1.85 and lift<.8:
  var push=1. if (pos-line).dot(f.orthogonal())>0 else -1.
  pos+=f.orthogonal()*push*.26
  hit(abs(vel.dot(f)-rival_v),line-pos)
  if not wreck.ruined:vel=vel*.86+f*rival_v*.14
func synth(stream):
 var horn=down(KEY_H)>0 and not console.visible
 var cylinders=[6,4,4,8,6,10,4,6,8,4][index]
 var load_factor=chassis.throttle if not (menu or photo) else 0.
 var rate=TAU*maxf(rpm,870.)/1323000.
 var wind=clampf(speed/325,0,1)
 var noise_level=.024*slide+.012*wind+.012*float(surface!="ASPHALT")*minf(speed/40,1)
 var length=stream.get_frames_available()
 var buffer=PackedVector2Array()
 buffer.resize(length)
 for i in length:
  phase=fposmod(phase+rate,TAU*2)
  var fire=phase*cylinders*.5
  var pulse=sin(fire)+.43*sin(fire*2+.32*sin(phase))+.18*sin(3*fire)+.12*sin(phase)
  exhaust+=.33*(pulse-exhaust)
  var n=audio_rng.randf_range(-1.,1.)
  last_sound=last_sound*.92+n*.08
  whistle=fposmod(whistle+.31+wind*.055,TAU)
  harmonic=fposmod(harmonic+.12,TAU)
  var value=exhaust*(.034+load_factor*.047)+n*noise_level+last_sound*(.076*wind+impact*.66+chassis.shift*.37)
  value+=sin(whistle)*slide*.023
  if horn:value+=(sin(harmonic)+sin(harmonic*1.25))*.09
  if rewinding:value*=.24
  if wreck.ruined:value=last_sound*impact*.77
  value+=impact*impact*(n*.21+sin(harmonic*.5)*.14+sin(whistle*2.7)*.047)
  buffer[i]=Vector2.ONE*clampf(value,-.85,.85)
 stream.push_buffer(buffer)
func setup_effects():
 dust.amount=95
 dust.lifetime=.68
 dust.direction=Vector3.UP
 dust.spread=73
 dust.gravity=Vector3(0,-1,0)
 dust.initial_velocity_min=1.2
 dust.initial_velocity_max=3.1
 dust.mesh=SphereMesh.new()
 dust.mesh.radial_segments=6
 dust.mesh.rings=3
 dust.mesh.radius=.28
 dust.mesh.height=.42
 var powder=Fleet.mat("d6b895")
 powder.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 powder.albedo_color.a=.32
 dust.mesh.material=powder
 dust.emitting=false
 add_child(dust)
 headlights.spot_range=88
 headlights.spot_angle=32
 headlights.light_energy=3.2
 headlights.position=Vector3(0,.71,-2.65)
 headlights.rotation.x=-.085
func course(lap):
 teleport(0,310)
 rival_s=314.
 rival_elapsed=0.
 rival_v=0.
 race="LAP" if lap else "SPRINT"
 elapsed=0
 checkpoint=500
 notify("PASS THROUGH THE STRIPED GATES")
func activities(dt):
 var s=road[4]
 var zone=land.region(pos)
 if zone!=district:
  district=zone
  if tick>3:notify(land.regions[zone])
 var drifting=road[2]==0 and s>=15500 and s<=17300 and road[3]<7
 if drifting:
  if not in_drift:
   drift_zone=0.
   notify("ALTO PINO   /   DRIFT ZONE")
  if slide>.19 and speed>32:drift_zone+=slide*speed*dt
 elif in_drift and drift_zone>0:
  records["zone_drift"]=maxf(records.get("zone_drift",0.),drift_zone)
  notify("ZONE   %d pts    PB   %d"%[drift_zone,records.zone_drift])
  save()
 in_drift=drifting
 if race!="":elapsed+=dt
 if zone_time>=0:zone_time+=dt
 if road[2]==0 and road[3]<6:
  if s>=500 and s<507 and zone_time<0:zone_time=0.
  if s>=1500 and s<1510 and zone_time>5:
   var avg=3600./zone_time
   records.zone=maxf(records.zone,avg)
   notify("ZONE    %d KM/H    /    PB %d"%[avg,records.zone])
   zone_time=-1
  if race!="" and abs(s-checkpoint)<6:
   if (race=="SPRINT" and checkpoint==2500) or (race=="LAP" and checkpoint==310):
    var k="race" if race=="SPRINT" else "lap"
    if records[k]==0 or records[k]>elapsed:records[k]=elapsed
    notify("%s    %s   %.2f s     /     PB   %.2f s"%[race,"P1" if rival_elapsed==0 else "P2",elapsed,records[k]])
    race=""
    save()
   else:
    checkpoint+=500
    if checkpoint>25900:checkpoint=310
 if land.ocean(pos) and road[3]>6.3:
  reset()
  notify("BACK ON ROAD")
 if road[2]==0 and ((s>770 and s<1320) or (s>17400 and s<17600)) and road[3]>5.12 and road[3]<8. and lift<1.:
  var edge=(pos-road[0]).normalized()
  var outward=vel.dot(edge)
  if outward>0.:
   pos=road[0]+edge*5.11
   hit(outward,edge)
   if not wreck.ruined:vel-=edge*outward*1.28
 if road[3]>4.4 and lift<.5:
  var cell=Vector2i((pos/24).floor())
  for x in range(-1,2):
   for y in range(-1,2):
    for item in land.obstacles.get(cell+Vector2i(x,y),[]):
     var delta=land.separate(pos,item)
     if delta.length_squared()<pow(item[1]+.97,2):
      var normal=delta.normalized() if delta.length_squared()>.00001 else -vel.normalized()
      pos+=normal*(item[1]+1.-delta.length())
      if vel.dot(normal)<0:
       hit(-vel.dot(normal),-normal)
       vel=vel.bounce(normal)*.26
const bindings={KEY_W:"accelerate",KEY_S:"brake",KEY_A:"left",KEY_D:"right",KEY_SPACE:"handbrake",KEY_H:"horn",KEY_Q:"look_left",KEY_E:"look_right"}
func _ready():
 get_tree().auto_accept_quit=false
 for key in bindings:
  var action=bindings[key]
  InputMap.add_action(action)
  var button=InputEventKey.new()
  button.physical_keycode=key
  InputMap.action_add_event(action,button)
 setup_effects()
 add_child(land)
 add_child(wreck)
 add_child(trail)
 add_child(nav)
 nav.setup(land)
 add_child(sun)
 sun.shadow_enabled=true
 sun.directional_shadow_max_distance=74
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
 var world=WorldEnvironment.new()
 env.background_mode=Environment.BG_SKY
 env.sky=Sky.new()
 var sky=ShaderMaterial.new()
 sky.shader=preload("res://sierra_sky.gdshader")
 sky.set_shader_parameter("grain",land.base_mat.get_shader_parameter("grain"))
 env.sky.sky_material=sky
 env.sky.radiance_size=Sky.RADIANCE_SIZE_64
 env.sky.process_mode=Sky.PROCESS_MODE_QUALITY
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("c6dcff")
 env.fog_enabled=true
 env.fog_sky_affect=.27
 env.ssao_enabled=true
 env.ssao_radius=1.6
 env.ssao_intensity=3.0
 env.glow_enabled=true
 env.glow_intensity=.38
 env.tonemap_exposure=1.06
 env.adjustment_enabled=true
 env.adjustment_saturation=.85
 env.adjustment_contrast=1.06
 env.fog_density=.001
 env.fog_light_color=Color("ffd8b0")
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 world.environment=env
 add_child(world)
 add_child(cam)
 cam.far=960
 cam.add_child(rain)
 rain.position=Vector3(0,8,-8)
 rain.amount=1300
 rain.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
 rain.emission_box_extents=Vector3(12,4,12)
 rain.gravity=Vector3(0,-50,0)
 rain.mesh=BoxMesh.new()
 rain.mesh.size=Vector3(.005,.31,.005)
 rain.mesh.material=Fleet.mat("bad8ef")
 var cfg=ConfigFile.new()
 var restored=not (test or demo) and cfg.load("user://drive.cfg")==OK
 if restored:
  for field in fields:
   if cfg.has_section_key("save",field):set(field,cfg.get_value("save",field))
  assists.merge({"steer":true})
 select(index)
 if not restored or not cfg.has_section_key("save","pos"):teleport(0,310)
 else:
  road=land.near(pos)
  pose()
 initialized=true
 for i in 32:
  var kind=i%7
  var node=Fleet.build([1,2,7,8][kind]) if kind<4 else load("res://assets/imported/"+["van","lorry","shuttle"][kind-4]+".glb").instantiate()
  if DisplayServer.get_name()!="headless":Fleet.proxy(node,kind)
  node.set_meta("length",[1.9,2.45,2.42,2.74,2.68,3.85,4.5][kind])
  add_child(node)
  bots.append([node,0,0.,1,0.])
  node.hide()
 rival=Fleet.build(4,"37dfc0")
 add_child(rival)
 rival.hide()
 var canvas=CanvasLayer.new()
 add_child(canvas)
 canvas.add_child(ui)
 ui.game=self
 ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 canvas.add_child(console)
 console.position=Vector2(48,390)
 console.size=Vector2(1180,42)
 console.placeholder_text="help"
 console.hide()
 console.text_submitted.connect(command)
 sound.stream=AudioStreamGenerator.new()
 sound.stream.mix_rate=22050
 sound.stream.buffer_length=.22
 add_child(sound)
 if DisplayServer.get_name()!="headless":sound.play()
 if OS.get_cmdline_user_args().has("graphics-capture"):preload("res://graphics_capture.gd").run(self)
 if OS.get_cmdline_user_args().has("bench"):preload("res://benchmark.gd").run.call_deferred(self)
 lighting()
 follow(1.)
func save():
 if test or demo or not initialized:return
 var cfg=ConfigFile.new()
 for k in fields:cfg.set_value("save",k,get(k))
 cfg.save("user://drive.cfg")
func select(i):
 if car:
  car.remove_child(headlights)
  car.queue_free()
 if index!=i:
  paint=""
  damage=0.
  hit_delay=0.
 index=i
 profile=load("res://profiles/car%d.tres"%i)
 car=Fleet.build(i,paint,finish)
 paint_state=-1.
 chassis.bind(car)
 wreck.bind(self)
 gear=1
 history.clear()
 car.add_child(headlights)
 add_child(car)
 vel=Vector2.ZERO
 speed=0
 pose()
 land.stream(pos)
 save()
func pose():
 if car.has_meta("paint_shader") and paint_state!=damage+weather*2.:
  var material=car.get_meta("paint_shader")
  material.set_shader_parameter("damage",damage)
  material.set_shader_parameter("wet",float(weather==1))
  paint_state=damage+weather*2.
 car.position=land.xyz(pos,lift+chassis.heave+(.212+road[2]*.023 if road and road[3]<5.6 else .045))
 if wreck.ruined:car.position.y-=.065
 car.rotation=Vector3(0,-angle-PI/2,0)
 var f=Vector2.from_angle(angle)
 if flight.active or flight.ramp:
  if flight.active:car.position.y=flight.y
  car.rotate_object_local(Vector3.RIGHT,flight.tilt.x)
  car.rotate_object_local(Vector3.BACK,flight.tilt.y)
  return
 car.position.y+=1.28*abs(sin(flight.tilt.x))+.78*abs(sin(flight.tilt.y))
 car.rotate_object_local(Vector3.RIGHT,flight.tilt.x+pitch+atan((land.height(pos+f)-land.height(pos-f))*.5))
 car.rotate_object_local(Vector3.BACK,atan((land.height(pos-f.orthogonal())-land.height(pos+f.orthogonal()))*.5)+roll+flight.tilt.y)
func teleport(id,s=240.): 
 history.clear()
 chassis.reset()
 flight=preload("res://flight.gd").new()
 gear=1
 roll=0.
 pitch=0.
 damage=0.
 hit_delay=0.
 wreck.restore(self,Vector4.ZERO,false)
 if rival:rival.hide()
 lift=0
 vz=0
 race=""
 zone_time=-1
 pos=land.sample(id,s)
 angle=(land.sample(id,s+3)-pos).angle()
 pos-=Vector2.from_angle(angle).orthogonal()*2.6
 vel=Vector2.ZERO
 speed=0
 road=land.near(pos)
 pose()
 land.stream(pos)
 follow(1.)
func reset(): 
 history.clear()
 chassis.reset()
 flight=preload("res://flight.gd").new()
 gear=1
 roll=0.
 pitch=0.
 damage=0.
 hit_delay=0.
 wreck.restore(self,Vector4.ZERO,false)
 if rival:rival.hide()
 lift=0
 vz=0
 race=""
 zone_time=-1
 pos=road[0]
 angle=road[1].angle()
 vel=Vector2.ZERO
 speed=0
 pose()
 land.stream(pos)
 follow(1.)
func lighting():
 sun.shadow_enabled=quality
 env.ssao_enabled=quality
 env.ssr_enabled=quality and weather==1
 env.ssr_max_steps=48
 if RenderingServer.get_current_rendering_method()!="gl_compatibility":get_viewport().screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA if quality else Viewport.SCREEN_SPACE_AA_DISABLED
 if land.detail!=quality:
  land.quality_mode(quality)
  land.stream(pos)
 cam.far=840 if quality else 365
 get_viewport().scaling_3d_scale=1. if quality else .64
 if not quality:env.fog_density=.003

 var light=maxf(.05,sin((hour-6)*PI/12))
 land.water.set_shader_parameter("daylight",(light+.14)*[1.,.72,.66][weather])
 if land.street_material:land.street_material.set_shader_parameter("night",1.-smoothstep(.12,.48,light))
 land.pavement.set_shader_parameter("wet",float(weather==1))
 env.sky.sky_material.set_shader_parameter("light_level",light)
 env.sky.sky_material.set_shader_parameter("overcast",[.0,.84,.67][weather])
 sun.rotation_degrees=Vector3(-42*light,-20+hour*8,0)
 sun.light_energy=light*2.42*[1.,.21,.36][weather]
 sun.light_color=Color("ffac67").lerp(Color("fff0d9"),light)
 env.ambient_light_energy=.14+light*[.41,.7,.66][weather]
 env.background_energy_multiplier=.15+light*.9
 env.fog_density=[.003,.006,.007][weather] if quality else [.003,.004,.006][weather]
 env.fog_light_color=Color("ecdcc5").lerp(Color("acbecc"),minf(1.,weather*.87))*(.18+light*.82)
 dust.mesh.material.albedo_color=Color("b4cee755") if weather==1 else Color("d6b89555")
 rain.emitting=weather==1
 headlights.visible=(light<.42 or weather!=0) and wreck.dents.x<.39 and not wreck.ruined
func notify(t):
 message=str(t)
 timer=4
func command(t):
 console.hide()
 console.clear()
 var a=t.strip_edges().to_lower().split(" ",false)
 if not a:return
 var b=a[1] if a.size()>1 else ""
 match a[0]:
  "crash":
   var f=Vector2.from_angle(angle)
   var sides={"front":f,"rear":-f,"left":f.orthogonal(),"right":-f.orthogonal()}
   if sides.has(b) and a.size()==3 and a[2].is_valid_float():
    record()
    hit_delay=0.
    hit(clampf(a[2].to_float(),0.,350.)/3.6,sides[b])
    pose()
   else:notify("crash  front|rear|left|right  km/h")
  "cars":
   var names=[]
   for d in Fleet.DATA:names.append(d[0])
   notify("   /   ".join(names))
  "car":
   for i in 10:
    if b==str(i+1) or (b!="" and Fleet.DATA[i][0].to_lower().begins_with(b)):select(i);break
  "reset","respawn":reset()
  "weather":weather=maxi(0,["clear","rain","fog"].find(b));lighting()
  "time":hour=wrapf(float(b),0,24);lighting()
  "tp":
   match b:
    "coast","tower":teleport(0,310)
    "bridge":teleport(0,925)
    "jump":teleport(0,2020)
    "highlands","tunnel":teleport(0,17100)
    "desert":teleport(4,1850)
    "valley":teleport(2,1870)
    _:teleport(clampi(int(b),0,6))
  "traffic":density=clampf(float(b),0,1);save()
  "speed":show_speed=not show_speed
  "fps":debug=not debug
  "assist":
   if assists.has(b) and a.size()==3:assists[b]=a[2]=="on"
  "paint":
   if Color.html_is_valid(b):paint=b;select(index)
  _:notify("cars  /  car 1–10  /  tp 0–6  /  time  /  weather clear|rain|fog  /  traffic  /  fps  /  speed  /  assist abs|esp|tc on|off  /  paint hex  /  reset")
func _input(e):
 if e is InputEventMouseButton and menu==3 and e.pressed:
  var point=(e.position-Vector2(640,378))/.136
  var distance=INF
  for id in land.routes.size():
   var offset=land.routes[id].get_closest_offset(Vector3(point.x,0,point.y))
   var delta=land.sample(id,offset).distance_to(point)
   if delta<distance:
    distance=delta
    destination=offset
    destination_id=id
  nav.route(land,pos,land.sample(destination_id,destination))
  menu=0
  return
 if photo and e is InputEventMouseButton and e.pressed:
  if e.button_index==MOUSE_BUTTON_WHEEL_UP:cam.fov=maxf(22,cam.fov-4)
  if e.button_index==MOUSE_BUTTON_WHEEL_DOWN:cam.fov=minf(99,cam.fov+4)
  return
 if not e is InputEventKey or not e.pressed or e.echo:return
 var key=e.physical_keycode
 if key==KEY_QUOTELEFT or (console.visible and key==KEY_ESCAPE):
  console.visible=not console.visible
  if console.visible:console.grab_focus()
  get_viewport().set_input_as_handled()
  return
 if console.visible:return
 match key:
  KEY_TAB,KEY_F1:menu=0 if menu==1 else 1
  KEY_F2:menu=0 if menu==2 else 2
  KEY_M:menu=0 if menu==3 else 3
  KEY_ESCAPE:menu=0
  KEY_R:reset()
  KEY_9:
   if menu==4:pressure=wrapf(pressure+.1,1.7,2.9)
   elif menu==1:select(8);menu=0
  KEY_8:
   if menu==4:camber=wrapf(camber+.5,0.,4.5)
   elif menu==1:select(7);menu=0
  KEY_7:
   if menu==4:aero_setting=wrapf(aero_setting+.1,.7,1.5)
   elif menu==1:select(6);menu=0
  KEY_F10:menu=0 if menu==4 else 4
  KEY_F11:manual=not manual;notify("MANUAL" if manual else "AUTOMATIC")
  KEY_SHIFT:change_gear(1)
  KEY_CTRL:change_gear(-1)
  KEY_BRACKETLEFT:spring_scale=wrapf(spring_scale+.1,.7,1.6)
  KEY_BRACKETRIGHT:damping=wrapf(damping+.1,.35,1.15)
  KEY_BACKSLASH:antiroll=wrapf(antiroll+.25,0.,2.25)
  KEY_COMMA:locking=wrapf(locking+.1,.05,1.05)
  KEY_PERIOD:bias=wrapf(bias+.03,.46,.79)
  KEY_C:
   if not wreck.ruined:view=(view+1)%4
  KEY_U:engine=(engine+1)%4
  KEY_I:tires=(tires+1)%4
  KEY_O:brakes=(brakes+1)%4
  KEY_B:finish=(finish+1)%3;select(index)
  KEY_Y:ratio=1. if ratio>1.06 else ratio+.04
  KEY_N:mph=not mph
  KEY_J:menu=0;course(false)
  KEY_L:menu=0;course(true)
  KEY_K:assists.steer=not assists.steer
  KEY_F6:menu=0;photo=not photo;look=0.
  KEY_F7:
   if photo:get_viewport().get_texture().get_image().save_png("user://Sierra_%d.png"%Time.get_unix_time_from_system())
  KEY_F3:
   var target=(land.region(pos)+1)%4
   teleport(0,[310,17700,3890,10900][target])
   if target==2:teleport(4,1850)
   if target==3:teleport(2,1870)
   menu=0
  KEY_F4:quality=not quality;lighting()
  KEY_F5:clock_running=not clock_running
  KEY_F12:teleport(0,15440);menu=0
  KEY_F8:
   teleport(0,2020)
   pos=land.sample(0,2020)
   angle=(land.sample(0,2210)-pos).angle()
   pose()
   follow(1.)
   menu=0
  KEY_F9:teleport(0,17050);menu=0
  KEY_T:hour=fmod(hour+3,24);lighting()
  KEY_G:weather=(weather+1)%3;lighting()
  KEY_F:debug=not debug
  KEY_P:paint=["ff4122","14e6bf","e6b0ff","ffe145","eeeeee"].pick_random();select(index)
  KEY_MINUS,KEY_EQUAL:density=clampf(density+(.1 if key==KEY_EQUAL else -.1),0,1);save()
  KEY_Z,KEY_X,KEY_V:
   var k={KEY_Z:"abs",KEY_X:"tc",KEY_V:"esp"}[key]
   assists[k]=not assists[k]
  _:
   if key>=KEY_0 and key<=KEY_9:
    if menu==1:select((key-KEY_0+9)%10);menu=0
    elif menu==2 and key<=KEY_6:teleport(key-KEY_0);menu=0
func down(k):
 return Input.get_action_strength(bindings[k]) if bindings.has(k) else float(Input.is_physical_key_pressed(k))
func drive(dt:float,gas:float,turn:float,hand:bool):
 if flight.active:
  flight.step(self,dt,gas,turn)
  return
 var previous_pos=pos
 if wreck.ruined:return
 var f=Vector2.from_angle(angle)
 var v=vel.dot(f)
 var lateral=vel.dot(f.orthogonal())
 var surface_grip=1.
 surface="ASPHALT"
 if road[3]>5.55:
  surface=["SAND","GRAVEL","SAND","GRASS"][land.region(pos)]
  surface_grip=profile.offroad*(.87 if surface=="SAND" else 1.)
 elif road[2]>=4:
  surface="GRAVEL" if road[2]==5 else "DIRT"
  surface_grip=.5+.52*profile.offroad
 elif road[2]==0 and road[4]>770 and road[4]<1320:surface="CONCRETE"
 var grip=profile.grip*surface_grip*[1.,.77,.94][weather]*(1+tires*.075+profile.aero*aero_setting*v*v/7500)
 grip*=1.-.22*pow(pressure-(1.9 if road[3]>5.5 or road[2]>=4 else 2.2),2)
 grip*=1.-.009*pow(camber-(2.4 if absf(turn)>.27 else 1.5),2)
 steer=move_toward(steer,turn,dt*(3.7 if assists.steer else 7.))
 var braking=gas*v<0
 var base=profile.power_kw*38/profile.mass*(1+engine*.105)
 var limit=profile.top*(1+engine*.036)*ratio
 chassis.contacts(self,dt,f,v,grip)
 chassis.shift=maxf(0.,chassis.shift-dt)
 chassis.throttle=absf(gas)
 impact=maxf(0.,impact-dt*3.4)
 hit_delay=maxf(0.,hit_delay-dt)
 var traction=chassis.traction
 var torque=1.-damage*.48
 if manual:
  torque*=clampf(.45+absf(v)*3.6/(limit*profile.gearing[gear-1])*1.4,.44,1.) if gear>1 else 1.
  if abs(v)*3.6>limit*profile.gearing[gear-1]*1.035:torque=0.
 if chassis.shift>0:torque*=.42
 var spin=maxf(0.,base-traction)*abs(gas)
 var accel=minf(base*torque,traction)
 if not assists.tc and spin>0:accel*=.83
 if braking:accel=profile.braking*chassis.brake_capacity*(1+brakes*.09)*(1. if assists.abs else .72)
 var drag=base*pow(abs(v)*3.6/limit,2)*(1.+(aero_setting-1.)*.195)+(.58 if gas==0 else .08)+(.0038 if road[3]>6 else 0.)*v*v
 var slope=(land.height(pos+f)-land.height(pos-f))*.5
 var old=v
 if flight.ramp:slope=sin(.21)*flight.axis.dot(f)
 v=move_toward(v,0,drag*dt)+gas*accel*dt
 if abs(v)>1:v-=slope*9.81*dt
 if hand:v=move_toward(v,0,8*dt)
 v=maxf(v,-13)
 var yaw=profile.lock/(1+abs(v)*(.031 if assists.steer else .017))
 var target_yaw=steer*sign(v)*minf(abs(v)*.19,yaw)*(1.53 if hand else 1.)*(.91 if profile.drive=="FWD" else 1.)
 target_yaw*=clampf(grip*1.26,.6,1.06)*(1.-chassis.front_fraction*locking*.075)
 chassis.yaw_rate=lerpf(chassis.yaw_rate,target_yaw,minf(1.,dt*(13.+antiroll*3)))
 angle+=chassis.yaw_rate*dt
 var rear=profile.drive=="RWD" and not assists.tc and gas>0
 var corner=(3. if hand else (19. if assists.esp else 12.))*(.76 if rear else 1.)
 vel=f*v+f.orthogonal()*move_toward(lateral,0,dt*grip*corner)
 chassis.longitudinal=clampf((v-old)/dt,-18.,16.)
 pos=(pos+vel*dt).clamp(Vector2.ONE*-1999,Vector2.ONE*1999)
 road=land.near(pos)
 flight.ground(self,previous_pos,dt,gas)
 speed=vel.length()*3.6
 if not manual:
  var prev_gear=gear
  while gear<6 and speed>limit*profile.gearing[gear-1]:gear+=1
  while gear>1 and speed<limit*profile.gearing[gear-2]*.83:gear-=1
  if gear!=prev_gear:chassis.shift=.085
 rpm=clampf(950+speed/limit*6100/profile.gearing[gear-1]+(0 if assists.tc else spin*190),950,7400)
 if abs(lateral)>3 and speed>40:score+=abs(lateral)*dt
 elif score>3:
  records.drift=maxf(records.drift,score)
  notify("DRIFT   +%d"%score)
  score=0
 if car.has_meta("lamp"):car.get_meta("lamp").emission_energy_multiplier=4. if braking or hand else .74
 chassis.rotate_wheels(self,dt,v,spin*(.25 if assists.tc else 1.),hand)
 dust.emitting=lift<.1 and speed>22 and (weather==1 or road[3]>5.55 or road[2]>=4 or hand or abs(lateral)>4)
 dust.global_position=car.position+car.global_basis.z*1.7+Vector3.UP*.28
 slide=clampf(abs(lateral)*.08,0,1)
func traffic(dt):
 var length=land.routes[road[2]].get_baked_length()
 for i in bots.size():
  var b=bots[i]
  var node=b[0]
  if i>=density*32*(.72 if hour>21 or hour<6 or road[2]>=4 else 1.):node.hide();continue
  if not node.visible or node.position.distance_to(car.position)>510:
   b[1]=road[2]
   b[2]=road[4]+(1 if i%2 else -1)*(42+i*14)
   if i%5==4:
    for seg in land.grid.get(Vector2i((pos/64).floor()),[]):
     if seg[2]!=road[2]:
      b[1]=seg[2]
      b[2]=seg[3]+(110 if i%2 else -110)
      break
   length=land.routes[b[1]].get_baked_length()
   b[3]=1 if i%4<2 else -1
   b[4]=13.
   if b[1]==0:b[2]=fposmod(b[2],length)
   if b[2]<4 or b[2]>length-4:node.hide();continue
   node.show()
  var p=land.sample(b[1],b[2])
  var f=(land.sample(b[1],b[2]+2)-p).normalized()*b[3]
  p-=f.orthogonal()*2.55
  var gap=pos-p
  var blocked=false
  var limit=(11. if b[1]>=4 else 16.)+i%9
  if i%7>=4:limit*=.8
  var ahead=land.sample(b[1],clampf(b[2]+b[3]*32,0,land.routes[b[1]].get_baked_length()))
  if abs((ahead-p).normalized().dot(f))<.965:limit*=.61
  if b[1]!=0 and land.at_crossing(p+f*10,b[1]):
   limit=minf(limit,6.)
   for crossing in bots:
    if crossing[0].visible and crossing[1]<b[1] and crossing[0].position.distance_squared_to(land.xyz(p+f*10))<256:limit=0.
  if node.position.distance_squared_to(car.position)<6500:
   for wheel in node.get_children():
    if wheel.is_in_group("wheel"):wheel.rotation.x-=dt*b[4]/wheel.position.y
  if gap.dot(f)>0 and gap.dot(f)<32 and abs(gap.dot(f.orthogonal()))<2:
   limit=minf(limit,maxf(0.,vel.dot(f)+(gap.dot(f)-11.)*.75))
  for other in bots:
   if other[0].visible and other[1]==b[1] and other[3]==b[3] and (other[2]-b[2])*b[3]>0 and (other[2]-b[2])*b[3]<24:
    limit=minf(limit,maxf(0.,other[4]+((other[2]-b[2])*b[3]-15)*.9))
    blocked=true
  if node.has_meta("lamp"):
   node.get_meta("lamp").emission_energy_multiplier=3. if blocked or limit<b[4]-1 else .64
  b[4]=move_toward(b[4],limit,dt*8)
  var previous=floori(b[2]/8)
  b[2]+=b[3]*dt*b[4]
  var segment=floori(b[2]/8)
  var at=b[1]*100000+segment*8
  if previous!=segment and nav.turns.has(at) and (i+segment)%4==1 and gap.length()>32:
   var next=nav.turns[at]
   b[1]=floori(next/100000.)
   b[3]=1 if i%2==0 else -1
   b[2]=clampf(next%100000+b[3]*8.,3.,land.routes[b[1]].get_baked_length()-4.)
   b[4]=minf(7.,b[4])
  node.position=land.xyz(p,.211+b[1]*.023)
  node.rotation.y=lerp_angle(node.rotation.y,-f.angle()-PI/2,minf(1.,dt*9.))
  node.rotation.x=atan(land.height(p+f)-land.height(p))
  if abs(gap.dot(f))<node.get_meta("length")+Fleet.DATA[index][7]*.5 and abs(gap.dot(f.orthogonal()))<1.92 and lift<1.5:
   hit(maxf(0.,-(vel-f*b[4]).dot(gap.normalized())),-gap)
   if wreck.ruined:return
   var normal=gap.normalized()
   var relative=(vel-f*b[4]).dot(normal)
   if relative<0:vel-=normal*relative*.73
   vel*=.91
   b[4]=0
   if absf(gap.dot(f.orthogonal()))>1.05:
    pos=p+f.orthogonal()*signf(gap.dot(f.orthogonal()))*2.04+f*gap.dot(f)
   else:
    pos=p+f*signf(gap.dot(f)+.0001)*(node.get_meta("length")+Fleet.DATA[index][7]*.5+.12)+f.orthogonal()*gap.dot(f.orthogonal())
   notify("CONTACT")
  if b[1]==0:b[2]=wrapf(b[2],.1,land.routes[0].get_baked_length()-2.1)
  elif b[2]<2 or b[2]>land.routes[b[1]].get_baked_length()-3:node.hide()
func follow(dt):
 var f=-car.global_basis.z
 if view==0:f=Vector3(cos(angle),0,sin(angle))
 var h=Fleet.DATA[index][9]
 var target=car.position-f*[8.6+speed*.007,-1.5,-2.85,-.12][view]+Vector3.UP*[3.15,h*.78+.32,.81,h*.875][view]
 if wreck.ruined:target=car.position-f*5.1+car.global_basis.x*3.45+Vector3.UP*2.58
 if view==3:target-=car.global_basis.x*.34
 if view==0:
  look=lerpf(look,0. if flight.active else (down(KEY_E)-down(KEY_Q))*1.42,minf(dt*8,1.))
  target=car.position+(target-car.position).rotated(Vector3.UP,-look)
  target.y=maxf(target.y,land.height(Vector2(target.x,target.z))+1.15)
  if road[3]>3. or absf(look)>.5:
   var start=car.position+Vector3.UP*1.2
   var cell=Vector2i((pos/24).floor())
   for x in range(-1,2):
    for y in range(-1,2):
     for item in land.obstacles.get(cell+Vector2i(x,y),[]):
      if item[0].distance_squared_to(pos)>225:continue
      for j in range(2,11):
       var sample_pos=start.lerp(target,j*.1)
       if land.separate(Vector2(sample_pos.x,sample_pos.z),item).length()<item[1]+.26:
        target=start.lerp(target,(j-1)*.1)
        break
 cam.position=cam.position.lerp(target,minf(1,dt*(10 if view==0 else 90)))
 cam.look_at(car.position+f.rotated(Vector3.UP,-look if view==0 else 0.)*15+Vector3.UP*1.02)
 if wreck.ruined:cam.look_at(car.position+Vector3.UP*.6)
 if view==3:cam.rotate_object_local(Vector3.RIGHT,-.09)
 cam.fov=(52 if view==0 else 66)+speed*.067
 cam.h_offset=impact*.075*sin(tick*2.4)
func _physics_process(dt):
 if photo:
  orbit+=(down(KEY_D)-down(KEY_A))*dt*1.6
  zoom=clampf(zoom+(down(KEY_S)-down(KEY_W))*dt*4,3,18)
  altitude=clampf(altitude+dt*(down(KEY_E)-down(KEY_Q))*.66,.055,1.5)
  cam.position=car.position+Vector3(sin(orbit)*zoom,zoom*altitude,cos(orbit)*zoom)
  cam.look_at(car.position+Vector3.UP*.7)
  return
 if menu or console.visible:return
 rewinding=down(KEY_BACKSPACE)>0
 if rewinding:
  rewind()
  return
 wreck.advance(self,dt)
 if wreck.ruined:
  vel=Vector2.ZERO
  speed=0
  impact=move_toward(impact,0.,dt*3)
  pose()
  follow(dt)
  return
 tick+=1
 if tick%5==0 and not test:record()
 if clock_running and tick%45==0:
  hour=fposmod(hour+.018,24.)
  lighting()
 if destination>=0 and tick%12==0:nav.route(land,pos,land.sample(destination_id,destination))
 if destination>=0 and pos.distance_to(land.sample(destination_id,destination))<17:
  destination=-1
  nav.clear_route()
  notify("WAYPOINT REACHED")
 road=land.near(pos)
 var gas=clampf(down(KEY_W)+down(KEY_UP)-down(KEY_S)-down(KEY_DOWN)+Input.get_joy_axis(0,JOY_AXIS_TRIGGER_RIGHT)-Input.get_joy_axis(0,JOY_AXIS_TRIGGER_LEFT),-1,1)
 var turn=clampf(down(KEY_D)+down(KEY_RIGHT)-down(KEY_A)-down(KEY_LEFT)+Input.get_joy_axis(0,JOY_AXIS_LEFT_X),-1,1)
 if test:
  if tick==1: density=0
  gas=1
  turn=clampf(wrapf(road[1].angle()-angle,-PI,PI)*4,-1,1)
  if tick%180==0:print("Drive ",tick," ",speed," ",road[3])
  if tick%360==0:select((index+1)%10)
 drive(dt,gas,turn,down(KEY_SPACE)>0 or Input.is_joy_button_pressed(0,JOY_BUTTON_A))
 activities(dt)
 opponent(dt)
 pose()
 land.stream(pos)
 if tick%5==0 and quality:trail.update_marks(self,not flight.active and speed>29 and (down(KEY_SPACE) or slide>.26))
 if tick%900==0:save()
 if not wreck.ruined and tick%3==1:traffic(dt*3.)
 follow(dt)
 if test and tick<=360 and speed>=100 and not has_meta("first"):
  set_meta("first",tick)
  print("100 km/h at ",tick/90.0)
 var gate=int(road[4]/500)+100*road[2]
 if int(road[4])%500<9 and road[3]<6 and gate%100>0 and gate!=last_gate and speed>5:
  last_gate=gate
  best=maxi(best,int(speed))
  if timer<=0:notify("RADAR    %d km/h     •     PB  %d"%[speed,best])
  save()
func _process(dt):
 if OS.get_cmdline_user_args().has("gallery"):
  var frame=Engine.get_process_frames()
  if frame>=3 and frame%3==0:
   var n=int(frame/3)-1
   get_viewport().get_texture().get_image().save_png("user://view%d.png"%n)
   print("VIEW ",n," fps=",Engine.get_frames_per_second()," calls=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
   match n:
    0:menu=1
    1:menu=0;view=3;follow(1.)
    2:view=0;select(5);teleport(0,940)
    3:select(7);teleport(0,17200)
    4:select(6);teleport(0,3100)
    5:weather=1;hour=19;lighting();teleport(0,550)
    6:menu=3
    7:shutdown()
 timer-=dt
 ui.queue_redraw()
 var stream=sound.get_stream_playback() if sound.playing else null
 if stream:synth(stream)
 if OS.get_cmdline_user_args().has("snap") and Engine.get_process_frames()==5:
  get_viewport().get_texture().get_image().save_png("user://shot.png")
  shutdown()
func _exit_tree():
 sound.stop()
 save()
 Fleet.proxies.clear()
 Fleet.models.clear()
var closing=false
func _notification(what):
 if what==NOTIFICATION_WM_CLOSE_REQUEST:shutdown()
func shutdown():
 if closing:return
 closing=true
 set_process(false)
 set_physics_process(false)
 sound.stop()
 sound.stream=null
 await get_tree().create_timer(.34).timeout
 get_tree().quit()
