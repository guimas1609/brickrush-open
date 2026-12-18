extends Node3D

signal lap_completed(number: int, seconds: float)

const CROWD_VOLUME_DB := 0.0

var car: RacingCar
var track: RacingTrack
var cameras: RacingCameras
var hud: Label
var speed_label: Label
var message: Label
var lap: int = 0
var expected_checkpoint: int = 0
var lap_running: bool = false
var elapsed: float = 0.0
var best: float = INF
var last_lap: float = 0.0
var damage_message: String = "Carro íntegro"
var off_track_seconds: float = 0.0
var pause_menu: CanvasLayer
var race_audio: AudioStreamPlayer3D
var engine_sound

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DriverInput.configure()
	_build_environment()
	GameSelection.apply_graphics(get_viewport(), false, _use_lightweight_rendering())
	GameSelection.apply_shadow_quality(_use_lightweight_rendering())
	track = _create_track()
	track.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(track)
	_on_track_ready()
	if GameSelection.reverse_track: track.enable_reverse()
	track._build_segment_grid()
	track.checkpoint_crossed.connect(_on_checkpoint)
	_setup_race_audio()
	car = preload("res://scenes/f1_car.tscn").instantiate() as RacingCar
	_configure_car_geometry(car)
	car.build_default_visuals = not _use_prototype_visuals()
	car.transform = track.spawn_transform()
	car.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(car)
	if not _use_prototype_visuals():
		preload("res://scripts/reference_car.gd").build(car)
		car.add_child(preload("res://scripts/cockpit.gd").new())
	car.part_detached.connect(func(id: String) -> void: damage_message = "Dano: " + ("asa dianteira" if id == "front_wing" else "asa traseira"))
	cameras = RacingCameras.new()
	cameras.car = car
	cameras.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(cameras)
	engine_sound = preload("res://scripts/engine_sound.gd").new()
	engine_sound.car = car
	engine_sound.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(engine_sound)
	engine_sound.call("add_v12_profile")
	var effects_audio := preload("res://scripts/arcade_effect_audio.gd").new()
	effects_audio.engine_sound = engine_sound
	add_child(effects_audio)
	_build_hud()
	_build_pause_menu()

func _setup_race_audio() -> void:
	var checkpoint := track.get_node_or_null("Generated/Checkpoint0") as Node3D
	if not is_instance_valid(checkpoint):
		return
	var stream := _load_mp3_source("res://musica jogo/efeito sonoro torcida 1.mp3")
	if not is_instance_valid(stream):
		return
	stream.loop = true
	race_audio = AudioStreamPlayer3D.new()
	race_audio.name = "CheckpointCrowdLoop"
	race_audio.stream = stream
	race_audio.bus = "Crowd"
	race_audio.volume_db = CROWD_VOLUME_DB
	race_audio.max_distance = 650.0
	race_audio.unit_size = 195.0
	race_audio.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	race_audio.process_mode = Node.PROCESS_MODE_PAUSABLE
	track.add_child(race_audio)
	race_audio.global_position = checkpoint.global_position
	race_audio.play()

func _load_mp3_source(path: String) -> AudioStreamMP3:
	if ResourceLoader.exists(path, "AudioStreamMP3"):
		var imported := load(path) as AudioStreamMP3
		if is_instance_valid(imported):
			return imported.duplicate() as AudioStreamMP3
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var stream := AudioStreamMP3.new()
	stream.data = file.get_buffer(file.get_length())
	return stream

func _use_lightweight_rendering() -> bool:
	return false

func _create_track() -> RacingTrack:
	return preload("res://scenes/test_track.tscn").instantiate() as RacingTrack

func _on_track_ready() -> void:
	pass

func _start_online_race() -> void:
	if GameSelection.selected_mode == "online" and is_instance_valid(GameSelection.online_lobby):
		var online := preload("res://scripts/online_race_test.gd").new()
		online.name = "OnlineRaceTest"
		online.session = self
		add_child(online)

func _add_driving_effects() -> Node:
	var effects := preload("res://scripts/driving_effects.gd").new()
	effects.car = car
	effects.cameras = cameras
	effects.wetness = 0.0
	add_child(effects)
	# Prototype circuits share the same speed feedback as Rio; each effect is
	# attached to its active viewport so split-screen remains isolated.
	if _use_prototype_visuals():
		for child in car.get_children():
			if child is PrototypeAssembly and is_instance_valid(child.model):
				var effect := preload("res://scripts/rio_motion.gd").new()
				effect.car = car
				effect.rig = cameras
				effect.model = child.model
				effect.target_viewport = get_viewport()
				add_child(effect)
				return effect
	return null

func _configure_car_geometry(_vehicle: RacingCar) -> void:
	pass

func _use_prototype_visuals() -> bool:
	return false

func _build_environment() -> void:
	var environment := WorldEnvironment.new()
	var settings := Environment.new()
	settings.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("537c9c")
	sky_material.sky_horizon_color = Color("c5cdd0")
	sky_material.ground_horizon_color = Color("a7b2b3")
	sky_material.sky_curve = 0.22
	sky.sky_material = sky_material
	settings.sky = sky
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = Color("d0dfef")
	settings.ambient_light_energy = 0.42
	settings.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	settings.fog_enabled = true
	settings.fog_light_color = Color("b5c1c5")
	settings.fog_density = 0.00065
	settings.fog_sky_affect = 0.12
	environment.environment = settings
	add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -50, 0)
	sun.light_color = Color("fff4de")
	sun.light_energy = 1.05
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 180
	add_child(sun)

