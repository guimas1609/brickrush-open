extends Node

# Shared launch choices.  Keeping this tiny autoload avoids duplicating the
# vehicle roster or changing the materials owned by either circuit.
var selected_map := "rio"
var selected_weather := "sun"
var selected_car := 3
var selected_mode := "arena"
var selected_rules := "normal"
var explosion_enabled := true
var ghost_enabled := true
var reverse_track := false
var selected_laps := 3
var launched_from_menu := false
var online_lobby: Node
var online_race_info: Dictionary = {}
var return_to_online_lobby := false

const CAR_PATHS := [
	"res://resources/p163_identity.tres",
	"res://resources/p164_identity.tres",
	"res://resources/c194_identity.tres",
	"res://resources/p16lego_identity.tres",
	"res://resources/c19lego_identity.tres",
	"res://resources/p163lego_identity.tres",
	"res://resources/mototaxi_identity.tres",
	"res://resources/stock27_identity.tres",
	"res://resources/stock46_identity.tres",
	"res://resources/stock88_identity.tres",
	"res://resources/bluegt_identity.tres",
]

func identities() -> Array[PrototypeIdentity]:
	var result: Array[PrototypeIdentity] = []
	for path: String in CAR_PATHS: result.append(load(path) as PrototypeIdentity)
	return result

func index_for(car_id: String) -> int:
	return CAR_PATHS.find("res://resources/"+car_id+"_identity.tres")

func selected_identity() -> PrototypeIdentity:
	var original := load(CAR_PATHS[clampi(selected_car, 0, CAR_PATHS.size() - 1)]) as PrototypeIdentity
	var result := original.duplicate(true) as PrototypeIdentity
	if selected_car == index_for("p16lego") and garage_saved:
		result.primary = garage_primary; result.accent = garage_accent
		result.pilot_suit = garage_suit; result.pilot_helmet = garage_helmet
		result.garage_tire_color = garage_tire; result.garage_helmet_style = garage_helmet_style
		result.garage_gradient_enabled = garage_gradient_enabled; result.garage_gradient_end = garage_gradient_end
		result.garage_nickname = garage_nickname; result.garage_text_color = garage_text_color
		result.garage_text_offset = garage_text_offset; result.garage_text_scale = garage_text_scale
		result.garage_icon_path = garage_icon_path; result.garage_roof_accessory = garage_roof_accessory; result.garage_fire = garage_fire
	if selected_car == index_for("mototaxi") and mototaxi_garage_saved:
		result.primary = mototaxi_primary
		result.accent = mototaxi_accent
		result.pilot_suit = mototaxi_suit
		result.pilot_helmet = mototaxi_helmet
		result.pilot_outfit = mototaxi_outfit
		result.garage_tire_color = mototaxi_tire
	return result

func rio_weather_index() -> int:
	match selected_weather:
		"rain": return 1
		"night": return 2
		_: return 0


const SETTINGS_PATH := "user://player_settings.cfg"
var volume := 1.0
var music_volume := 1.0
var crowd_volume := 1.0
# 0: Simples, 1: Equilibrado, 2: Alto.
var graphics_quality := 2
const RESOLUTIONS := [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]
var resolution_index := 1
var input_bindings: Dictionary = {}
var garage_gradient_enabled := false
var garage_gradient_end := Color("1463ce")
var garage_suit := Color("c43339")
var garage_helmet := Color("f4f4ed")
var garage_tire := Color("1b1c20")
var garage_helmet_style := 0
var garage_icon_path := ""
var garage_roof_accessory := 0
var garage_fire := false
var garage_saved := false
var garage_primary := Color(0.52, 0.018, 0.035)
var garage_accent := Color(0.045, 0.05, 0.06)
var garage_nickname := ""
var garage_text_color := Color.WHITE
var garage_text_offset := 0.0
var garage_text_scale := 1.0
var mototaxi_garage_saved := false
var mototaxi_primary := Color("d71926")
var mototaxi_accent := Color("171c22")
var mototaxi_suit := Color("171c22")
var mototaxi_helmet := Color("f4f1e8")
var mototaxi_tire := Color("15191e")
var mototaxi_outfit := 0

