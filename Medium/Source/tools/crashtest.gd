extends SceneTree
func _initialize():run.call_deferred()
func run():
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_physics_process(false)
 var c=g.car
 for i in 10:
  g.select_car(i)
  var body=c.model.get_child(0)
  var m=body.mesh
  assert(body.name.begins_with("Body") and c.model.get_child(4).name.begins_with("Steering"))
  c.crash(101,(c.forward()+c.basis.x).normalized())
  assert(c.wreck.missing==1)
  c.repair()
  c.crash(85,-c.forward())
  assert(c.damage>.3 and c.wreck.zones.y>.4 and c.wreck.debris.size()>0)
  assert(body.mesh!=m)
  var z=c.wreck.zones
  var damage=c.damage
  c.crash(160,c.basis.x)
  assert(c.damage==1 and c.wreck.debris.size()>=10)
  c.speed=12
  for j in 100:c.step(.01,1,0,false,false,false)
  assert(c.speed==0)
  for w in c.wheels:assert(not w.visible)
  c.wreck.restore(c,damage,z)
  assert(c.wreck.debris.is_empty() and c.damage==damage)
  c.repair()
  assert(c.damage==0 and body.mesh==m)
  for p in c.model.get_children():assert(p.visible)
  print("PASS ",c.spec.title)
 g.journey.rewind(.06)
 c.crash(240)
 Input.action_press("rewind")
 g.journey.rewind(.06)
 Input.action_release("rewind")
 assert(c.damage==0 and c.wreck.debris.is_empty())
 print("PASS rewind from wreck")
 g.qa=[]
 c.crash(119,c.basis.x)
 var value=c.wreck.zones
 g.save()
 c.repair()
 g.restore()
 assert(value==c.wreck.zones)
 print("PASS saved zones")
 quit()