func _build_hud() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	if GameSelection.selected_mode != "local": preload("res://scripts/track_record_strip.gd").attach(self, track)
	var minimap := preload("res://scripts/track_minimap.gd").new()
	minimap.name = "TrackMinimap"
	minimap.track = track
	minimap.player = car
	minimap.position = Vector2(20, 44)
	minimap.size = Vector2(220, 190)
	canvas.add_child(minimap)
	var panel := Panel.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_left = -260; panel.offset_right = -20; panel.offset_top = 44; panel.offset_bottom = 200
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel_style := StyleBoxFlat.new(); panel_style.bg_color = Color(0.025, 0.07, 0.13, 0.90); panel_style.set_corner_radius_all(12); panel_style.border_width_top = 4; panel_style.border_color = Color("f2aa35"); panel.add_theme_stylebox_override("panel", panel_style)
	canvas.add_child(panel)
	speed_label = Label.new(); speed_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); speed_label.offset_left = -242; speed_label.offset_right = -35; speed_label.offset_top = 52; speed_label.offset_bottom = 99; speed_label.add_theme_font_size_override("font_size", 32); speed_label.add_theme_color_override("font_color", Color("ffcb55")); canvas.add_child(speed_label)
	hud = Label.new(); hud.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); hud.offset_left = -242; hud.offset_right = -35; hud.offset_top = 103; hud.offset_bottom = 195; hud.add_theme_font_size_override("font_size", 17); canvas.add_child(hud)
	message = Label.new()
	message.position = Vector2(24, 640)
	message.add_theme_font_size_override("font_size", 18)
	canvas.add_child(message)


func _build_pause_menu() -> void:
	pause_menu = CanvasLayer.new()
	pause_menu.layer = 100
	pause_menu.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(pause_menu)
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.03, 0.06, 0.78)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_menu.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_menu.add_child(center)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 300
	column.add_theme_constant_override("separation", 12)
	center.add_child(column)
	var title := Label.new()
	title.text = "PAUSADO"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	column.add_child(title)
	for caption in ["Continuar", "Reiniciar", "Voltar ao menu"]:
		var button := Button.new()
		button.text = caption
		button.custom_minimum_size.y = 52
		column.add_child(button)
		if caption == "Continuar": button.pressed.connect(_resume_game)
		elif caption == "Reiniciar": button.pressed.connect(_restart_game)
		else: button.pressed.connect(_return_to_menu)
	pause_menu.hide()

func _resume_game() -> void:
	get_tree().paused = false
	pause_menu.hide()

func _restart_game() -> void:
	get_tree().paused = false
	GameSelection.launched_from_menu = true
	get_tree().reload_current_scene()

func _return_to_menu() -> void:
	get_tree().paused = false
	GameSelection.launched_from_menu = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _process(delta: float) -> void:
	if is_instance_valid(race_audio):
		var muted := is_instance_valid(engine_sound) and bool(engine_sound.get("muted"))
		race_audio.volume_db = -80.0 if muted else CROWD_VOLUME_DB
	if Input.is_action_just_pressed("fullscreen"):
		var window := get_window()
		window.mode = Window.MODE_WINDOWED if window.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		GameSelection.call_deferred("apply_display_resolution")
	if Input.is_action_just_pressed("pause"):
		if GameSelection.selected_mode == "online":
			pause_menu.visible = not pause_menu.visible
		else:
			get_tree().paused = not get_tree().paused
			pause_menu.visible = get_tree().paused
	if Input.is_action_just_pressed("reset_car") and not get_tree().paused:
		_reset()
	if not get_tree().paused and lap_running:
		elapsed += delta
	if not get_tree().paused:
		_update_fall_recovery(delta)
	var best_text := "--" if is_inf(best) else "%.2f s" % best
	car.set_meta("race_lap", lap)
	car.set_meta("race_total_laps", GameSelection.selected_laps)
	speed_label.text = "%03d km/h" % int(car.linear_velocity.length() * 3.6)
	var health_text := "%d / %d" % [car.durability, car.MAX_DURABILITY] if OS.has_feature("web") else "■".repeat(car.durability) + "□".repeat(car.MAX_DURABILITY - car.durability)
	var vehicle_label := "MOTO" if GameSelection.selected_car == GameSelection.index_for("mototaxi") else "CARRO"
	hud.text = "VOLTAS   %d\nMELHOR   %s\n%s     %s" % [lap, best_text, vehicle_label, health_text]
	message.text = ""

func _physics_process(delta: float) -> void:
	if get_tree().paused or not lap_running:
		return
	off_track_seconds = 0.0 if track.is_on_circuit(car.position) else off_track_seconds + delta
	if off_track_seconds > 0.25 and GameSelection.selected_mode == "training":
		damage_message = "Fora da pista"

func _reset() -> void:
	if _request_online_reset(): return
	var index: int = track.nearest_index(car.global_position)
	car.reset_to(track.road_transform(index))
	cameras.initialized = false
	off_track_seconds = 0
	damage_message = "Carro restaurado"

func _request_online_reset() -> bool:
	var online := get_node_or_null("OnlineRaceTest")
	if online == null or not online.authoritative or online.is_host: return false
	online.host_physics.request_reset()
	return true

func _update_fall_recovery(_delta: float) -> void:
	if car.position.y < -8.0:
		_reset()

func _on_checkpoint(index: int, forward: bool) -> void:
	if not forward:
		lap_running = false
		expected_checkpoint = 0
		return
	if index != expected_checkpoint:
		lap_running = false
		expected_checkpoint = 0
		if index != 0:
			return
	if index == 0:
		if lap_running:
			lap += 1
			last_lap = elapsed
			best = minf(best, elapsed)
			lap_completed.emit(lap, elapsed)
		elapsed = 0
		lap_running = true
	expected_checkpoint = (index + 1) % 5

