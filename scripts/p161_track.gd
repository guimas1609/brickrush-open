extends "res://scripts/reference_stage.gd"

@export var prototype_identity: Resource = preload("res://resources/p163_identity.tres")
var p161: Node3D
var assembly: PrototypeAssembly

func _configure_car_geometry(vehicle: RacingCar) -> void:
	vehicle.geometry_length_scale = prototype_identity.length_scale

func _use_prototype_visuals() -> bool:
	return true

func _ready() -> void:
	super._ready()
	DisplayServer.window_set_title(prototype_identity.prototype_name+" — Teste em pista")
	assembly = PrototypeAssembly.new()
	assembly.car = car
	assembly.identity = prototype_identity
	car.add_child(assembly)
	p161 = assembly.model
	assembly.configure_camera(cameras)
	intro_seconds = 20
	var effects := get_node_or_null("DrivingEffects")
	if effects:
		effects.wetness = 0
		effects.clear_trails()
		if effects.speed_overlay:
			effects.speed_overlay.hide()

func _process(delta: float) -> void:
	super._process(delta)
	if is_instance_valid(assembly):
		assembly.cockpit_visible = cameras.cockpit_active
