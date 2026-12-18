extends "res://scripts/weather_lab.gd"

func _init() -> void:
	roster = [preload("res://resources/p163_identity.tres"),preload("res://resources/p163lego_identity.tres")]

func _ready() -> void:
	super._ready()
	# Accumulate soft-shadow samples across frames instead of exposing the
	# stochastic filter pattern on the road and bodywork.
	get_viewport().use_taa = true
	lab_banner.text = "P16.3 / P16.3 LEGO — AVALIAÇÃO EM PISTA\nSol / Chuva · física, controles e áudio preservados"
	DisplayServer.window_set_title("P16.3 / P16.3 LEGO — escolha seu carro e clima")

func apply_weather() -> void:
	super.apply_weather()
	if weather_controller:
		DisplayServer.window_set_title("P16.3 / P16.3 LEGO — "+weather_profiles[weather_index].display_name)

func _build_split_screen() -> void:
	super._build_split_screen()
	for viewport: SubViewport in split_views:
		viewport.use_taa = true
