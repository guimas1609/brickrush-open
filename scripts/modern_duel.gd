extends "res://scripts/paint_review_lab.gd"

var warm_grade: RefCounted
var warm_enabled := true
var color_label: Label
var audio_driver: Node
var reference_enabled := true
var audio_label: Label
var audio_refinement := true

func _init() -> void:
	roster = [preload("res://resources/p164_identity.tres"), preload("res://resources/c194_identity.tres")]

func _ready() -> void:
	super._ready()
	lab_banner.text = "P16.4 × C19.4 — TESTE EM PISTA\nOlhar: analógico direito ou botão direito + mouse · F6 compara cor"
	DisplayServer.window_set_title("P16.4 / C19.4 — Teste em pista")

func start_session(player_name: String, two_players: bool = false) -> void:
	if started:
		return
	super.start_session(player_name, two_players)
	warm_grade = preload("res://scripts/warm_grade.gd").new()
	warm_grade.configure(self)
	var canvas := CanvasLayer.new()
	canvas.layer = 5
	add_child(canvas)
	color_label = Label.new()
	color_label.position = Vector2(22, 216)
	color_label.add_theme_font_size_override("font_size", 15)
	color_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	color_label.add_theme_constant_override("shadow_offset_x", 1)
	color_label.add_theme_constant_override("shadow_offset_y", 1)
	canvas.add_child(color_label)
	set_warm(true)
	for child: Node in get_children():
		if child.get_script() == preload("res://scripts/engine_sound.gd"):
			audio_driver = child
	audio_label = Label.new()
	audio_label.position = Vector2(22, 242)
	audio_label.add_theme_font_size_override("font_size", 15)
	audio_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	audio_label.add_theme_constant_override("shadow_offset_x", 1)
	audio_label.add_theme_constant_override("shadow_offset_y", 1)
	canvas.add_child(audio_label)
	set_reference_audio(true)
	DisplayServer.window_set_title("P16.4 / C19.4 — Teste em pista")

func set_warm(value: bool) -> void:
	warm_enabled = value
	if warm_grade:
		warm_grade.apply(value)
	if color_label:
		color_label.text = "F6: cor " + ("QUENTE SUAVE" if value else "NEUTRA") + " · olhar J1: analógico direito / botão direito + mouse"

func _unhandled_key_input(event: InputEvent) -> void:
	if started and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_F6, KEY_F7, KEY_F8]:
		if event.physical_keycode == KEY_F6:
			set_warm(not warm_enabled)
		elif event.physical_keycode == KEY_F7:
			set_reference_audio(not reference_enabled)
		else:
			set_audio_refinement(not audio_refinement)
		get_viewport().set_input_as_handled()
	else:
		super._unhandled_key_input(event)

func set_reference_audio(value: bool) -> void:
	reference_enabled = value
	if audio_driver:
		audio_driver.request_reference(value)
	if audio_label:
		audio_label.text = "F7: " + (("REFERÊNCIA · F8: " + ("REFINADO" if audio_refinement else "BASE APROVADA")) if value else "ANTERIOR — V12 gravado · F8 reservado à referência")

func set_audio_refinement(value: bool) -> void:
	audio_refinement = value
	if audio_driver:
		audio_driver.request_refinement(value)
	if audio_label:
		audio_label.text = "F7: " + (("REFERÊNCIA · F8: " + ("REFINADO" if value else "BASE APROVADA")) if reference_enabled else "ANTERIOR — V12 gravado · F8 reservado à referência")
