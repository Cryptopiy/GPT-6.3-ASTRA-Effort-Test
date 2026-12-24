extends SceneTree
var surface:=0
func height(p):return 0.
func surface_at(p):return surface
func _initialize():
	print("Car | 0–100 s | top km/h | 100–0 m | circle g | landing s | dirt 0–100 s | post-run lateral m")
	for i in 10:
		var car=load("res://code/drive.gd").new()
		car.road=self
		car.aids={"abs":true,"tcs":true,"esc":true,"steer":true,"auto":true}
		car.equip(load("res://data/%d.tres"%i).values,{"parts":[0,0,0,0,0,0],"tune":[0,0,0,0,0,0,0,0]})
		var results=[car.spec.name]
		for s in [0,2]:
			surface=s
			car.teleport(Vector3.ZERO,0)
			car.throttle=1
			car.brake=0
			car.steering_input=0
			var t=0
			for j in 7000:
				car.simulate(.01)
				if car.speed_kph>100 and not t:t=j*.01
				if s==2 and t:break
			results.append(snappedf(t,.01))
			if s==2:break
			results.append(round(car.speed_kph))
			var deviation=car.xyz.x
			car.speed=100/3.6
			car.brake=1
			car.throttle=0
			var start=car.xyz
			for j in 700:
				car.simulate(.01)
				if car.speed_kph<1.5:break
			results.append(snappedf(start.distance_to(car.xyz),.1))
			car.teleport(Vector3.ZERO,0)
			car.steering_input=.65
			car.speed=15
			for j in 250:
				car.speed=15
				car.simulate(.01)
			results.append(snappedf((car.speed*car.yaw_rate-absf(car.lateral)*2.8)/9.81,.01))
			car.launch=7
			for j in 300:
				car.simulate(.01)
				if car.ground:
					results.append(snappedf(j*.01,.01))
					break
			results.append(deviation)
		var d=results.pop_at(6)
		results.append(d)
		print(" | ".join(results))
		car.free()
	quit()
