extends Node3D

var model: Node3D
var camera: Camera3D
var caption: Label
var view_index: int = 0
var yaw: float = 0.0
var pitch: float = -0.20
var distance: float = 7.5
var dragging: bool = false
var views := ["3/4 DIANTEIRA", "LATERAL", "SUPERIOR", "3/4 TRASEIRA", "COCKPIT"]

func _ready() -> void:
	DisplayServer.window_set_title("P16.1 — Estúdio de design")
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("e8e9ed")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("e8edff")
	environment.ambient_light_energy = 0.55
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_exposure = 0.75
	world.environment = environment
	add_child(world)
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(200,200)
	var floor_node := MeshInstance3D.new()
	floor_node.mesh = floor_mesh
	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_color = Color("858993")
	floor_material.roughness = 0.85
	floor_node.material_override = floor_material
	add_child(floor_node)
	for data: Array in [[Vector3(-40,-30,0),0.65,Color("fff1e2")],[Vector3(-25,135,0),0.30,Color("dee7ff")],[Vector3(-65,10,0),0.15,Color.WHITE]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = data[0]
		light.light_energy = data[1]
		light.light_color = data[2]
		light.shadow_enabled = data[1] > 0.6
		light.shadow_blur = 3.0
		add_child(light)
	model = create_model()
	add_child(model)
	camera = Camera3D.new()
	camera.near = 0.025
	camera.far = 250
	add_child(camera)
	camera.make_current()
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var canvas := CanvasLayer.new()
	add_child(canvas)
	caption = Label.new()
	caption.position = Vector2(30,22)
	caption.add_theme_color_override("font_color",Color("252832"))
	caption.add_theme_font_size_override("font_size",22)
	canvas.add_child(caption)
	var help := Label.new()
	help.text = "1–5 vistas  ·  Arraste para orbitar  ·  Roda do mouse: zoom  ·  Esc: sair"
	help.position = Vector2(30,672)
	help.add_theme_color_override("font_color",Color("343844"))
	canvas.add_child(help)
	set_view(0)
	if "--capture-p161" in OS.get_cmdline_user_args():
		capture_views()

func create_model() -> Node3D:
	return preload("res://scripts/p161_model.gd").new()

func set_view(index: int) -> void:
	view_index = index
	caption.text = "P16.1  /  ESTUDO 3D   —   " + views[index]
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 38
	model.hands.visible = index == 4
	if index==0:
		camera.position = Vector3(4.2,2.5,-6.0)
	elif index==1:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = 3.8
		camera.position = Vector3(8,0.85,0)
	elif index==2:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = 7.2
		camera.position = Vector3(0,9,0)
		camera.look_at(Vector3.ZERO,Vector3.FORWARD)
		return
	elif index==3:
		camera.position = Vector3(-4.2,2.5,6.0)
	else:
		camera.position = Vector3(0,1.00,0.43)
		camera.fov = 76
		camera.look_at(Vector3(0,0.76,-3.0))
		return
	camera.look_at(Vector3(0,0.48,0))
	distance = camera.position.distance_to(Vector3(0,0.48,0))
	yaw = atan2(camera.position.x,camera.position.z)
	pitch = asin((camera.position.y-0.48)/distance)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode>=KEY_1 and event.keycode<=KEY_5:
			set_view(event.keycode-KEY_1)
		if event.keycode==KEY_ESCAPE:
			get_tree().quit()
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			dragging = event.pressed
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and view_index!=4:
			if camera.projection==Camera3D.PROJECTION_ORTHOGONAL:
				camera.size = clampf(camera.size*(0.9 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.1),3,12)
			else:
				distance = clampf(distance*(0.9 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.1),3,15)
				_orbit()
	if event is InputEventMouseMotion and dragging and view_index!=4:
		yaw -= event.relative.x*0.008
		pitch = clampf(pitch+event.relative.y*0.006,0.04,1.45)
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		_orbit()

func _orbit() -> void:
	camera.position = Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))*distance+Vector3(0,0.48,0)
	camera.look_at(Vector3(0,0.48,0))

func capture_views() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/p161"))
	for i: int in range(5):
		set_view(i)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://build/p161/view_%d.png" % (i+1))
	for detail: String in ["wheel", "front"]:
		model.hands.visible = false
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = 40
		if detail == "wheel":
			caption.text = "P16.1  /  RODA — FACE REBAIXADA E PORCA CENTRAL"
			camera.position = Vector3(2.85,0.92,-2.45)
			camera.look_at(Vector3(1.06,0.43,-1.64))
		else:
			caption.text = "P16.1  /  CONJUNTO DIANTEIRO"
			camera.position = Vector3(3.1,2.5,-5.2)
			camera.look_at(Vector3(0,0.40,-1.7))
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://build/p161/detail_%s.png" % detail)
	print("P16.1: cinco vistas de estúdio renderizadas")
	get_tree().quit()
