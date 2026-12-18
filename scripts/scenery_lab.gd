extends "res://scripts/water_lab.gd"

var scenery_enabled: bool = true
var scenery_pass: Node3D
var scenery_label: Label

func _ready() -> void:
	super._ready()
	lab_banner.text = "LABORATÓRIO · ETAPA 4 — AMBIENTAÇÃO\nT compara cenário · G água · L luz · B piso · C/End câmeras"
	DisplayServer.window_set_title("Laboratório — ambientação / etapa 4")

func start_session(player_name: String, two_players: bool = false) -> void:
	if started:
		return
	super.start_session(player_name, two_players)
	scenery_pass = preload("res://scripts/scenery_refinement.gd").new()
	scenery_pass.name = "SceneryRefinement"
	scenery_pass.session = self
	add_child(scenery_pass)
	var canvas := CanvasLayer.new()
	canvas.layer = 5
	add_child(canvas)
	scenery_label = Label.new()
	scenery_label.position = Vector2(22, 158)
	scenery_label.add_theme_font_size_override("font_size", 15)
	scenery_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	scenery_label.add_theme_constant_override("shadow_offset_x", 1)
	scenery_label.add_theme_constant_override("shadow_offset_y", 1)
	canvas.add_child(scenery_label)
	set_scenery(true)
	DisplayServer.window_set_title("Laboratório — ambientação / etapa 4")

func set_scenery(value: bool) -> void:
	scenery_enabled = value
	if scenery_pass:
		scenery_pass.set_enabled(value)
	if scenery_label:
		scenery_label.text = "T: comparar cenário · " + ("ETAPA 4 — vegetação e circuito" if value else "ANTERIOR — etapa 3")
	# Bounded one-shot recapture, no per-frame or moving reflection probe.
	if lighting_pass:
		for i: int in range(lighting_pass.probes.size()):
			lighting_pass.probes[i].position = lighting_pass.probe_origins[i] + Vector3(0.001 if lighting_enabled else 0, 0, 0.002 if value else 0)

func _unhandled_key_input(event: InputEvent) -> void:
	if started and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_T:
		set_scenery(not scenery_enabled)
		get_viewport().set_input_as_handled()
	else:
		super._unhandled_key_input(event)
