extends "res://scripts/session.gd"

func _use_prototype_visuals() -> bool:
	return true

func _ready() -> void:
	super._ready()
	var assembly := PrototypeAssembly.new()
	assembly.car = car
	assembly.identity = GameSelection.selected_identity()
	car.add_child(assembly)
	assembly.configure_camera(cameras)
	track.hide()
	# The circuit remains for timing signals; disable its collision in this scene.
	for body: Node in track.get_node("Generated").get_children():
		if body is CollisionObject3D:
			body.collision_layer = 0
	var floor_body := RacingGeometry.static_box(self, Vector3(240, 0.5, 500), Vector3(0, -0.25, 0), Color("35434c"))
	floor_body.set_meta("surface", preload("res://resources/asphalt.tres"))
	RacingGeometry.static_box(self, Vector3(240, 1.5, 1), Vector3(0, 0.75, -240), Color("df5846"))
	for z: int in range(-200, 201, 20):
		RacingGeometry.box(self, Vector3(2, 0.02, 0.3), Vector3(-43, 0.02, z), Color.WHITE)

func _on_checkpoint(_index: int, _forward: bool) -> void:
	pass
