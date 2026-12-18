extends "res://scripts/session.gd"

var map_picker: OptionButton
var monitor_pickers: Array[OptionButton]=[]
var race_toggle: CheckBox
var name_fields: Array[LineEdit]=[]
var player_names: Array[String]=["Jogador 1","Jogador 2"]
var monitor_ids: Array[int]=[0,1]
var separate_monitors:=false
var race_enabled:=false
var selected_map:=0
var started := false
var weather_index := 0
var weather_profiles: Array[WeatherProfile] = [preload("res://resources/weather_sun.tres"),preload("res://resources/weather_rain.tres"),preload("res://resources/weather_night.tres")]
var weather_controller: RefCounted
var menu: CanvasLayer
var weather_picker: OptionButton
var car_picker: OptionButton
var selected_car := 0
var mode_picker: OptionButton
var second_picker: OptionButton
var duo: Node
var motion_preset:=0
var motion_effects: Array[Node]=[]
var interlagos_puddle_mask: Variant
var audio_picker: OptionButton
var audio_preset:=0
var engine_voices: Array[Node]=[]

func _configure_car_geometry(vehicle: RacingCar) -> void:
	vehicle.geometry_length_scale = roster[selected_car].length_scale
	if selected_car == GameSelection.index_for("mototaxi"):
		vehicle.geometry_length_scale=1.0
		vehicle.collision_box_size=Vector3(.72,.52,2.15)
		vehicle.mass_override=190.0
		vehicle.upright_assist=true
		vehicle.upright_strength=850.0
		vehicle.wheel_positions=[Vector3(-.20,.12,-.73),Vector3(.20,.12,-.73),Vector3(-.20,.12,.73),Vector3(.20,.12,.73)]
		var moto_config:=vehicle.config.duplicate(true) as VehicleConfig
		moto_config.mass_kg=190.0
		moto_config.wheel_radius=.30
		moto_config.suspension_rest=.18
		moto_config.spring_rate=10500.0
		vehicle.config=moto_config
var roster: Array[PrototypeIdentity] = GameSelection.identities()
var assembly: PrototypeAssembly
var sector_label: Label
var last_safe_index := 0
var recovery_cooldown := 0.0
var recovery_count := 0
func _use_lightweight_rendering() -> bool:
	return selected_map >= 2

func _create_track() -> RacingTrack:
	if selected_map == 1: return preload("res://scripts/rio_oval_track.gd").new()
	if selected_map >= 2: return preload("res://scripts/interlagos_track.gd").new()
	return preload("res://scripts/cristo_track.gd").new()

func _on_track_ready() -> void:
	if selected_map >= 2: return
	var crowd := preload("res://scripts/rio_crowd.gd").new()
	crowd.name = "RioCrowd"
	add_child(crowd)
	crowd.setup(track, weather_profiles[weather_index].night)

