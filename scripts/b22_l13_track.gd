extends "res://scripts/technic_f1_track.gd"
func _init() -> void:
	roster=[preload("res://resources/b22_identity.tres"),preload("res://resources/l13_identity.tres")]
func _ready() -> void:
	super._ready()
	mode_picker.select(0)
	lab_banner.text="B22 × L13 · TECHNIC\nBandeiras flexíveis · rodas especiais · Sol / Chuva"
	DisplayServer.window_set_title("B22 / L13 — escolha seu carro")
	for button: Node in menu.find_children("*","Button",true,false):
		if button.text.begins_with("B22"): button.text="B22 — verde, preto e dourado"
		elif button.text.begins_with("L13"): button.text="L13 — vermelho e amarelo"
func apply_weather() -> void:
	super.apply_weather()
	DisplayServer.window_set_title("B22 / L13 — "+weather_profiles[weather_index].display_name)
