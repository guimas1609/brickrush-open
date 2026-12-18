extends "res://scripts/wet_track_lab.gd"

var lighting_enabled: bool = true
var lighting_pass: RefCounted
var lighting_label: Label

func _ready() -> void:
	super._ready()
	lab_banner.text = "LABORATÓRIO · ETAPA 2 — LUZ, SOMBRAS E REFLEXOS\nL compara iluminação · B compara piso · três câmeras por jogador"
	DisplayServer.window_set_title("Laboratório — iluminação / etapa 2")

func start_session(player_name: String, two_players: bool = false) -> void:
	if started:
		return
	super.start_session(player_name, two_players)
	lighting_pass = preload("res://scripts/lighting_refinement.gd").new()
	lighting_pass.configure(self)
	var canvas := CanvasLayer.new()
	canvas.layer = 5
	add_child(canvas)
	lighting_label = Label.new()
	lighting_label.position = Vector2(22, 102)
	lighting_label.add_theme_font_size_override("font_size", 15)
	lighting_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	lighting_label.add_theme_constant_override("shadow_offset_x", 1)
	lighting_label.add_theme_constant_override("shadow_offset_y", 1)
	canvas.add_child(lighting_label)
	set_lighting(true)
	DisplayServer.window_set_title("Laboratório — iluminação / etapa 2")

func set_lighting(enabled: bool) -> void:
	lighting_enabled = enabled
	if lighting_pass:
		lighting_pass.apply(enabled)
	if lighting_label:
		lighting_label.text = "L: comparar luz · " + ("ETAPA 2" if enabled else "ANTERIOR — etapa 1")

func _unhandled_key_input(event: InputEvent) -> void:
	if started and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_L:
		set_lighting(not lighting_enabled)
		get_viewport().set_input_as_handled()
	else:
		super._unhandled_key_input(event)