func _use_prototype_visuals() -> bool:
	return true
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DriverInput.configure()
	DisplayServer.window_set_title("Cristo Technic — Rio / escolha o clima")
	menu = CanvasLayer.new()
	add_child(menu)
	var background := TextureRect.new()
	background.texture = preload("res://assets/ui/previews/brick_rush_wall_break.png")
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.modulate = Color(.72,.72,.72)
	menu.add_child(background)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	center.offset_left = 18; center.offset_right = 628
	menu.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 450
	var style := StyleBoxFlat.new()
	style.bg_color = Color(.025,.08,.15,.94)
	style.border_width_top = 5; style.border_color = Color("f7ad32")
	style.shadow_color = Color(0, 0, 0, .4); style.shadow_size = 14; style.shadow_offset = Vector2(0, 6)
	style.corner_radius_top_left = 18; style.corner_radius_top_right = 18
	style.corner_radius_bottom_left = 18; style.corner_radius_bottom_right = 18
	style.content_margin_left = 32
	style.content_margin_right = 32
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel",style)
	center.add_child(panel)
	var scroll:=ScrollContainer.new(); scroll.custom_minimum_size=Vector2(540,610); panel.add_child(scroll)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",5)
	scroll.add_child(column)
	column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var title := TextureRect.new()
	title.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	title.texture = preload("res://assets/ui/previews/brick_rush_graffiti.png")
	title.custom_minimum_size = Vector2(230, 60)
	title.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	column.add_child(title)
	var local_heading := Label.new(); local_heading.text = "JOGAR LOCAL"; local_heading.add_theme_font_size_override("font_size", 20); local_heading.add_theme_color_override("font_color", Color("ffbd43")); column.add_child(local_heading)
	var subtitle := Label.new()
	subtitle.text = "Configure os jogadores e a corrida no Rio"
	column.add_child(subtitle)
	car_picker = OptionButton.new()
	for index in roster.size():
		if not GameSelection.launched_from_menu or index == GameSelection.index_for("p16lego"):
			car_picker.add_item(roster[index].prototype_name, index)
	car_picker.custom_minimum_size.y = 36
	column.add_child(car_picker)
	mode_picker=OptionButton.new()
	mode_picker.add_item("Treino solo")
	mode_picker.add_item("Dois jogadores — duas telas")
	mode_picker.add_item("Dois jogadores — um monitor por jogador")
	mode_picker.custom_minimum_size.y=36
	column.add_child(mode_picker)
	second_picker=OptionButton.new()
	for index in roster.size():
		if not GameSelection.launched_from_menu or index == GameSelection.index_for("p16lego"):
			second_picker.add_item("J2 — "+roster[index].prototype_name, index)
	second_picker.select(mini(1, second_picker.item_count - 1))
	second_picker.custom_minimum_size.y=44
	second_picker.visible=false
	column.add_child(second_picker)
	mode_picker.item_selected.connect(func(index: int): second_picker.visible=index>0)
	weather_picker = OptionButton.new()
	weather_picker.add_item("Dia — tarde clara, pista seca")
	weather_picker.add_item("Chuva — céu claro, asfalto molhado e luzes")
	weather_picker.add_item("Noite — luzes laterais e reflexos")
	weather_picker.custom_minimum_size.y = 48
	column.add_child(weather_picker)
	audio_picker=OptionButton.new()
	audio_picker.add_item("Motor: Clássico ajustado")
	audio_picker.add_item("Motor: Anterior — comparar")
	audio_picker.custom_minimum_size.y=44
	column.add_child(audio_picker)
	map_picker=OptionButton.new()
	map_picker.add_item("Mapa: Rio — Cristo e espiral")
	map_picker.add_item("Mapa: Rio — circuito oval")
	map_picker.add_item("Mapa: Interlagos — GP")
	map_picker.add_item("Mapa: Interlagos — GP reverso")
	map_picker.item_selected.connect(func(_index: int) -> void: _refresh_local_weather_picker())
	column.add_child(map_picker)
	race_toggle=CheckBox.new(); race_toggle.text="Corrida: %d voltas · contagem e ranking" % GameSelection.selected_laps; race_toggle.button_pressed=true
	column.add_child(race_toggle)
	for i in range(2):
		var row:=HBoxContainer.new(); column.add_child(row)
		var field:=LineEdit.new(); field.text=player_names[i]; field.custom_minimum_size.x=175; row.add_child(field); name_fields.append(field)
		var pick:=OptionButton.new(); row.add_child(pick); monitor_pickers.append(pick)
		for screen in range(maxi(1,DisplayServer.get_screen_count())): pick.add_item("Monitor %d" % (screen+1))
		pick.select(mini(i,maxi(0,DisplayServer.get_screen_count()-1)))
	var play := Button.new()
	play.text = "Jogar"
	play.custom_minimum_size.y = 56
	var play_style := StyleBoxFlat.new(); play_style.bg_color = Color("f7aa32"); play_style.set_corner_radius_all(12); play.add_theme_stylebox_override("normal", play_style); play.add_theme_color_override("font_color", Color("172a47")); play.add_theme_color_override("font_focus_color", Color("172a47")); play.add_theme_color_override("font_hover_color", Color("172a47"))
	play.pressed.connect(func() -> void:
		var climate := weather_picker.selected
		var first := car_picker.get_selected_id()
		var second := second_picker.get_selected_id() if mode_picker.selected>0 else -1
		LoadingScreen.run_action(func(): start_session(climate, first, second)))
	column.add_child(play)
	var help := Label.new()
	help.text = "J1: WASD / controle · C câmera · R recuperar\nJ2: Setas · End câmera · Home recuperar"
	help.add_theme_font_size_override("font_size",14)
	column.add_child(help)
	play.grab_focus()
	if "--two-monitor-menu" in OS.get_cmdline_user_args():
		car_picker.select(GameSelection.index_for("c19lego")); second_picker.select(GameSelection.index_for("p16lego"))
		mode_picker.select(2); second_picker.show()
	if "--rio-duo" in OS.get_cmdline_user_args():
		car_picker.select(GameSelection.index_for("p16lego"))
		second_picker.select(GameSelection.index_for("c19lego"))
		mode_picker.select(1)
		second_picker.show()
	if "--rio-duo-play" in OS.get_cmdline_user_args():
		call_deferred("start_session",0,GameSelection.index_for("p16lego"),GameSelection.index_for("c19lego"))
	if "--rio-p16-play" in OS.get_cmdline_user_args():
		call_deferred("start_session",0,GameSelection.index_for("p164"),-1)
	if "--rio-p16lego-play" in OS.get_cmdline_user_args():
		call_deferred("start_session",0,GameSelection.index_for("p16lego"),-1)
	if GameSelection.launched_from_menu:
		car_picker.select(0)
		weather_picker.select(GameSelection.rio_weather_index())
		map_picker.select(2 if GameSelection.selected_map == "interlagos" and not GameSelection.reverse_track else (3 if GameSelection.selected_map == "interlagos" else 0))
		_refresh_local_weather_picker()
		if GameSelection.selected_mode == "local":
			mode_picker.select(1)
			second_picker.show()
		else:
			call_deferred("start_session", GameSelection.rio_weather_index(), GameSelection.selected_car, -1)

