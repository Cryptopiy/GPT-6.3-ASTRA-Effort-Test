extends SceneTree
# Bake relief, biome colour, contours and a fine coordinate grid.
func _initialize() -> void:
	var a=load("res://scripts/world_map.res")
	var chart:=Image.create_empty(1024,1024,false,Image.FORMAT_RGB8)
	for y in 1024:
		for x in 1024:
			var px:=x*4-2048
			var pz:=y*4-2048
			var h:float=a.heights[x+y*1025]
			var c:=Color("214638").lerp(Color("163d4d"),smoothstep(890,1320,px))
			c=c.lerp(Color("443446"),smoothstep(470,1040,pz)*(1.-smoothstep(100,520,px)))
			c=c.lerp(Color("344563"),smoothstep(55,185,h))
			var grad:float=clampf((a.heights[x+y*1025+1026]-h)*.17,-.4,.4)
			c*=1.+grad+(.22 if fmod(h,15.)<.65 else 0.)
			if h<.4 or (absf(a.river(px,pz))<12. and absf(pz)<370):c=Color("092432")
			if x%64==0 or y%64==0:c=c.lightened(.047)
			chart.set_pixel(x,y,c)
	chart.save_png("res://assets/chart.png")
	quit()
