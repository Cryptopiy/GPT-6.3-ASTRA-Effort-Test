extends SceneTree
## Offline car card renderer. Run after GLB import:
## godot --path . --rendering-method gl_compatibility --resolution 1600x800 --audio-driver Dummy --script res://tools/gallery.gd
const LENGTH = [4.02,4.77,4.94,4.29,4.92,4.56,4.14,4.80,5.45,3.89]
const WIDTH = [1.77,1.84,1.94,1.82,1.98,2.02,1.90,2.0,2.04,1.68]
const HEIGHT = [1.45,1.46,1.36,1.26,1.32,1.17,1.44,1.87,1.90,1.17]
const CONTACT = """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform float axle;
uniform float track;
void fragment() {
    vec2 p = abs(UV * 2.0 - 1.0);
    float o = 1.0 - smoothstep(0.21, 0.95, length(pow(p, vec2(1.65))));
    float footprint = length((p - vec2(track, axle)) * vec2(1.0, 2.05));
    float local = 1.0 - smoothstep(0.03, 0.223, footprint);
    ALBEDO = vec3(0.003, 0.005, 0.016);
    ALPHA = min(0.98, o * 0.75 + local * 0.61);
}"""
func _initialize() -> void:
    call_deferred("render")

func fixture(angle: Vector3, energy: float, color: Color) -> void:
    var lamp := DirectionalLight3D.new()
    lamp.rotation_degrees = angle
    lamp.light_color = color
    lamp.light_energy = energy
    root.add_child(lamp)

func render() -> void:
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/gallery"))
    root.transparent_bg = true
    root.msaa_3d = Viewport.MSAA_4X
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = Sky.new()
    var sk := ProceduralSkyMaterial.new()
    sk.sky_top_color = Color(0.37, 0.50, 0.76)
    sk.sky_horizon_color = Color(0.97, 0.99, 1.0)
    sk.ground_bottom_color = Color(0.12, 0.13, 0.23)
    sk.ground_horizon_color = Color(0.74, 0.77, 0.89)
    sk.ground_curve = 0.05
    env.sky.sky_material = sk
    var studio := WorldEnvironment.new()
    studio.environment = env
    root.add_child(studio)
    fixture(Vector3(-47, 18, 0), 1.4, Color(0.83,0.89,1.0))
    fixture(Vector3(-38, -137, 0), 0.63, Color(1.0,0.94,0.89))
    fixture(Vector3(-71, -44, 0), 0.45, Color(0.85,0.85,1.0))
    var shadow := MeshInstance3D.new()
    var geom := PlaneMesh.new()
    var mat := ShaderMaterial.new()
    mat.shader = Shader.new()
    mat.shader.code = CONTACT
    geom.material=mat
    shadow.mesh=geom
    root.add_child(shadow)
    var cam := Camera3D.new()
    cam.fov = 16.0
    root.add_child(cam)
    for id in 10:
        if "--solis" in OS.get_cmdline_user_args() and id!=5:continue
        var car:Node3D = load(load("res://data/cars/%d.tres" % id).model_path).instantiate()
        root.add_child(car)
        for stripe in car.find_children("Stripes*","MeshInstance3D",true,false): stripe.hide()
        var wheel := car.find_child("Wheel_FR*", true, false) as MeshInstance3D
        geom.size = Vector2(WIDTH[id] * 1.66, LENGTH[id] * 1.42)
        mat.set_shader_parameter("track", wheel.position.x * 2.0 / geom.size.x)
        mat.set_shader_parameter("axle", absf(wheel.position.z) * 2.0 / geom.size.y)
        var scale_factor: float = (LENGTH[id] * 0.84 + WIDTH[id] * 0.538) / 4.76
        if id==5: scale_factor *= 1.117
        if id in [0, 6, 7, 8]:
            scale_factor *= 1.045
        var target := Vector3(0.0, HEIGHT[id] * 0.419, -0.032)
        cam.position = target + Vector3(8.3, 2.11, -5.44) * scale_factor
        cam.look_at(target)
        for frame in 3:
            await process_frame
            await RenderingServer.frame_post_draw
        var img := root.get_texture().get_image()
        img.resize(800,400,Image.INTERPOLATE_LANCZOS)
        img.fix_alpha_edges()
        var error := img.save_png("res://assets/gallery/%d.png" % id)
        assert(error==OK)
        print(id, " card bounds ", img.get_used_rect())
        car.queue_free()
        await process_frame
    quit()