func start_session(climate: int = 0,car_index: int = 0,second_index: int = -1) -> void:
	if started: return
	GameSelection.launched_from_menu = false
	monitor_ids=[monitor_pickers[0].selected,monitor_pickers[1].selected]
	separate_monitors=mode_picker.selected==2
	race_enabled=mode_picker.selected>0 and race_toggle.button_pressed
	selected_map=map_picker.selected
	if selected_map >= 2: GameSelection.reverse_track = selected_map == 3
	for i in range(2): player_names[i]=name_fields[i].text.strip_edges() if not name_fields[i].text.strip_edges().is_empty() else "Jogador %d" % (i+1)
	audio_preset=audio_picker.selected
	weather_index = clampi(climate,0,1 if selected_map >= 2 else weather_profiles.size()-1)
	selected_car = clampi(car_index,0,roster.size()-1)
	if is_instance_valid(menu): menu.queue_free()
	started = true
	super._ready()
	_start_shadow_warmup()
	message.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	message.offset_left=24
	message.offset_right=-24
	message.offset_top=-72
	message.offset_bottom=-10
	message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	GameSelection.apply_graphics(get_viewport(), false, _use_lightweight_rendering())
	GameSelection.apply_shadow_quality(_use_lightweight_rendering())
	assembly = PrototypeAssembly.new()
	assembly.car = car
	assembly.identity = GameSelection.selected_identity() if selected_car == GameSelection.index_for("p16lego") or selected_car == GameSelection.index_for("mototaxi") else roster[selected_car]
	car.add_child(assembly)
	assembly.configure_camera(cameras)
	_configure_rain_visibility(cameras)
	_add_engine_vibration(car,assembly.model)
	cameras.set_view(1)
	cameras.chase.far = 2000
	cameras.distant.far = 2000
	cameras.cockpit.far = 2000
	weather_controller.configure_effects(self)
	if selected_map >= 2:
		var rain_effect: GPUParticles3D=weather_controller.get("rain") as GPUParticles3D
		if is_instance_valid(rain_effect): rain_effect.amount=600
		_configure_interlagos_surfaces()
		_apply_interlagos_shadow_quality()
	_add_track_accents()
	_add_track_lights()
	_add_tire_smoke(car,cameras)
	DisplayServer.window_set_title("Cristo Technic — Rio / "+weather_profiles[weather_index].display_name)

	sector_label = Label.new()
	sector_label.name = "RaceSectorLabel"
	sector_label.position = Vector2(28,218)
	sector_label.add_theme_font_size_override("font_size",19)
	sector_label.add_theme_color_override("font_shadow_color",Color.BLACK)
	sector_label.add_theme_constant_override("shadow_offset_x",2)
	sector_label.add_theme_constant_override("shadow_offset_y",2)
	hud.get_parent().add_child(sector_label)
	sector_label.hide()
	if second_index>=0:
		duo=preload("res://scripts/cristo_duo.gd").new()
		duo.session=self
		duo.second_identity=roster[clampi(second_index,0,roster.size()-1)]
		add_child(duo)
		_configure_rain_visibility(duo.cameras)
		_add_engine_vibration(duo.car,duo.assembly.model)
		_add_tire_smoke(duo.car,duo.cameras)
	if selected_map >= 2 and weather_profiles[weather_index].rainy:
		_add_rain_lens(car,cameras,duo.car if is_instance_valid(duo) else null,duo.split_views[0] if is_instance_valid(duo) else self)
		if is_instance_valid(duo): _add_rain_lens(duo.car,duo.cameras,car,duo.split_views[1])
	_add_motion(car,cameras,assembly.model,duo.split_views[0] if is_instance_valid(duo) else get_viewport())
	if is_instance_valid(duo): _add_motion(duo.car,duo.cameras,duo.assembly.model,duo.split_views[1])
	if selected_map >= 2:
		_configure_interlagos_spray()
		for effect: Node in motion_effects: effect.call("configure_weather_blur",5,1.42 if weather_profiles[weather_index].rainy else 1.12)
	_configure_audio()
	for item: Array in [[car,assembly,cameras,self],[duo.car,duo.assembly,duo.cameras,duo] if is_instance_valid(duo) else []]:
		if item.is_empty(): continue
		var crash:=preload("res://scripts/lego_crash.gd").new()
		crash.name="LegoCrash"
		crash.car=item[0]; crash.model=item[1].model; crash.cameras=item[2]; crash.recovery_owner=item[3]
		item[0].add_child(crash)
	if is_instance_valid(duo) and race_enabled:
		var race:=preload("res://scripts/local_race.gd").new(); race.duo=duo; duo.add_child(race)
	if weather_profiles[weather_index].rainy:
		var fog:=preload("res://scripts/rain_fog_banks.gd").new()
		fog.name="RainFogBanks"
		fog.track=track
		fog.quality_scale=.58 if is_instance_valid(duo) else 1.0
		add_child(fog)
	if GameSelection.selected_mode in ["ai", "spectator"]:
		var grid := preload("res://scripts/ai_grid.gd").new()
		grid.name = "AiGrid"
		grid.session = self
		grid.roster = roster
		add_child(grid)
	elif GameSelection.selected_mode == "online" and is_instance_valid(GameSelection.online_lobby):
		var online := preload("res://scripts/online_race_test.gd").new(); online.name="OnlineRaceTest"; online.session=self; add_child(online)

