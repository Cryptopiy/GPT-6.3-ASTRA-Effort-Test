extends Node3D
var world=preload("res://scripts/world.gd").new()
var car=preload("res://scripts/drive.gd").new()
var traffic=preload("res://scripts/traffic.gd").new()
var camera=Camera3D.new()
var sun=DirectionalLight3D.new()
var environment=Environment.new()
var hud=preload("res://scripts/hud.gd").new()
var cars=[]
var selected=0
var builds={}
var mode=""
var choice=0
var cam=0
var orbit=0.
var pitch=.23
var zoom=6.5
var lens=46.
var focus=Vector3.ZERO
var blur=false
var lightning=0.
var cloud_timer=7.
var elapsed=0.
var hour=15.5
var weather=0
var climates=["clear","cloudy","rain","fog","storm"]
var locations=["coast","valley","alpine","canyon","bridge","sprint","jump","race","rally","trail","farmrun"]
var paints=["ff5226","26c6c1","f8bd36","faf5ea","25324e","b471ee","b52247","6097fa"]
var tone=0
var fps=false
var mph=false
var speed_visible=true
var hidden=false
var notice=""
var timer=0.
var console=LineEdit.new()
var night=false
var wet=false
var qa=OS.get_cmdline_user_args()
var snaps=0
var clock=0.
var best={}
var journey=preload("res://scripts/journey.gd").new()
var activity
var sound
var rain=CPUParticles3D.new()
var cam_yaw=0.
var cabin
var lens_effect=MeshInstance3D.new()
var trail=preload("res://scripts/trail.gd").new()
var grade=0
const PRESETS=["FULL","LIGHT","ECO"]
var last_cam=0
var blend_time=0.
var old_transform=Transform3D.IDENTITY
var waypoint=null
var dust=CPUParticles3D.new()
var menu_items=["Location","Car","Time","Weather","Traffic","ABS","TCS","STM","Auto","Steer","Telemetry","Units","Reset car"]
func _ready():
 get_tree().auto_accept_quit=false
 for i in 10:cars.append(load("res://data/car%d.tres"%i))
 for a in {"rewind":[KEY_Z],"gas":[KEY_W,KEY_UP],"stop":[KEY_S,KEY_DOWN],"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],"hand":[KEY_SPACE],"horn":[KEY_H]}:
  var keys={"rewind":[KEY_Z],"gas":[KEY_W,KEY_UP],"stop":[KEY_S,KEY_DOWN],"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],"hand":[KEY_SPACE],"horn":[KEY_H]}
  InputMap.add_action(a)
  for k in keys[a]:
   var e=InputEventKey.new()
   e.physical_keycode=k
   InputMap.action_add_event(a,e)
  var joy=InputEventJoypadButton.new()
  joy.button_index={"rewind":9,"gas":0,"stop":1,"left":13,"right":14,"hand":2,"horn":3}[a]
  InputMap.action_add_event(a,joy)
 add_child(world)
 world.build()
 add_child(car)
 car.world=world
 car.change(cars[0])
 car.reset(0,0)
 add_child(traffic)
 traffic.setup(world,car)
 add_child(camera)
 add_child(trail)
 lens_effect.mesh=QuadMesh.new()
 lens_effect.mesh.size=Vector2(2,2)
 lens_effect.material_override=ShaderMaterial.new()
 lens_effect.material_override.shader=load("res://scripts/lens.gdshader")
 lens_effect.position.z=-.2
 lens_effect.material_override.render_priority=-120
 lens_effect.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 lens_effect.extra_cull_margin=10000
 lens_effect.visible=false
 camera.add_child(lens_effect)
 cabin=load("res://assets/imported/Cabin.glb").instantiate()
 camera.add_child(cabin)
 for obj in cabin.get_children():obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 car.add_child(dust)
 dust.amount=85
 dust.position=Vector3(0,.14,1.52)
 dust.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
 dust.emission_box_extents=Vector3(.86,.04,.13)
 dust.lifetime=.78
 dust.direction=Vector3(0,.5,1)
 dust.gravity=Vector3(0,.65,0)
 dust.initial_velocity_min=1.2
 dust.initial_velocity_max=3.4
 dust.mesh=SphereMesh.new()
 dust.mesh.radial_segments=6
 dust.mesh.rings=3
 dust.mesh.material=StandardMaterial3D.new()
 dust.mesh.material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 dust.mesh.material.vertex_color_use_as_albedo=true
 dust.color_ramp=Gradient.new()
 dust.color_ramp.colors=PackedColorArray([Color(1,1,1,.33),Color(1,1,1,0)])
 dust.emitting=false
 add_child(sun)
 var we=WorldEnvironment.new()
 we.environment=environment
 add_child(we)
 environment.background_mode=Environment.BG_SKY
 environment.sky=Sky.new()
 environment.sky.radiance_size=Sky.RADIANCE_SIZE_128
 environment.sky.sky_material=ShaderMaterial.new()
 environment.sky.sky_material.shader=load("res://scripts/clouds.gdshader")
 environment.sky.sky_material.set_shader_parameter("clear_map",load("res://art/kloofendal_48d_partly_cloudy_puresky.hdr"))
 environment.sky.sky_material.set_shader_parameter("mist_map",load("res://art/overcast_soil_puresky.hdr"))
 environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 environment.fog_enabled=true
 environment.fog_sky_affect=.055
 environment.fog_light_energy=.45
 environment.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 environment.tonemap_exposure=1.07
 environment.tonemap_white=4.
 environment.ssao_enabled=true
 environment.ssao_radius=1.85
 environment.ssao_intensity=3.
 environment.ssao_power=1.55
 environment.glow_enabled=true
 environment.glow_intensity=.28
 environment.glow_bloom=.035
 environment.adjustment_enabled=true
 environment.adjustment_saturation=1.06
 environment.adjustment_contrast=1.18
 sun.light_angular_distance=.85
 sun.shadow_enabled=true
 sun.directional_shadow_max_distance=100
 add_child(rain)
 rain.amount=950
 rain.lifetime=.56
 rain.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
 rain.emission_box_extents=Vector3(14,5,14)
 rain.direction=Vector3(.1,-1,0)
 rain.spread=3
 rain.initial_velocity_min=24
 rain.initial_velocity_max=28
 rain.mesh=BoxMesh.new()
 rain.mesh.size=Vector3(.012,.38,.012)
 rain.mesh.material=StandardMaterial3D.new()
 rain.mesh.material.albedo_color=Color(.76,.86,1,.46)
 rain.mesh.material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 var layer=CanvasLayer.new()
 add_child(layer)
 layer.add_child(hud)
 hud.g=self
 hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 layer.add_child(console)
 console.position=Vector2(50,106)
 console.size=Vector2(780,48)
 console.add_theme_font_size_override("font_size",22)
 console.placeholder_text="help"
 console.hide()
 console.text_submitted.connect(command)
 activity=preload("res://scripts/events.gd").new()
 add_child(activity)
 activity.setup(self)
 sound=preload("res://scripts/sound.gd").new()
 add_child(sound)
 if qa.is_empty():
  if "llvmpipe" in RenderingServer.get_video_adapter_name().to_lower():quality(false,true)
  restore()
 add_child(journey)
 journey.setup(self)
 for arg in qa:
  if arg in locations:teleport(locations.find(arg))
  if arg in climates:weather=climates.find(arg)
  if arg=="cockpit":cam=2
  if arg=="lens":mode="photo";blur=true;orbit=2.4
  if arg=="cabin":cam=2
  if arg=="cup":
   car.reset(0,4040)
   car.speed=20
   activity.tick(.01)
  if arg=="light":quality(false)
  if arg=="eco":quality(false,true)
  if arg=="airshot":
   teleport(6)
   for tick in 1200:
    car.step(1./120,1,0,false,false,false)
    if car.jump>19:break
   mode="photo"
   hidden=true
   orbit=1.16
   pitch=.21
   zoom=12.6
   lens=47
  if arg=="hillside":
   car.position=Vector3(476,188.11,-1372)
   car.yaw=0
   car.road=world.nearest(car.position)
   car.step(1./120,0,0,false,false,false)
  if arg=="dent":car.crash(99,-car.forward())
  if arg=="wreck":car.crash(230,-car.forward())
  if arg=="station":car.reset(0,25)
  if arg=="bridgeview":car.reset(0,393)
  if arg=="tunnel":car.reset(0,1488)
  if arg=="farm":car.reset(3,314)
  if arg=="port":car.reset(0,81)
  if arg=="testdrive":Input.action_press("gas")
  if arg=="gps":waypoint=world.point(0,1250);journey.plot(waypoint)
  if arg=="route":waypoint=world.point(0,1300);journey.plot(waypoint);mode="map"
  if arg=="records":mode="records"
  if arg=="demo":mode="demo"
  if arg=="night":hour=22
  if arg=="garage" or arg=="map":mode=arg
  if arg.is_valid_int():select_car(int(arg))
 cam_yaw=car.yaw
 world.stream(car.position)
 sky()
 view(1)
 print("READY ",world.roads.size()," routes ",world.chunks.size()," tiles ",car.position)
func select_car(i:int):
 journey.history.clear()
 builds[selected]=[car.paint,car.finish,car.tune.duplicate()]
 selected=posmod(i,10)
 car.change(cars[selected])
 car.repair()
 car.tune=[0,0,0,0]
 car.finish=0
 car.repaint(car.spec.color)
 if builds.has(selected):
  car.finish=builds[selected][1]
  car.repaint(builds[selected][0])
  car.tune=builds[selected][2].duplicate()
 car.configure()
 choice=selected
func teleport(i:int):
 current_place=locations[i]
 journey.clear()
 if i>=8:
  var event=activity.gates[i]
  car.reset(event.r,event.id-18)
 elif i==7:car.reset(0,4024)
 elif i==6:
  car.reset(6,34)
  car.position-=world.side(6,34)*2.46
  car.yaw=car.position.direction_to(world.ramp.position).signed_angle_to(Vector3.FORWARD,Vector3.DOWN)
 elif i==1:car.reset(3,333)
 else:car.reset(0,world.places[i])
 cam_yaw=car.yaw
 for u in traffic.units:u.car.visible=false
 if activity:activity.cancel()
 world.stream(car.position)
func sky():
 var daylight=clampf(sin((hour-6)*PI/12)*1.45,0,1)
 night=daylight<.32
 wet=weather in [2,4]
 var cloud=[1.,.49,.28,.46,.18][weather]
 environment.ssr_enabled=wet and grade==0

 var m=environment.sky.sky_material
 var haze=Color("172444").lerp(Color("ffe0b6").lerp(Color("c2d7ea").lerp(Color("acbecd"),1-cloud),daylight),daylight**.36)
 m.set_shader_parameter("zenith",Color("101730").lerp(Color("528ac4").lerp(Color("77859a"),1-cloud),daylight))
 m.set_shader_parameter("horizon",haze)
 m.set_shader_parameter("lightness",daylight)
 m.set_shader_parameter("overcast",1-cloud)
 sun.rotation=Vector3(-.18-daylight*.43,2.1+hour*.03,0)
 sun.light_color=Color("ff9651").lerp(Color("ffdab0").lerp(Color("d4e5f7"),1-cloud),daylight)
 sun.light_energy=daylight*2.72*cloud
 environment.ambient_light_color=Color("879bce").lerp(Color("d4e3ff"),daylight)
 environment.ambient_light_energy=.19+.135*daylight
 environment.fog_light_color=haze
 environment.fog_density=maxf(.003 if grade==2 else .00096,[.00185,.0046,.0051,.014,.009][weather])
 world.asphalt.set_shader_parameter("wet",1. if wet else 0.)
 rain.emitting=wet
func view(dt:float):
 var p=car.position
 cabin.visible=cam==2 and mode not in ["garage","photo"]
 dust.emitting=mode=="" and not car.airborne and absf(car.speed)>10 and (car.surface in ["GRAVEL","SAND","GRASS"] or car.slip>2)
 dust.color=Color("eac189") if car.surface in ["GRAVEL","SAND","GRASS"] else Color("d7e2e6")
 if waypoint!=null and p.distance_to(waypoint)<5:waypoint=null;msg("Destination reached")
 for part in car.model.get_children():
  if part.name.begins_with("Roof") or part.name.begins_with("Body") or part.name.begins_with("Lights") or part.name.begins_with("Interior"):part.visible=not part.get_meta("lost",false) and (cam!=2 or mode in ["garage","photo"])
 var f=car.forward()
 var speed=absf(car.speed)
 cam_yaw=lerp_angle(cam_yaw,car.yaw,minf(1,dt*7))
 var a=cam_yaw+orbit
 var dir=Vector3(-sin(a),0,-cos(a))
 camera.fov=48+speed*.155
 if mode in ["garage","photo"]:
  if mode=="photo":
   var v=Input.get_axis("left","right")*dir.cross(Vector3.UP)+Input.get_axis("stop","gas")*dir
   v.y=float(Input.is_physical_key_pressed(KEY_E))-float(Input.is_physical_key_pressed(KEY_Q))
   focus=(focus+v*dt*(22 if Input.is_key_pressed(KEY_SHIFT) else 6)).limit_length(90)
   p+=focus
   if Input.is_physical_key_pressed(KEY_X):lens=maxf(17,lens-33*dt)
   if Input.is_physical_key_pressed(KEY_V):lens=minf(96,lens+33*dt)
  if mode=="garage":a=car.yaw+2.32;dir=Vector3(-sin(a),0,-cos(a))
  var length=7.4 if mode=="garage" else zoom
  camera.position=p-dir*length*cos(pitch)+Vector3.UP*(.6+length*sin(pitch))
  camera.position.y=maxf(camera.position.y,world.ground(camera.position)+.32)
  camera.fov=lens if mode=="photo" else 46
  camera.look_at(p+Vector3.UP*.72+(dir.cross(Vector3.UP)*-1.26 if mode=="garage" else Vector3.ZERO))
 elif cam==0:
  camera.position=p-dir*(9.72+speed*.022)+Vector3.UP*(3.52+speed*.004-car.rotation.x*4)
  camera.position.y=maxf(camera.position.y,world.ground(camera.position)+.7)
  for j in range(7,0,-1):
   var eye=p+Vector3.UP*1.25
   var q=eye.lerp(camera.position,j/7.)
   for o in world.obstacles.get(world.cell(q),[]):
    if o.z>1 and absf(q.y-o.w)<7 and Vector2(q.x-o.x,q.z-o.y).length()<o.z+1.4:
     camera.position=eye.lerp(q,.72)
     break
  camera.position.y+=sin(elapsed*67)*(.004*speed/55.+car.impact*.043)
  for i in range(1,8):
   var check=camera.position.lerp(p+Vector3.UP, i*.125)
   if world.ground(check)>check.y-.24:
    camera.position.y+=(world.ground(check)-check.y+.38)/(1.-i*.125)
  var target=p+dir*6+Vector3.UP*(.29+car.rotation.x*4)
  if car.road[2]>world.width(car.road[0])+1.3:
   target=p+Vector3.UP*.8+(p+Vector3.UP*.8-camera.position)*.35+dir*1.8
  camera.look_at(target)
  camera.rotation.z=-car.steer*speed*.00043+car.impact*.022*sin(elapsed*74)
 else:
  var eye=[Vector3.ZERO,Vector3(0,1.24,-1.23),Vector3(-.4,1.04,-.04),Vector3(0,.51,-2.78)][cam]
  eye.y+=car.model.get_child(4).position.y-.89
  camera.transform=car.transform
  camera.position=car.to_global(eye)
  camera.rotate_y(orbit)
  camera.rotate_object_local(Vector3.RIGHT,-.065)
  camera.fov=81
  if cam==2:camera.position.y+=.145
  camera.position.y=maxf(camera.position.y,world.ground(camera.position)+.22)
 lens_effect.visible=mode=="photo" and blur
 if lens_effect.visible:lens_effect.material_override.set_shader_parameter("focus",zoom)
 if last_cam!=cam:
  last_cam=cam
  blend_time=.22 if cam!=2 else 0.
 if blend_time>0 and mode=="":
  blend_time=maxf(0,blend_time-dt)
  camera.transform=old_transform.interpolate_with(camera.transform,1.-blend_time/.22)
 rain.position=p+Vector3.UP*8+f*7
func _physics_process(dt):
 if mode!="":return
 if journey.rewind(dt):return
 var gas=Input.get_axis("stop","gas")+maxf(0,Input.get_joy_axis(0,JOY_AXIS_TRIGGER_RIGHT))-maxf(0,Input.get_joy_axis(0,JOY_AXIS_TRIGGER_LEFT))
 var turn=Input.get_axis("left","right")
 var axis=Input.get_joy_axis(0,JOY_AXIS_LEFT_X)
 if absf(axis)>.12:turn=axis
 car.step(dt,clampf(gas,-1,1),turn,Input.is_action_pressed("hand"),wet,night)
 trail.tick(car)
 if activity.active!="VALLE CUP":traffic.tick(dt,night)
 else:
  for u in traffic.units:u.car.hide()
 journey.tick(dt)
 if activity:activity.tick(dt)
 hour=fposmod(hour+dt*.012,24)
 clock+=dt
 if clock>.45:
  sky()
  clock=0
 world.stream(car.position)
 elapsed+=dt
 world.animate(car.position,elapsed,night)
 if weather==4:
  cloud_timer-=dt
  if cloud_timer<0:
   lightning=.16
   cloud_timer=randf_range(5.,14.)
  if lightning>0:
   lightning-=dt
   environment.ambient_light_energy=1.95 if lightning>.04 else .52
func _process(dt):
 world.harvest()
 if mode!="photo" and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):orbit=lerpf(orbit,0,minf(dt*6,1))
 rain.speed_scale=1. if mode=="" and not journey.reversing else 0.
 sound.tick(car,mode!="" or journey.reversing,traffic.honk,weather)
 if grade==0:environment.sky.sky_material.set_shader_parameter("clock",floorf(elapsed*.25)*4.)
 world.asphalt.set_shader_parameter("driver",car.position)
 world.asphalt.set_shader_parameter("heading",car.forward())
 world.asphalt.set_shader_parameter("lights",night)
 view(dt)
 timer-=dt
 hud.queue_redraw()
 snaps+=1
 if "shot" in qa and snaps==6:
  await RenderingServer.frame_post_draw
  var target=OS.get_environment("VELA_QA_DIR")
  if target.is_empty():target="user://" if OS.get_name()=="Linux" else "user://"
  get_viewport().get_texture().get_image().save_png(target.path_join(("-".join(qa))+".png"))
  stop_audio()
func msg(s):
 notice=s
 timer=3.3
func toggle(s):
 mode="" if mode==s else s
 if mode=="photo":focus=Vector3.ZERO
 else:pitch=.23
 rain.speed_scale=1. if mode=="" else 0.
 choice=selected if mode=="garage" else 0
 console.visible=mode=="console"
 if console.visible:
  console.clear()
  console.grab_focus()
func _input(e):
 if e is InputEventJoypadButton and e.pressed:
  var key={JOY_BUTTON_START:KEY_ESCAPE,JOY_BUTTON_BACK:KEY_M,JOY_BUTTON_RIGHT_SHOULDER:KEY_C,JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_DOWN:KEY_DOWN,JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT,JOY_BUTTON_A:KEY_ENTER,JOY_BUTTON_B:KEY_ESCAPE}.get(e.button_index,0)
  if mode=="" and e.button_index==JOY_BUTTON_DPAD_UP:key=KEY_TAB
  if mode=="" and e.button_index==JOY_BUTTON_DPAD_DOWN:key=KEY_R
  if mode=="" and e.button_index in [JOY_BUTTON_A,JOY_BUTTON_B]:return
  if key:
   var simulated=InputEventKey.new()
   simulated.physical_keycode=key
   simulated.pressed=true
   _input(simulated)
  return
 if mode=="map" and e is InputEventMouseButton and e.pressed:
  var point=(hud.get_local_mouse_position()-hud.size*Vector2(.59,.5))/.188
  if e.button_index==MOUSE_BUTTON_LEFT and maxf(absf(point.x),absf(point.y))<2010:
   waypoint=Vector3(point.x,0,point.y)
   waypoint.y=world.ground(waypoint)
   var radius=57.
   for event in activity.gates:
    if event.pos.distance_to(waypoint)<radius:radius=event.pos.distance_to(waypoint);waypoint=event.pos
   for token in journey.tokens:
    if token.visible and token.position.distance_to(waypoint)<radius:radius=token.position.distance_to(waypoint);waypoint=token.position
  if e.button_index==MOUSE_BUTTON_RIGHT:waypoint=null
  journey.plot(waypoint)
 if e is InputEventMouseMotion and (mode=="photo" or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)):
  orbit-=e.relative.x*.005
  if mode=="photo":pitch=clampf(pitch+e.relative.y*.005,-.1,1.48)
 if e is InputEventMouseButton and mode=="photo" and e.pressed and e.button_index in [4,5]:zoom=clampf(zoom+(1 if e.button_index==5 else -1),2,40)
 if mode=="garage" and e is InputEventMouseButton and e.pressed:
  var mp=hud.get_local_mouse_position()
  if mp.x>=48 and mp.x<493 and mp.y>=133 and mp.y<593:select_car(clampi(floori((mp.y-133)/46),0,9))
  elif mp.x<500 and mp.y>595 and mp.y<648:
   if mp.x<245:cycle_paint(1)
   else:car.finish=(car.finish+1)%3;car.repaint(car.paint)
  elif mp.x<500 and mp.y>=648 and mp.y<798:
   var part=clampi(floori((mp.y-653)/34),0,3)
   car.tune[part]=(car.tune[part]+1)%4
  elif mp.x>hud.size.x-420 and mp.y>99 and mp.y<377:
   var part=4+clampi(floori((mp.y-99)/40),0,6)
   car.tune[part]=(car.tune[part]+1)%(3 if part in [8,9] else 4)
   car.configure()
  elif mp.x<510 and mp.y>799:toggle("garage")
 if mode in ["demo","pause"] and e is InputEventMouseButton and e.pressed:
  var mp=hud.get_local_mouse_position()
  if mp.x>54 and mp.x<527 and mp.y>131 and mp.y<769:
   choice=clampi(floori((mp.y-131)/49),0,12)
   adjust(-1 if e.button_index==2 else 1)
 if not e is InputEventKey or not e.pressed or e.echo:return
 var k=e.physical_keycode
 if k==KEY_QUOTELEFT or k==KEY_F10:
  toggle("console")
  get_viewport().set_input_as_handled()
  return
 if k==KEY_ESCAPE:
  toggle("pause" if mode=="" else mode)
  return
 if mode=="console":return
 if k==KEY_F8:
  var index=0
  var best_distance=INF
  for i in journey.tokens.size():
   var item=journey.tokens[i]
   if item.visible and item.position.distance_to(car.position)<best_distance:
    best_distance=item.position.distance_to(car.position)
    index=i
  if best_distance<INF:
   waypoint=journey.tokens[index].position
   journey.plot(waypoint)
   msg("GPS   /   Compass %02d"%(index+1))
  else:msg("All 12 compasses found")
 if k==KEY_F11:
  DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
 if mode=="photo" and k==KEY_R:
  focus=Vector3.ZERO
  lens=46
  zoom=6.5
  return
 if k==KEY_F4:
  var q=(grade+1)%3
  quality(q==0,q==2)
  msg("Quality   "+PRESETS[q])
 match k:
  KEY_TAB,KEY_F1:
   activity.cancel()
   journey.clear()
   toggle("garage")
  KEY_J:
   if mode=="":teleport(6);msg("JUMP    Hold W to launch")
  KEY_F5:teleport(7);mode="";msg("VALLE CUP    Cross the gate to race")
  KEY_F6:car.repair();msg("Repaired")
  KEY_F7:toggle("records")
  KEY_F9:
   var idx=locations.find(current_place)
   if idx<8:idx=10
   teleport(8+(idx-7)%3)
   mode=""
   msg(activity.gates[locations.find(current_place)].title+"    Cross the orange gate")
  KEY_F2:toggle("demo")
  KEY_F3:hidden=not hidden
  KEY_M:toggle("map")
  KEY_P:toggle("photo")
  KEY_BACKSPACE:activity.cancel()
  KEY_F12:
   var path="user://Vela-%d.png"%int(Time.get_unix_time_from_system())
   get_viewport().get_texture().get_image().save_png(path)
   msg(ProjectSettings.globalize_path(path))
  KEY_C:old_transform=camera.transform;cam=(cam+1)%4
  KEY_B:blur=not blur
  KEY_R:respawn()
  KEY_E:car.gear=mini(car.gear+1,6)
  KEY_Q:car.gear=maxi(car.gear-1,1)
  KEY_ENTER:
   if mode in ["garage","pause","map"]:mode=""
   elif mode=="demo":adjust(1)
  KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT:
   var d=1 if k in [KEY_DOWN,KEY_RIGHT] else -1
   if mode=="garage":
    if k in [KEY_UP,KEY_DOWN]:select_car(selected+d)
    else:cycle_paint(d)
   elif mode in ["demo","pause"]:
    if k in [KEY_UP,KEY_DOWN]:choice=posmod(choice+d,menu_items.size())
    else:adjust(d)
  KEY_F:
   if mode=="garage":car.finish=(car.finish+1)%3;car.repaint(car.paint)
  KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9,KEY_0,KEY_V:
   if mode=="garage":
    var i=10 if k==KEY_V else (9 if k==KEY_0 else k-KEY_1)
    car.tune[i]=(car.tune[i]+1)%(3 if i in [8,9] else 4)
    car.configure()