func _ready() -> void:
	var settings := ConfigFile.new()
	if settings.load(SETTINGS_PATH) == OK:
		volume = clampf(float(settings.get_value("audio", "volume", 1.0)), 0.0, 1.0)
		music_volume = clampf(float(settings.get_value("audio", "music_volume", 1.0)), 0.0, 1.0)
		crowd_volume = clampf(float(settings.get_value("audio", "crowd_volume", 1.0)), 0.0, 1.0)
		graphics_quality = clampi(int(settings.get_value("video", "quality", 2)), 0, 2)
		resolution_index = clampi(int(settings.get_value("video", "resolution", 1)), 0, RESOLUTIONS.size() - 1)
		var saved: Variant = settings.get_value("controls", "bindings", {})
		if saved is Dictionary: input_bindings = saved
		garage_saved = bool(settings.get_value("garage", "saved", false))
		garage_gradient_enabled = bool(settings.get_value("garage", "gradient_enabled", false))
		garage_gradient_end = settings.get_value("garage", "gradient_end", garage_gradient_end)
		garage_suit = settings.get_value("garage", "suit", garage_suit)
		garage_helmet = settings.get_value("garage", "helmet", garage_helmet)
		garage_tire = settings.get_value("garage", "tire", garage_tire)
		garage_helmet_style = clampi(int(settings.get_value("garage", "helmet_style", 0)), 0, 5)
		garage_icon_path = str(settings.get_value("garage", "icon_path", ""))
		garage_roof_accessory = clampi(int(settings.get_value("garage", "roof_accessory", 0)), 0, 3)
		garage_fire = bool(settings.get_value("garage", "fire", false))
		garage_primary = settings.get_value("garage", "primary", garage_primary)
		garage_accent = settings.get_value("garage", "accent", garage_accent)
		garage_nickname = str(settings.get_value("garage", "nickname", ""))
		garage_text_color = settings.get_value("garage", "text_color", Color.WHITE)
		garage_text_offset = clampf(float(settings.get_value("garage", "text_offset", 0.0)), -0.25, 0.25)
		garage_text_scale = clampf(float(settings.get_value("garage", "text_scale", 1.0)), 0.7, 1.4)
		mototaxi_garage_saved = bool(settings.get_value("garage_mototaxi", "saved", false))
		mototaxi_primary = settings.get_value("garage_mototaxi", "bike", mototaxi_primary)
		mototaxi_accent = settings.get_value("garage_mototaxi", "accent", mototaxi_accent)
		mototaxi_suit = settings.get_value("garage_mototaxi", "suit", mototaxi_suit)
		mototaxi_helmet = settings.get_value("garage_mototaxi", "helmet", mototaxi_helmet)
		mototaxi_tire = settings.get_value("garage_mototaxi", "tire", mototaxi_tire)
		mototaxi_outfit = clampi(int(settings.get_value("garage_mototaxi", "outfit", 0)), 0, 1)
	_ensure_audio_buses()
	_apply_volume()
	_apply_audio_levels()
	call_deferred("apply_display_resolution")

func _save_settings() -> void:
	var settings := ConfigFile.new()
	settings.set_value("audio", "volume", volume)
	settings.set_value("audio", "music_volume", music_volume)
	settings.set_value("audio", "crowd_volume", crowd_volume)
	settings.set_value("video", "quality", graphics_quality)
	settings.set_value("video", "resolution", resolution_index)
	settings.set_value("controls", "bindings", input_bindings)
	settings.set_value("garage", "saved", garage_saved)
	settings.set_value("garage", "gradient_enabled", garage_gradient_enabled); settings.set_value("garage", "gradient_end", garage_gradient_end)
	settings.set_value("garage", "suit", garage_suit); settings.set_value("garage", "helmet", garage_helmet)
	settings.set_value("garage", "tire", garage_tire); settings.set_value("garage", "helmet_style", garage_helmet_style)
	settings.set_value("garage", "icon_path", garage_icon_path); settings.set_value("garage", "roof_accessory", garage_roof_accessory); settings.set_value("garage", "fire", garage_fire)
	settings.set_value("garage", "primary", garage_primary); settings.set_value("garage", "accent", garage_accent)
	settings.set_value("garage", "nickname", garage_nickname); settings.set_value("garage", "text_color", garage_text_color)
	settings.set_value("garage", "text_offset", garage_text_offset); settings.set_value("garage", "text_scale", garage_text_scale)
	settings.set_value("garage_mototaxi", "saved", mototaxi_garage_saved)
	settings.set_value("garage_mototaxi", "bike", mototaxi_primary); settings.set_value("garage_mototaxi", "accent", mototaxi_accent)
	settings.set_value("garage_mototaxi", "suit", mototaxi_suit); settings.set_value("garage_mototaxi", "helmet", mototaxi_helmet)
	settings.set_value("garage_mototaxi", "tire", mototaxi_tire)
	settings.set_value("garage_mototaxi", "outfit", mototaxi_outfit)
	var error := settings.save(SETTINGS_PATH)
	if error != OK: push_warning("Não foi possível salvar as opções: %s" % error)