func _apply_interlagos_shadow_quality() -> void:
	preload("res://scripts/interlagos_visuals.gd").apply(self, GameSelection.graphics_quality)

func _exit_tree() -> void:
	if selected_map >= 2:
		preload("res://scripts/interlagos_visuals.gd").restore(_use_lightweight_rendering())

func _start_shadow_warmup() -> void:
	var sun_nodes := find_children("*","DirectionalLight3D",false,false)
	if sun_nodes.is_empty():
		return
	var warmup := preload("res://scripts/shadow_startup_warmup.gd").new()
	warmup.name = "ShadowStartupWarmup"
	warmup.sun = sun_nodes[0] as DirectionalLight3D
	add_child(warmup)

func _configure_rain_visibility(rig: RacingCameras) -> void:
	const RAIN_LAYER := 1 << 14
	if not is_instance_valid(rig):
		return
	if selected_map >= 2: rig.cockpit.cull_mask |= RAIN_LAYER
	else: rig.cockpit.cull_mask &= ~RAIN_LAYER
	for camera: Camera3D in [rig.chase,rig.distant]:
		camera.cull_mask |= RAIN_LAYER

func _refresh_local_weather_picker() -> void:
	if not is_instance_valid(weather_picker) or not is_instance_valid(map_picker): return
	var selected_name:=weather_picker.get_item_text(weather_picker.selected) if weather_picker.selected>=0 else ""
	var wants_rain:=selected_name.contains("Chuva")
	var wants_night:=selected_name.contains("Noite")
	weather_picker.clear()
	weather_picker.add_item("Dia — tarde clara, pista seca")
	weather_picker.add_item("Chuva — céu claro, asfalto molhado e luzes")
	if map_picker.selected < 2: weather_picker.add_item("Noite — luzes laterais e reflexos")
	weather_picker.select(1 if wants_rain else (2 if wants_night and map_picker.selected < 2 else 0))

