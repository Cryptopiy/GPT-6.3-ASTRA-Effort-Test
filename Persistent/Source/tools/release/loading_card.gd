extends SceneTree
# Run in a graphical editor build to refresh the launch card. No fixed delay.
class Title extends Sheet:
	func _draw() -> void:
		draw_texture_rect(MARK,Rect2(25,51,95,95),false)
		txt(127,87,"LINEFALL",78,WHITE,SLANT)
		slant(122,139,337,37,LIME,8.)
		txt(126,156,"Д О Л И Н А    В Е Т Р О В",18,INK,BLACK,313,CENTER)
		txt(0,219,"З А Г Р У З К А    М И Р А",13,PALE,BOLD,512,CENTER)

func _initialize() -> void:
	create.call_deferred()

func create() -> void:
	var viewport:=SubViewport.new()
	viewport.size=Vector2i(512,256)
	viewport.disable_3d=true
	viewport.transparent_bg=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var title:=Title.new()
	viewport.add_child(title)
	title.size=Vector2(512,256)
	for k in 3:await RenderingServer.frame_post_draw
	var img:=viewport.get_texture().get_image()
	var path:="res://art/launch.png"
	assert(img and img.get_width()==512 and img.get_height()==256)
	var code:=img.save_png(path)
	print("BOOT ART ",path," ",img.get_size()," saved ",code==OK)
	quit(code)