func cycle_paint(d):
 tone=posmod(tone+d,paints.size())
 car.repaint(Color(paints[tone]))
func adjust(d):
 match choice:
  0:teleport(posmod(locations.find(current_place)+d,locations.size()))
  1:activity.cancel();journey.clear();select_car(selected+d);choice=1
  2:hour=fposmod(hour+d,24)
  3:weather=posmod(weather+d,5)
  4:traffic.density=clampf(traffic.density+d*.1,0,1)
  5,6,7,8,9:
   var key=menu_items[choice].to_lower()
   car.assists[key]=not car.assists[key]
  10:fps=not fps
  11:mph=not mph
  12:respawn();mode=""
 sky()
var current_place="coast"
func respawn():
 journey.clear()
 if car.road[2]<75:car.reset(car.road[0],car.road[1])
 else:car.reset(0,world.nearest_loop(car.position))
 cam_yaw=car.yaw
 if activity:activity.cancel()
func command(s:String):
 var args=(s.strip_edges().to_lower()+" _ _").split(" ",false)
 var v=args[1]
 if mode=="console":toggle("console")
 msg(s)
 match args[0]:
  "cars":msg("  ".join(cars.map(func(a):return a.title)))
  "car":
   activity.cancel()
   journey.clear()
   for i in 10:
    if v==str(i+1) or v==cars[i].title.to_lower():select_car(i)
  "respawn","reset":respawn()
  "repair":car.repair()
  "quality":quality(v=="full",v=="eco")
  "gps":
   if v in locations:
    var j=locations.find(v)
    waypoint=world.point(3,333) if j==1 else (world.ramp.position if j==6 else world.point(0,4040 if j==7 else world.places[mini(j,5)]))
    if j>=8:waypoint=activity.gates[j].pos
    journey.plot(waypoint)
   elif v=="clear":waypoint=null;journey.plot(null)
  "tp":
   if v in locations:teleport(locations.find(v))
   else:msg("  ".join(locations))
  "race":teleport(7)
  "time":hour=fposmod(float(v),24)
  "weather":
   if v in climates:weather=climates.find(v)
  "traffic":traffic.density=clampf(float(v),0,1)
  "speed":speed_visible=not speed_visible
  "fps":fps=not fps
  "assist":
   if car.assists.has(v):car.assists[v]=args[2]=="on"
  "paint":car.repaint(Color.from_string(v,car.paint))
  _:msg("cars   car 1–10   tp   time   weather   traffic   assist   paint   reset   fps   speed")
 sky()
