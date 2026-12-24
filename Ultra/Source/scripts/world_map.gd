extends Resource
# Runtime source for both the visual mesh and the height-field collider.
# The expensive cut/fill pass is deterministic and baked into a compressed .res.
const N := 1025
const HALF := 2048
const STEP := 4
const SEED := 21921

@export var heights: PackedFloat32Array
@export var verge: PackedByteArray
@export var version := 1

func height_at(x:float,z:float) -> float:
	x = clampf((x+HALF)/STEP,0.0,N-1.001)
	z = clampf((z+HALF)/STEP,0.0,N-1.001)
	var i := int(z)*N+int(x)
	var a := x-int(x)
	var b := z-int(z)
	# Match the emitted triangle diagonal rather than a curved bilinear patch.
	if a+b <= 1.0:
		return heights[i]*(1.0-a-b)+heights[i+1]*a+heights[i+N]*b
	return heights[i+N+1]*(a+b-1.0)+heights[i+1]*(1.0-b)+heights[i+N]*(1.0-a)

func index_at(x:float,z:float) -> int:
	return clampi(roundi((z+HALF)/STEP),0,N-1)*N+clampi(roundi((x+HALF)/STEP),0,N-1)

static func coast(x:float,z:float) -> float:
	var coast_start := 1810.0 + 69.0*sin(z*0.0056) - 405.0*(1.0-smoothstep(140.0,430.0,absf(z-50)))
	var beach := 1562.0 + 110.0*smoothstep(970,1360,z)+14.0*cos(z*0.022)
	return lerpf(coast_start,beach,smoothstep(408,671,z))-x

static func river(x:float,z:float) -> float:
	return absf(x+380.0-46.0*sin(0.005*z))

func bake(routes:RefCounted) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = SEED
	noise.frequency = 0.0038
	noise.fractal_octaves = 4
	noise.fractal_gain = 0.43
	# Cross sections of the headland along the eastern part of the ring.
	var shelf_x := PackedFloat32Array()
	shelf_x.resize(N)
	var ring: Dictionary = routes.roads[0]
	for k in range(ring.sections.find(30),ring.sections.find(33)):
		var a:Vector3 = ring.points[k]
		var b:Vector3 = ring.points[k+1]
		for row in range(ceili((b.z+HALF)/STEP),ceili((a.z+HALF)/STEP)):
			shelf_x[row] = lerpf(a.x,b.x,inverse_lerp(a.z,b.z,row*STEP-HALF))
	var nearest := PackedFloat32Array()
	var decks := PackedFloat32Array()
	var ramps := PackedByteArray()
	var halfwidth := PackedByteArray()
	nearest.resize(N*N)
	decks.resize(N*N)
	nearest.fill(9000)
	heights.resize(N*N)
	ramps.resize(N*N)
	halfwidth.resize(N*N)
	verge.resize(N*N)
	for road in routes.roads:
		var pts: PackedVector3Array = road.points
		var sides: PackedVector3Array = road.side
		var flags: PackedByteArray = road.flags
		for j in pts.size()-1:
			var a := pts[j]
			var dir := pts[j+1]-a
			var recip := 1.0/(dir.x*dir.x+dir.z*dir.z)
			var col := roundi((a.x+HALF)/STEP)
			var row := roundi((a.z+HALF)/STEP)
			for y in range(maxi(row-19,0),mini(row+20,N)):
				var dz := float(y*STEP-HALF)-a.z
				for x in range(maxi(col-19,0),mini(col+20,N)):
					var id := y*N+x
					var dx := float(x*STEP-HALF)-a.x
					var t := clampf((dx*dir.x+dz*dir.z)*recip,0.0,1.0)
					var ox := dx-dir.x*t
					var oz := dz-dir.z*t
					var d := ox*ox+oz*oz
					if d>=nearest[id]:
						continue
					nearest[id] = d
					halfwidth[id] = int(road.width)
					ramps[id] = flags[j]
					var side := sides[j].lerp(sides[j+1],t)
					var bank := side.y*(ox*side.x+oz*side.z)
					decks[id] = a.y+t*dir.y+clampf(bank,-0.7,0.7)
	for y in N:
		var z := float(y*STEP-HALF)
		for x_index in N:
			var id := y*N+x_index
			var x := float(x_index*STEP-HALF)
			var n := noise.get_noise_2d(x,z)
			var micro := noise.get_noise_2d(x*4.3,z*4.3)
			var east := smoothstep(820,1590,x)
			var north := smoothstep(360,1710,-z)
			var desert := smoothstep(385,780,z)*(1-smoothstep(0,460,x))
			var peaks := smoothstep(-0.24,0.72,n)
			var field := 37 + n*27 + sin(x*0.018+z*0.004)*3 + 1.9*micro
			var plateau := 30 + n*31 + smoothstep(0.11,0.30,n)*46 + micro*7
			var cliffs := 93 + 150*north + peaks*155 + n*93 + micro*34
			var natural := lerpf(lerpf(field,plateau,desert),cliffs,north)
			natural = lerpf(natural,22 + n*55 + north*36 + 4*micro,east)
			var shore := coast(x,z)
			natural = minf(natural,shore*0.33 + 1.3*micro)
			natural = maxf(natural,3.5+4*micro) if shore>35 else natural
			var shore_dist := river(x,z)+(maxf(absf(z+6)-325,0))*0.67
			if shore_dist<125 and absf(z)<520:
				natural = lerpf(-8.0,natural,smoothstep(14,106,shore_dist))
			var edge := smoothstep(1910,2048,maxf(-x,absf(z)))
			natural += (1-east)*edge*(138 + n*74)
			var dist := sqrt(nearest[id])-float(halfwidth[id])*0.5
			var shelf := 15.0
			var transition := 64.0
			if z< -580 and ramps[id]!=2:
				shelf = 6.5
				transition = 57.0
			var castle := 1.0-smoothstep(48,104,Vector2(x+1056,z+1450).length())
			shelf = lerpf(shelf,34,castle)
			if ramps[id]==2:
				shelf = 6.0
				transition = 38.0
			if ramps[id]==1:
				var margin := minf(z+270,385-z) if x>0 else (minf(x+434,-283-x) if z>0 else minf(x+498,-362-x))
				var bay := smoothstep(0,46,margin)*(1-smoothstep(21,62,dist))
				natural = lerpf(natural,-7,bay)
				shelf = 13.0
				transition = 48.0
				decks[id] = lerpf(decks[id],-6,bay)
			if x> -1590 and x< -1130 and z>24 and z<150:
				shelf = 36.0
				transition = 66.0
			var carved := lerpf(decks[id]-0.125, natural,smoothstep(shelf,transition,dist))
			if z>655 and x>1500:
				carved = lerpf(carved,minf(carved,0.19*shore+0.5*micro),smoothstep(12,30,dist))
			if shelf_x[y]>0.0 and x>1230:
				var land := smoothstep(950,1130,-z)*(1.-smoothstep(1650,1790,-z))
				var side := x-shelf_x[y]
				if side>0:
					# Keep the driving surface, shoulders and collision normals intact.
					var fall := smoothstep(4.0,29.0+micro*13.0+sin(z*.032)*6.0,dist)
					carved=lerpf(carved,lerpf(carved,-18.0,fall),land)
				elif dist<205.0:
					var peak := 95.0+micro*34.0+n*63.0+sin(z*.028)*18.0
					var wall := smoothstep(4.5,83.0,dist)*(1.-smoothstep(102.,205.,dist))
					carved += peak*land*wall
			heights[id] = maxf(carved,-14)
			verge[id] = clampi(floori(dist),0,255)
