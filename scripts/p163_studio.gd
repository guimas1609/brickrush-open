extends "res://scripts/p161_studio.gd"

var previous_generation := false

func create_model() -> Node3D:
	var profile: PrototypeIdentity = preload("res://resources/p163lego_identity.tres") if previous_generation else preload("res://resources/p163_identity.tres")
	var result: Node3D = profile.model_script.new()
	result.identity = profile
	return result

func _ready() -> void:
	super._ready()
	var environment: Environment = find_children("*","WorldEnvironment",false,false)[0].environment
	var sky := Sky.new()
	var panorama := PanoramaSkyMaterial.new()
	panorama.panorama = preload("res://assets/textures/overcast_sky.hdr")
	sky.sky_material = panorama
	environment.sky = sky
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var header := ColorRect.new()
	header.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	header.offset_bottom = 100
	header.color = Color(.91,.92,.94,.94)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.get_parent().add_child(header)
	caption.get_parent().move_child(header,0)
	var hint := Label.new()
	hint.text = "V: comparar P16.3 / P16.3 LEGO · 6: detalhe do pneu · 1–5: vistas"
	hint.position = Vector2(30,55)
	hint.add_theme_color_override("font_color",Color("343844"))
	caption.get_parent().add_child(hint)
	DisplayServer.window_set_title("P16.3 — Estúdio de design")
	set_view(0)

func set_view(index: int) -> void:
	super.set_view(index)
	caption.text = model.identity.prototype_name+" / ESTUDO 3D — "+views[index]
	model.get_node("ExternalHelmet").visible = index!=4

func rebuild() -> void:
	remove_child(model)
	model.queue_free()
	model = create_model()
	add_child(model)
	set_view(view_index)

func wheel_detail() -> void:
	model.hands.visible = false
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 38
	camera.position = Vector3(2.55,1.05,-2.65)
	camera.look_at(Vector3(1.06,.43,-1.64))
	caption.text = model.identity.prototype_name+" / PNEU — BORRACHA, SULCOS E FACE CÔNCAVA"

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode==KEY_V:
			previous_generation = not previous_generation
			rebuild()
			return
		if event.physical_keycode==KEY_6:
			wheel_detail()
			return
	super._unhandled_input(event)