func save():
 if not qa.is_empty():return
 var file=FileAccess.open("user://coast.save",FileAccess.WRITE)
 file.store_var([selected,car.paint,car.position,car.yaw,hour,weather,car.assists,traffic.density,best,mph,car.finish,car.tune,builds,journey.credits,journey.found,car.damage,sun.shadow_enabled,grade,car.wreck.zones])
func restore():
 if not FileAccess.file_exists("user://coast.save"):return
 var a=FileAccess.open("user://coast.save",FileAccess.READ).get_var()
 if not a is Array or a.size()<12:return
 if not a[0] is int or a[0]<0 or a[0]>=10 or not a[2] is Vector3 or not a[2].is_finite():return
 if not a[11] is Array or a[11].size()<4 or a[5] not in range(5):return
 select_car(a[0])
 car.finish=a[10]
 car.repaint(a[1])
 car.position=a[2]
 car.yaw=a[3]
 car.rotation.y=a[3]
 car.road=world.nearest(car.position)
 hour=a[4]
 weather=a[5]
 car.assists=a[6]
 traffic.density=a[7]
 best=a[8]
 mph=a[9]
 car.tune=a[11]
 car.configure()
 if a.size()>12:builds=a[12]
 if a.size()>15:
  journey.credits=a[13]
  journey.found=a[14]
  car.wreck.restore(car,a[15],a[18] if a.size()>18 else Vector4(a[15],0,0,0))
 if a.size()>16:
  quality(a[16],a.size()>17 and a[17]==2)
func quality(high:bool,eco:bool=false):
 environment.ssao_enabled=high
 environment.glow_enabled=not eco
 grade=0 if high else (2 if eco else 1)
 camera.far=[1600.,970.,420.][grade]
 world.surface.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED if eco else BaseMaterial3D.SHADING_MODE_PER_PIXEL
 for u in traffic.units:
  for part in u.car.get_children():part.visibility_range_end=165. if eco else 350.
 sun.shadow_enabled=high
 get_viewport().msaa_3d=Viewport.MSAA_2X if high else Viewport.MSAA_DISABLED
 get_viewport().scaling_3d_scale=1. if high else (.46 if eco else .66)
 for node in world.get_children():
  if node is MultiMeshInstance3D:
   if not node.has_meta("far"):node.set_meta("far",node.visibility_range_end)
   node.visibility_range_end=node.get_meta("far")*(1. if high else (.36 if eco else .6))
func _notification(what):
 if what==NOTIFICATION_WM_CLOSE_REQUEST:
  save()
  stop_audio()
func stop_audio():
 if sound and is_instance_valid(sound):
  sound.queue_free()
  set_process(false)
  await get_tree().create_timer(.28).timeout
  get_tree().quit()
