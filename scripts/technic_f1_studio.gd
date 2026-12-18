extends "res://scripts/p163_studio.gd"
var c19 := false
func create_model() -> Node3D:
	var profile: PrototypeIdentity
	if previous_generation:
		profile = preload("res://resources/c19lego_identity.tres") if c19 else preload("res://resources/p163_identity.tres")
	else:
		profile = preload("res://resources/c194_identity.tres") if c19 else preload("res://resources/p164_identity.tres")
	var result: Node3D = profile.model_script.new()
	result.identity = profile
	return result
func _ready() -> void:
	super._ready()
	for label: Node in find_children("*","Label",true,false):
		if label.text.begins_with("V: comparar"):
			label.text = "Tab: P16.4 / C19.4 · V: comparar anterior · 1–5 vistas · 6: roda"
	DisplayServer.window_set_title("P16.4 / C19.4 — LEGO Technic")
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_TAB:
		c19 = not c19
		rebuild()
		return
	super._unhandled_input(event)

func set_view(index: int) -> void:
	super.set_view(index)
	if index==2:
		camera.size = 9.5
	if index in [0,3]:
		camera.fov = 24
		camera.position = Vector3(3.0,1.8,-4.8) if index==0 else Vector3(-3.0,1.8,4.8)
		camera.look_at(Vector3(0,.48,0))
		distance = camera.position.distance_to(Vector3(0,.48,0))
		yaw = atan2(camera.position.x,camera.position.z)
		pitch = asin((camera.position.y-.48)/distance)
