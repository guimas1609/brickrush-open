extends "res://scripts/lighting_lab.gd"

var spray_enabled: bool = true
var tire_sprays: Array[Node3D] = []
var water_label: Label

func _ready() -> void:
	super._ready()
	lab_banner.text = "LABORATÓRIO · ETAPA 3 — ÁGUA EM MOVIMENTO\nG compara spray · L compara luz · B compara piso · sem gotas na lente"
	DisplayServer.window_set_title("Laboratório — água em movimento / etapa 3")

func start_session(player_name: String, two_players: bool = false) -> void:
	if started:
		return
	super.start_session(player_name, two_players)
	var legacy := get_node("DrivingEffects")
	legacy.clear_trails()
	legacy.set_process(false)
	for vehicle: RacingCar in [car, opponent]:
		var spray := preload("res://scripts/tire_water_spray.gd").new()
		spray.name = "TireSpray" + str(tire_sprays.size() + 1)
		spray.car = vehicle
		spray.quality_scale = 0.75 if two_players else 1.0
		add_child(spray)
		tire_sprays.append(spray)
	var canvas := CanvasLayer.new()
	canvas.layer = 5
	add_child(canvas)
	water_label = Label.new()
	water_label.position = Vector2(22, 130)
	water_label.add_theme_font_size_override("font_size", 15)
	water_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	water_label.add_theme_constant_override("shadow_offset_x", 1)
	water_label.add_theme_constant_override("shadow_offset_y", 1)
	canvas.add_child(water_label)
	set_spray(true)
	DisplayServer.window_set_title("Laboratório — água em movimento / etapa 3")

func set_spray(value: bool) -> void:
	spray_enabled = value
	for spray: Node3D in tire_sprays:
		spray.set_enabled(value)
	if water_label:
		water_label.text = "G: comparar água · " + ("SPRAY ATIVO — sem gotas na lente" if value else "ANTERIOR — sem spray")

func _unhandled_key_input(event: InputEvent) -> void:
	if started and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_G:
		set_spray(not spray_enabled)
		get_viewport().set_input_as_handled()
	else:
		super._unhandled_key_input(event)