func set_volume(value: float) -> void:
	volume = clampf(value, 0.0, 1.0)
	_apply_volume()
	_save_settings()

func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	_apply_audio_levels()
	_save_settings()

func set_crowd_volume(value: float) -> void:
	crowd_volume = clampf(value, 0.0, 1.0)
	_apply_audio_levels()
	_save_settings()

func _ensure_audio_buses() -> void:
	for bus_name: String in ["Music", "Crowd"]:
		if AudioServer.get_bus_index(bus_name) >= 0: continue
		AudioServer.add_bus()
		var index := AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, "Master")

func _apply_audio_levels() -> void:
	_ensure_audio_buses()
	_apply_audio_bus_level("Music", music_volume)
	_apply_audio_bus_level("Crowd", crowd_volume)

func _apply_audio_bus_level(bus_name: String, level: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0: return
	AudioServer.set_bus_mute(index, level <= 0.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(level, 0.001)))

func _apply_volume() -> void:
	var master := AudioServer.get_bus_index("Master")
	if master >= 0:
		AudioServer.set_bus_mute(master, volume <= 0.0)
		AudioServer.set_bus_volume_db(master, linear_to_db(maxf(volume, 0.001)))

func set_graphics_quality(value: int) -> void:
	graphics_quality = clampi(value, 0, 2)
	_save_settings()

func set_resolution(value: int) -> void:
	resolution_index = clampi(value, 0, RESOLUTIONS.size() - 1)
	apply_display_resolution()
	_save_settings()

func apply_display_resolution() -> void:
	if DisplayServer.get_name() == "headless" or OS.has_feature("web"): return
	var window := get_window()
	var desired: Vector2i = RESOLUTIONS[resolution_index]
	if window.mode == Window.MODE_WINDOWED:
		window.size = desired
		window.scaling_3d_scale = 1.0
	else:
		var screen_size := DisplayServer.screen_get_size(window.current_screen)
		window.scaling_3d_scale = clampf(minf(float(desired.x) / maxf(1, screen_size.x), float(desired.y) / maxf(1, screen_size.y)), 0.25, 1.0)

func apply_graphics(viewport: Viewport, cockpit := false, lightweight := false) -> void:
	var quality := mini(graphics_quality, 1) if lightweight else graphics_quality
	viewport.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][quality]
	viewport.use_taa = quality > 0 and not cockpit and not lightweight

func apply_shadow_quality(lightweight := false) -> void:
	RenderingServer.directional_shadow_atlas_set_size(2048 if lightweight else [2048, 2048, 4096][graphics_quality], false)


func set_input_binding(action: String, kind: String, code: int) -> void:
	if not input_bindings.has(action): input_bindings[action] = {}
	input_bindings[action][kind] = code
	apply_input_bindings()
	_save_settings()

func apply_input_bindings() -> void:
	for action in input_bindings:
		if not InputMap.has_action(action) or not input_bindings[action] is Dictionary: continue
		for kind in input_bindings[action]:
			if kind not in ["key", "button"]: continue
			for event in InputMap.action_get_events(action):
				if (kind == "key" and event is InputEventKey) or (kind == "button" and (event is InputEventJoypadButton or event is InputEventJoypadMotion)):
					InputMap.action_erase_event(action, event)
			if kind == "key":
				var key := InputEventKey.new(); key.physical_keycode = int(input_bindings[action][kind]); InputMap.action_add_event(action, key)
			else:
				var button := InputEventJoypadButton.new(); button.button_index = int(input_bindings[action][kind]); button.device = -1; InputMap.action_add_event(action, button)

func clear_input_bindings() -> void:
	input_bindings.clear()
	_save_settings()

func save_garage(primary: Color, accent: Color, nickname: String, text_color: Color, offset: float, size: float) -> void:
	garage_primary = primary; garage_accent = accent; garage_nickname = nickname.strip_edges().left(16)
	garage_text_color = text_color; garage_text_offset = clampf(offset, -0.25, 0.25); garage_text_scale = clampf(size, 0.7, 1.4)
	garage_saved = true; _save_settings()

func save_mototaxi_garage(bike: Color, bike_accent: Color, suit: Color, helmet_color: Color, tire_color: Color) -> void:
	mototaxi_primary = bike; mototaxi_accent = bike_accent; mototaxi_suit = suit
	mototaxi_helmet = helmet_color; mototaxi_tire = tire_color
	mototaxi_garage_saved = true
	_save_settings()
