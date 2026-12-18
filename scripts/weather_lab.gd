extends "res://scripts/modern_duel.gd"

var weather_index := 0
var weather_picker: OptionButton
var weather_controller: RefCounted
var previous_world: World3D
@export_range(1,3) var visual_stage := 3
var weather_profiles: Array[WeatherProfile] = [preload("res://resources/weather_rain.tres"),preload("res://resources/weather_sun.tres")]

func _ready() -> void:
	# Atlas settings are consumed when a World3D/scenario is created, not
	# when a probe is added. The root world may predate reference_stage._init.
	# Build one explicit shared world before either vehicle or map is built.
	ProjectSettings.set_setting("rendering/reflections/reflection_atlas/reflection_size",256)
	ProjectSettings.set_setting("rendering/reflections/reflection_atlas/reflection_count",6)
	# Keep the former scenario alive until queued viewport detach commands
	# have completed (also needed by the offscreen acceptance harness).
	previous_world = get_world_3d()
	# Subviewports must reference this actual world, not an unused base
	# world hidden underneath a viewport's own-world duplicate.
	get_viewport().own_world_3d = false
	get_viewport().world_3d = World3D.new()
	get_viewport().msaa_3d = Viewport.MSAA_2X
	super._ready()
	var column: VBoxContainer = menu.find_children("*","VBoxContainer",true,false)[0]
	var label := Label.new()
	label.text = "Clima — apenas visual e ambiência; mesma pilotagem"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(label)
	column.move_child(label,2)
	weather_picker = OptionButton.new()
	weather_picker.add_item("Chuva — pista molhada e postes acesos")
	weather_picker.add_item("Sol — tarde clara e pista seca")
	weather_picker.select(weather_index)
	weather_picker.custom_minimum_size.y = 46
	weather_picker.item_selected.connect(func(index: int) -> void: weather_index=index)
	column.add_child(weather_picker)
	column.move_child(weather_picker,3)
	lab_banner.text = "LABORATÓRIO SOL E CHUVA\nP16.4 / C19.4 · qualidade automática para uma ou duas telas"
	DisplayServer.window_set_title("Laboratório Sol e Chuva — escolha o clima")

func start_session(player_name: String, two_players: bool = false) -> void:
	if started:
		return
	super.start_session(player_name,two_players)
	weather_controller = preload("res://scripts/weather_controller.gd").new()
	weather_controller.configure(self)
	apply_weather()

func _use_rain_ambience() -> bool:
	# Avoid even a brief rain sound while the dry scene is being assembled.
	return weather_profiles[weather_index].rainy

func apply_weather() -> void:
	if weather_controller:
		weather_controller.apply_profile(weather_profiles[weather_index],visual_stage)
		DisplayServer.window_set_title("Laboratório — "+weather_profiles[weather_index].display_name+" / "+roster[0].prototype_name+" + "+roster[1].prototype_name)

func set_refined(value: bool) -> void:
	if not weather_controller:
		super.set_refined(value)
	else:
		refined = value
		apply_weather()

func set_review(value: bool) -> void:
	if not weather_controller:
		super.set_review(value)
	else:
		review_enabled = value
		apply_weather()

func set_warm(value: bool) -> void:
	if not weather_controller:
		super.set_warm(value)
	else:
		warm_enabled = value
		apply_weather()

func set_spray(value: bool) -> void:
	super.set_spray(value)
	if weather_controller:
		weather_controller.apply_effects()
		weather_controller.update_labels()

func set_lens(value: bool) -> void:
	super.set_lens(value)
	if weather_controller:
		weather_controller.apply_effects()
		weather_controller.update_labels()

func set_scenery(value: bool) -> void:
	super.set_scenery(value)
	apply_weather()
