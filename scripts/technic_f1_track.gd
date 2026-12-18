extends "res://scripts/p163_track.gd"
func _init() -> void:
	roster = [preload("res://resources/p164_identity.tres"),preload("res://resources/c194_identity.tres")]
func _ready() -> void:
	super._ready()
	lab_banner.text = "P16.4 × C19.4 · LEGO TECHNIC\nSol / Chuva · mesma pilotagem · IA ou dois jogadores"
	DisplayServer.window_set_title("P16.4 / C19.4 — escolha seu carro e clima")
	for button: Node in menu.find_children("*","Button",true,false):
		if button.text.begins_with("P16.4"):
			button.text = "P16.4 — Vermelho e preto"
		elif button.text.begins_with("C19.4"):
			button.text = "C19.4 — Azul e amarelo"
func apply_weather() -> void:
	super.apply_weather()
	DisplayServer.window_set_title("P16.4 / C19.4 — "+weather_profiles[weather_index].display_name)
