extends Node
var engine
var wind
var squeal
var horn
var hit
var intake
var road
var coast
var pop
var prev=0.
var burst=0.
var rng=RandomNumberGenerator.new()
func loop(kind):
 var a=AudioStreamPlayer.new()
 add_child(a)
 var wav=AudioStreamWAV.new()
 wav.mix_rate=22050
 wav.format=AudioStreamWAV.FORMAT_16_BITS
 wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
 wav.loop_end=22050
 var bytes=PackedByteArray()
 bytes.resize(44100)
 var low=0.
 for j in 22050:
  var t=TAU*j/22050
  var noise=rng.randf_range(-1,1)
  low=lerpf(low,noise,.11)
  var v=0.
  match kind:
   0:v=.45*sin(t*48+.6*sin(t*24))+.21*sin(t*96)+.17*sin(t*144)+.08*sin(t*288)+.08*low
   1:v=low
   2:v=.24*sin(t*950+sin(t*39)*3)+.31*noise
   3:v=.38*sin(t*388)+.34*sin(t*496)
   4:v=low*sin(t*38)
   5:v=sin(t*450+.1*sin(t*40))*.28+.25*low
   6:v=low*.68+.32*noise
   7:v=low*(.6+.32*sin(t*2))+.064*sin(t*2250+42*sin(t*2))*pow(maxf(0.,sin(t)),18)
   8:v=.58*noise+.3*low
  bytes.encode_s16(j*2,int(30000*v))
 wav.data=bytes
 a.stream=wav
 a.volume_db=-80
 a.play()
 return a
func _ready():
 if DisplayServer.get_name()=="headless":return
 engine=loop(0)
 wind=loop(1)
 squeal=loop(2)
 horn=loop(3)
 hit=loop(4)
 intake=loop(5)
 road=loop(6)
 coast=loop(7)
 pop=loop(8)
func tick(c,paused,honk,weather):
 if not engine:return
 if paused:
  for a in get_children():a.volume_db=-80
  return
 var v=absf(c.speed)
 var rough=c.surface in ["DIRT","GRASS","GRAVEL","SAND"]
 var load_factor=1. if Input.is_action_pressed("gas") else 0.
 if prev>0 and load_factor==0 and c.rpm>4300:burst=.26
 burst=maxf(0,burst-get_process_delta_time())
 prev=load_factor
 intake.pitch_scale=.5+c.rpm/3700.
 intake.volume_db=-58+load_factor*clampf(c.rpm/265.,0,23)
 road.volume_db=clampf(-58+v*.52+(15 if rough or weather in [2,4] else 0),-60,-19)
 road.pitch_scale=.45 if rough else .88
 coast.volume_db=-32 if c.world.region(c.position)==0 else -43
 coast.pitch_scale=[.58,1.18,.41,.79][c.world.region(c.position)]
 pop.volume_db=-64+maxf(burst*130,c.shift_timer*205)
 engine.pitch_scale=c.spec.tone*(.46+c.rpm/2800.)
 engine.volume_db=-80 if paused else (-21 if Input.is_action_pressed("gas") else -29)
 wind.volume_db=-80 if paused else clampf(-45+absf(c.speed)*.49,-45,-12)
 squeal.volume_db=-80 if paused or c.slip<2 else -24
 horn.volume_db=-16 if Input.is_action_pressed("horn") else (-29 if honk>0 else -80)
 hit.volume_db=-80 if paused else -65+c.impact*60
 if c.damage>=1:
  engine.volume_db=-80
  intake.volume_db=-80
  pop.volume_db=-80
func _exit_tree():
 for a in get_children():a.stop()
