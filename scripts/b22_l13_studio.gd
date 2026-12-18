extends "res://scripts/technic_f1_studio.gd"
func create_model() -> Node3D:
	var profile: PrototypeIdentity=preload("res://resources/l13_identity.tres") if c19 else preload("res://resources/b22_identity.tres")
	var result: Node3D=profile.model_script.new()
	result.identity=profile
	return result
func _ready() -> void:
	super._ready()
	DisplayServer.window_set_title("B22 / L13 — Estúdio Technic")
	for item: Node in find_children("*","Label",true,false):
		if item.text.begins_with("Tab:"): item.text="Tab: B22 / L13 · 1–5 vistas · E: demonstrar escapamentos B22"
func set_view(index: int) -> void:
	super.set_view(index)
	if index in [0,3]:
		camera.projection=Camera3D.PROJECTION_ORTHOGONAL
		camera.size=4.5
		camera.position=Vector3(4,2.4,-6) if index==0 else Vector3(4,2.4,6)
		camera.look_at(Vector3(0,.55,0))
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode==KEY_V: return
		if event.physical_keycode==KEY_E and is_instance_valid(model.exhaust):
			model.exhaust.trigger_burst()
			return
	super._unhandled_input(event)