func _add_rain_lens(vehicle: RacingCar,rig: RacingCameras,other: RacingCar,target: Node) -> void:
	var lens:=preload("res://scripts/lens_water.gd").new()
	lens.name="RainLens_%s" % vehicle.name
	lens.car=vehicle
	lens.other=other
	lens.cameras=rig
	lens.cockpit_rate_scale=1.35
	lens.clear_on_view_change=true
	lens.streaks_enabled=true
	lens.spray_active=true
	target.add_child(lens)

func _configure_interlagos_surfaces() -> void:
	var road:=track.get_node_or_null("Generated/Asphalt")
	if not road or road.get_child_count()==0: return
	var mesh:=road.get_child(0) as MeshInstance3D
	var material:=mesh.material_override as ShaderMaterial
	if material and material.shader.code.contains("uniform float wetness"):
		material.set_shader_parameter("dry_specular",.28)
		material.set_shader_parameter("aggregate_strength",.45)
		material.set_shader_parameter("distance_fade_asphalt",true)
		material.set_shader_parameter("shared_puddle_mask",weather_profiles[weather_index].rainy)
		if weather_profiles[weather_index].rainy:
			interlagos_puddle_mask=preload("res://scripts/interlagos_puddle_mask.gd").new()
			interlagos_puddle_mask.build(track)
			material.set_shader_parameter("puddle_mask",interlagos_puddle_mask.texture)
			material.set_shader_parameter("puddle_mask_bounds",Vector4(interlagos_puddle_mask.bounds.position.x,interlagos_puddle_mask.bounds.position.y,interlagos_puddle_mask.bounds.size.x,interlagos_puddle_mask.bounds.size.y))
	var worlds:=find_children("*","WorldEnvironment",false,false)
	var suns:=find_children("*","DirectionalLight3D",false,false)
	if not worlds.is_empty():
		var env: Environment=(worlds[0] as WorldEnvironment).environment
		env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color=Color("d5dce0") if not weather_profiles[weather_index].rainy else Color("b5c0c8")
		env.ambient_light_energy=weather_profiles[weather_index].ambient_energy
		env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
		env.tonemap_exposure=1.0
		env.adjustment_enabled=false
		env.ssr_enabled=false
		env.ssao_enabled=false
		env.glow_enabled=weather_profiles[weather_index].rainy
		env.glow_intensity=.18
		env.glow_hdr_threshold=1.4
	if not suns.is_empty():
		var sun:=suns[0] as DirectionalLight3D
		sun.light_color=Color("fff0d4") if not weather_profiles[weather_index].rainy else weather_profiles[weather_index].sun_color
		sun.light_energy=weather_profiles[weather_index].sun_energy
		sun.directional_shadow_max_distance=100
		sun.rotation_degrees=Vector3(-38,-32,0)
		sun.light_angular_distance=3.0 if weather_profiles[weather_index].rainy else 1.2
		sun.shadow_bias=.045; sun.shadow_normal_bias=.22

