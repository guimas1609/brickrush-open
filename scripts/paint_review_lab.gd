extends "res://scripts/lens_lab.gd"

var paint_review: RefCounted
var review_enabled := true

func _ready() -> void:
	super._ready()
	lab_banner.text = "REVISÃO — LUZ ANTERIOR + VERNIZ DO CARRO\nL compara revisão · poças preservadas · controle Xbox/GameSir para J1"
	DisplayServer.window_set_title("P16.4 / C19.4 — revisão de pintura e reflexos")

func start_session(player_name: String, two_players: bool = false) -> void:
	if started:
		return
	super.start_session(player_name, two_players)
	paint_review = preload("res://scripts/paint_review.gd").new()
	paint_review.configure(self)
	set_review(true)
	DisplayServer.window_set_title("P16.4 / C19.4 — revisão de pintura e reflexos")

func set_review(value: bool) -> void:
	review_enabled = value
	if paint_review:
		paint_review.apply(value)
	if lighting_label:
		lighting_label.text = "L: comparar · " + ("LUZ ANTERIOR + VERNIZ" if value else "VERSÃO ANTERIOR — etapa 5")

func _unhandled_key_input(event: InputEvent) -> void:
	if started and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_L:
		set_review(not review_enabled)
		get_viewport().set_input_as_handled()
	else:
		super._unhandled_key_input(event)
