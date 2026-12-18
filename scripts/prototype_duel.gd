extends "res://scripts/p161_track.gd"

var started: bool = false
var local_players: bool = false
var opponent: RacingCar
var opponent_assembly: PrototypeAssembly
var opponent_cameras: RacingCameras
var ai: PrototypeAI
var menu: CanvasLayer
var mode_picker: OptionButton
var player_spawn: Transform3D
var opponent_spawn: Transform3D
var split_views: Array[SubViewport] = []
var second_hud: Label
var second_lap: int = 0
var second_expected: int = 0
var second_running: bool = false
var second_elapsed: float = 0
var second_off_track: float = 0
@export var roster: Array[PrototypeIdentity] = [preload("res://resources/p164_identity.tres"), preload("res://resources/c194_identity.tres")]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DisplayServer.window_set_title(roster[0].prototype_name + " + " + roster[1].prototype_name + " — Escolha seu carro")
	menu = CanvasLayer.new()
	add_child(menu)
	var background := ColorRect.new()
	background.color = Color("101722")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.add_child(background)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.add_child(center)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 580
	column.add_theme_constant_override("separation",20)
	center.add_child(column)
	var title := Label.new()
	title.text = roster[0].prototype_name + "  ×  " + roster[1].prototype_name
	title.add_theme_font_size_override("font_size",42)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var description := Label.new()
	description.text = "Escolha o carro do jogador 1\nO segundo carro fica com a IA ou com seu irmão."
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(description)
	mode_picker = OptionButton.new()
	mode_picker.add_item("Contra IA — um jogador")
	mode_picker.add_item("Dois jogadores — tela em cima e embaixo")
	mode_picker.select(1)
	mode_picker.custom_minimum_size.y = 52
	column.add_child(mode_picker)
	for profile: PrototypeIdentity in roster:
		var identity_name: String = profile.prototype_name
		var button := Button.new()
		button.text = identity_name+("  —  Vermelho e dourado" if profile == roster[0] else "  —  Azul e laranja")
		button.custom_minimum_size.y = 64
		button.pressed.connect(func() -> void: start_session(identity_name,mode_picker.selected==1))
		column.add_child(button)
	var help := Label.new()
	help.text = "J1: WASD · C câmera · R restaurar\nJ2: Setas · End câmera · Home restaurar\nEsc pausa · F11 tela cheia · M som · V movimento"
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(help)

func start_session(player_name: String, two_players: bool = false) -> void:
	if started:
		return
	local_players = two_players
	prototype_identity = roster[0] if player_name == roster[0].prototype_name else roster[1]
	if is_instance_valid(menu):
		menu.queue_free()
	super._ready()
	car.collision_mask = 3
	player_spawn = track.spawn_transform()
	player_spawn.origin.x -= 1.7
	car.reset_to(player_spawn)
	track.checkpoint_crossed.disconnect(_on_checkpoint)
	track.checkpoint_crossed_by.connect(_checkpoint_for_vehicle)
	opponent = preload("res://scenes/f1_car.tscn").instantiate()
	opponent.geometry_length_scale = (roster[1] if prototype_identity == roster[0] else roster[0]).length_scale
	opponent.build_default_visuals = false
	opponent.process_mode = Node.PROCESS_MODE_PAUSABLE
	opponent_spawn = track.spawn_transform()
	opponent_spawn.origin += Vector3(1.7,0,7.0)
	opponent.transform = opponent_spawn
	add_child(opponent)
	opponent.collision_mask = 3
	opponent_assembly = PrototypeAssembly.new()
	opponent_assembly.car = opponent
	opponent_assembly.identity = roster[1] if prototype_identity == roster[0] else roster[0]
	opponent.add_child(opponent_assembly)
	if local_players:
		opponent.driver.action_prefix = "p2_"
		opponent_cameras = RacingCameras.new()
		opponent_cameras.car = opponent
		opponent_cameras.camera_action = "p2_camera"
		opponent_cameras.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(opponent_cameras)
		opponent_assembly.configure_camera(opponent_cameras)
		_build_split_screen()
	else:
		ai = PrototypeAI.new()
		ai.car = opponent
		ai.other = car
		ai.track = track
		add_child(ai)
		opponent_assembly.cockpit_visible = false
	var rig := get_node("EnvironmentLighting")
	rig.vehicles.append(opponent)
	started = true
	DisplayServer.window_set_title(roster[0].prototype_name + " + " + roster[1].prototype_name + " — "+("Dois jogadores" if local_players else "Contra IA"))
	message.text = "J1: WASD · C câmera · R restaurar    |    "+("J2: Setas · End câmera · Home restaurar" if local_players else "IA na pista")
	intro_seconds = 0
	message.text = "J1: WASD · C câmera · R restaurar    |    "+("J2: Setas · End câmera · Home restaurar" if local_players else "IA na pista")