func _configure_interlagos_spray() -> void:
	for node: Node in find_children("*","Node3D",true,false):
		if node.get_script()==preload("res://scripts/tire_water_spray.gd"):
			if is_instance_valid(interlagos_puddle_mask): node.call("configure_shared_asphalt_mask",interlagos_puddle_mask.image,interlagos_puddle_mask.bounds)
			node.quality_scale=.30 if is_instance_valid(duo) else .48

func _add_tire_smoke(vehicle: RacingCar,rig: RacingCameras) -> void:
	var effect := preload("res://scripts/driving_effects.gd").new()
	effect.name = "TireSmokeEffects"
	effect.car = vehicle
	effect.cameras = rig
	# This visual layer is only for dry skid smoke; rain spray remains separate.
	effect.wetness = weather_profiles[weather_index].wetness
	add_child(effect)

func _add_track_lights() -> void:
	if selected_map >= 2: return
	var profile := weather_profiles[weather_index]
	if profile.lamp_energy <= 0.0:
		return
	var lights := preload("res://scripts/rio_track_lights.gd").new()
	lights.name = "RioTrackLights"
	add_child(lights)
	lights.setup(track,profile.lamp_energy,profile.night)

func _add_track_accents() -> void:
	if selected_map >= 2: return
	var markers := preload("res://scripts/rio_runway_markers.gd").new()
	markers.setup(track)
	markers.set_night_enabled(weather_profiles[weather_index].night)
	add_child(markers)

func _add_engine_vibration(vehicle: RacingCar,model: Node3D) -> void:
	var effect:=preload("res://scripts/engine_vibration.gd").new()
	effect.name="EngineVibration"
	effect.car=vehicle
	effect.model=model
	add_child(effect)
func _configure_audio() -> void:
	engine_voices.clear()
	for node in get_children():
		if node.get_script()==preload("res://scripts/engine_sound.gd"):
			node.configure_rio_mix(audio_preset==0,is_instance_valid(duo),node.car!=car)
			engine_voices.append(node)
func _unhandled_key_input(event: InputEvent) -> void:
	if started and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_F7:
		audio_preset=1-audio_preset
		_configure_audio()
func _add_motion(vehicle: RacingCar,rig: RacingCameras,model: Node3D,viewport: Viewport) -> void:
	var effect:=preload("res://scripts/rio_motion.gd").new()
	effect.car=vehicle
	effect.rig=rig
	effect.model=model
	effect.target_viewport=viewport
	effect.preset=motion_preset
	add_child(effect)
	motion_effects.append(effect)
func _process(delta: float) -> void:
	if not started: return
	super._process(delta)
	if is_instance_valid(duo):
		for voice in engine_voices:
			if voice.car==car: voice.rio_wind_speed_override=maxf(car.linear_velocity.length(),duo.car.linear_velocity.length())
	weather_controller.update(car)
	if is_instance_valid(assembly): assembly.cockpit_visible = cameras.cockpit_active
	if not is_instance_valid(car): return
	if not get_tree().paused:
		message.text = message.text.replace("R restaurar","R / Y recuperar")
		message.text+=" · F7 motor: "+("Clássico ajustado" if audio_preset==0 else "Anterior")
	message.offset_top=-108 if get_tree().paused else -72
	if not get_tree().paused:
		recovery_cooldown = maxf(0,recovery_cooldown-delta)
		if car.position.y<track.points[last_safe_index].y-8:
			_reset()
	var index: int = track.nearest_index(car.position)
	if selected_map >= 2: return
	sector_label.text = track.sector_name(index)+"\n"+("Volta válida" if lap_running else "Cruze a largada para iniciar uma volta válida")
	sector_label.modulate = track.sector_color(index)
	# A restrained widening reveals the monument and bay without steering
	# the player's view or changing the cockpit camera.
	var approach: int = track.index_at_distance(track.distances[track.spiral_entry]-220)
	var scenic: bool = index>=approach and index<=track.spiral_exit+60
	if GameSelection.selected_mode != "spectator" and selected_car != GameSelection.index_for("mototaxi"):
		cameras.chase_offset = cameras.chase_offset.lerp(Vector3(0,2.1,6.1) if scenic else (Vector3(0,2.3,7) if roster[selected_car].prototype_name.begins_with("STOCK") else Vector3(0,1.65,5.25)),1-exp(-2*delta))
		cameras.chase_target = cameras.chase_target.lerp(Vector3(0,1.15,-1.2) if scenic else Vector3(0,-.05,-.40),1-exp(-2*delta))
		cameras.chase_base_fov = lerpf(cameras.chase_base_fov,58 if scenic else 49,1-exp(-2*delta))

