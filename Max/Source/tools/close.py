import bpy
def close_own_window():
 bpy.ops.wm.quit_blender()
 return None
bpy.app.timers.register(close_own_window,first_interval=1.7)
print("Scheduled clean Blender exit")