func _build_split_screen() -> void:
	var canvas := CanvasLayer.new()
	canvas.layer = 0
	add_child(canvas)
	var full := Control.new()
	full.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	full.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(full)
	for i: int in range(2):
		var container := SubViewportContainer.new()
		container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		container.anchor_top = i*0.5
		container.anchor_bottom = (i+1)*0.5
		container.stretch = true
		container.mouse_filter = Control.MOUSE_FILTER_IGNORE
		full.add_child(container)
		var viewport := SubViewport.new()
		viewport.world_3d = get_viewport().world_3d
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		viewport.msaa_3d = Viewport.MSAA_2X
		viewport.positional_shadow_atlas_size = 2048
		container.add_child(viewport)
		split_views.append(viewport)
		var current_cameras := cameras if i==0 else opponent_cameras
		current_cameras.use_viewport(viewport)
	var divider := ColorRect.new()
	divider.color = Color("ffb144")
	divider.anchor_top = 0.5
	divider.anchor_bottom = 0.5
	divider.anchor_right = 1
	divider.offset_top = -1
	divider.offset_bottom = 1
	full.add_child(divider)
	second_hud = Label.new()
	second_hud.anchor_top = 0.5
	second_hud.anchor_bottom = 0.5
	second_hud.offset_left = 22
	second_hud.offset_top = 16
	second_hud.add_theme_font_size_override("font_size",16)
	second_hud.add_theme_color_override("font_shadow_color",Color.BLACK)
	second_hud.add_theme_constant_override("shadow_offset_x",1)
	second_hud.add_theme_constant_override("shadow_offset_y",1)
	full.add_child(second_hud)

func _process(delta: float) -> void:
	if not started:
		return
	super._process(delta)
	if not get_tree().paused:
		message.text = "J1: WASD · C câmera · R restaurar    |    "+("J2: Setas · End câmera · Home restaurar" if local_players else "IA na pista")
	hud.visible = true
	hud.text = "J1  %s   |   %03d km/h   |   Volta %d   %.1f s" % [prototype_identity.prototype_name,int(car.linear_velocity.length()*3.6),lap,elapsed]
	if local_players:
		opponent_assembly.cockpit_visible = opponent_cameras.cockpit_active
		second_hud.text = "J2  %s   |   %03d km/h   |   Volta %d   %.1f s" % [opponent_assembly.identity.prototype_name,int(opponent.linear_velocity.length()*3.6),second_lap,second_elapsed]
		if not get_tree().paused:
			if second_running:
				second_elapsed += delta
			if Input.is_action_just_pressed("p2_reset") or opponent.position.y < -8:
				_reset_second()

func _physics_process(delta: float) -> void:
	if not started:
		return
	super._physics_process(delta)
	if local_players and second_running and not get_tree().paused:
		second_off_track = 0.0 if track.is_on_circuit(opponent.position) else second_off_track+delta
		if second_off_track>0.25:
			second_running = false
			second_expected = 0

func _checkpoint_for_vehicle(vehicle: RacingCar, index: int, forward: bool) -> void:
	if vehicle==car:
		_on_checkpoint(index,forward)
	elif vehicle==opponent and local_players:
		if not forward:
			second_running = false
			second_expected = 0
			return
		if index!=second_expected:
			second_running = false
			second_expected = 0
			if index!=0:
				return
		if index==0:
			if second_running:
				second_lap += 1
			second_running = true
			second_elapsed = 0
		second_expected = (index+1)%5

func _reset() -> void:
	super._reset()
	car.reset_to(player_spawn)

func _reset_second() -> void:
	opponent.reset_to(opponent_spawn)
	opponent_cameras.reset_feedback()
	second_expected = 0
	second_running = false
	second_elapsed = 0
	second_off_track = 0