func _physics_process(delta: float) -> void:
	if not started: return
	super._physics_process(delta)
	if get_tree().paused or recovery_cooldown>0 or not is_instance_valid(car): return
	var index: int = track.nearest_index(car.position)
	var frame: Transform3D = track.road_transform(index)
	var road_side: Vector3 = frame.basis.x if selected_map >= 2 else track.road_sides[index]
	var lateral := absf((car.position-track.points[index]).dot(road_side))
	if car.grounded_wheels>=2 and lateral<6 and car.global_basis.y.dot(frame.basis.y)>.75 and track.is_on_circuit(car.position):
		last_safe_index = index

func _reset() -> void:
	if _request_online_reset(): return
	if recovery_cooldown>0: return
	var index: int = track.index_at_distance(track.distances[last_safe_index]-6) if last_safe_index>6 else 0
	car.reset_to(duo.safe_transform(index,-1) if is_instance_valid(duo) else track.road_transform(index))
	cameras.reset_feedback()
	last_safe_index = index
	recovery_cooldown = 1.0
	recovery_count += 1
	off_track_seconds = 0
	damage_message = "Recuperado no trecho seguro · volta invalidada"
func _build_environment() -> void:
	super._build_environment()
	weather_controller = preload("res://scripts/cristo_weather.gd").new()
	weather_controller.apply_environment(self,weather_profiles[weather_index])
	# Interlagos keeps one São Paulo panorama in both climates; the sky shader
	# applies its rain treatment while lighting follows the selected profile.
	if selected_map >= 2:
		var worlds := find_children("*", "WorldEnvironment", false, false)
		if not worlds.is_empty():
			var environment := (worlds[0] as WorldEnvironment).environment
			if environment and environment.sky and environment.sky.sky_material is ShaderMaterial:
				environment.fog_sky_affect = 0.0
				environment.ssr_enabled = false
				environment.ssao_enabled = false
				environment.glow_enabled = weather_profiles[weather_index].rainy
				environment.glow_intensity=.18
				environment.glow_hdr_threshold=1.4
				var material := environment.sky.sky_material as ShaderMaterial
				material.set_shader_parameter("panorama", preload("res://assets/textures/interlagos/sao_paulo_panorama_2to1.png"))
				material.set_shader_parameter("distant_landscape", true)
				material.set_shader_parameter("rainy", weather_profiles[weather_index].rainy)
				material.set_shader_parameter("saturation", .46 if weather_profiles[weather_index].rainy else .98)
				material.set_shader_parameter("energy", .85 if weather_profiles[weather_index].rainy else 1.2)
				var suns:=find_children("*","DirectionalLight3D",false,false)
				if not suns.is_empty():
					var sun:=suns[0] as DirectionalLight3D
					sun.light_color=Color("fff0d4") if not weather_profiles[weather_index].rainy else weather_profiles[weather_index].sun_color
					sun.light_energy=weather_profiles[weather_index].sun_energy; sun.directional_shadow_max_distance=160





