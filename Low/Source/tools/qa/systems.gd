extends SceneTree
func _initialize():
 run.call_deferred()
func key(g,k):
 var e=InputEventKey.new()
 e.physical_keycode=k
 e.pressed=true
 g._input(e)
func run():
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.demo=true
 g.set_physics_process(false)
 var dt=1./90
 print("GPS nodes ",g.nav.graph.get_point_count()," crossings ",g.nav.turns.size())
 for id in 7:
  var goal=g.land.sample(id,2150)
  g.nav.route(g.land,g.pos,goal)
  print("Route ",id," path nodes ",g.nav.path.size()," m ",g.nav.distance)
  assert(g.nav.path.size()>1 and g.nav.path[-1].distance_to(goal)<8)
 g.nav.clear_route()
 key(g,KEY_F10)
 assert(g.menu==4)
 for k in [KEY_BRACKETLEFT,KEY_BRACKETRIGHT,KEY_BACKSLASH,KEY_COMMA,KEY_PERIOD,KEY_7,KEY_8,KEY_9,KEY_F11,KEY_ESCAPE,KEY_SHIFT]:
  key(g,k)
 assert(g.gear==2 and g.manual and g.pressure>2.2 and g.camber==2. and g.aero_setting>1.)
 key(g,KEY_CTRL)
 assert(g.gear==1)
 g.course(false)
 for i in 320:
  g.road=g.land.near(g.pos)
  if i%5==0:g.record()
  g.drive(dt,1.,.03,false)
  g.activities(dt)
  g.opponent(dt)
  g.pose()
  if i%3==0:g.traffic(dt*3)
 print("Manual speed ",g.speed," rival ",g.rival_s," suspension ",g.chassis.travel," wheel loads ",g.chassis.load_n)
 assert(g.rival_s>330 and g.speed<72 and g.chassis.load_n[0]>0)
 var pos=g.pos
 g.hit(20.)
 assert(is_equal_approx(g.damage,.08))
 g.hit(20.)
 assert(is_equal_approx(g.damage,.08))
 for i in 22:g.rewind()
 print("Rewound ",pos.distance_to(g.pos)," m")
 assert(g.pos.distance_to(pos)>4 and g.damage==0)
 g.reset()
 assert(g.history.size()==0 and g.race=="")
 for j in 10:
  g.select(j)
  g.teleport(0,360)
  g.road=g.land.near(g.pos)
  g.drive(dt,1.,0.,false)
  assert(g.chassis.wheels.size()==4)
  await process_frame
 print("SYSTEMS OK")
 g.shutdown()
