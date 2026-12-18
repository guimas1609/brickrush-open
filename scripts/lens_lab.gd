extends "res://scripts/scenery_lab.gd"

var lenses: Array[CanvasLayer] = []
var lens_enabled := true
var lens_label: Label

func _ready() -> void:
	super._ready()
	lab_banner.text = "LABORATÓRIO · ETAPA 5 — ÁGUA NA LENTE\nK compara lente · J limpa J1 · Delete limpa J2 · T/G/L/B etapas anteriores"
	DisplayServer.window_set_title("Laboratório — lente / etapa 5")

func start_session(player_name: String, two_players: bool = false) -> void:
	if started:
		return
	super.start_session(player_name, two_players)
	for i: int in range(2 if local_players else 1):
		var lens := preload("res://scripts/lens_water.gd").new()
		lens.name = "LensWater%d" % i
		lens.car = car if i == 0 else opponent
		lens.other = opponent if i == 0 else car
		lens.cameras = cameras if i == 0 else opponent_cameras
		lens.spray_active = spray_enabled
		var target: Viewport = split_views[i] if local_players else get_viewport()
		target.add_child(lens)
		lenses.append(lens)
	var canvas := CanvasLayer.new()
	canvas.layer = 5
	add_child(canvas)
	lens_label = Label.new()
	lens_label.position = Vector2(22, 186)
	lens_label.add_theme_font_size_override("font_size", 15)
	lens_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	lens_label.add_theme_constant_override("shadow_offset_x", 1)
	lens_label.add_theme_constant_override("shadow_offset_y", 1)
	canvas.add_child(lens_label)
	set_lens(true)
	DisplayServer.window_set_title("Laboratório — lente / etapa 5")

func set_lens(value: bool) -> void:
	lens_enabled = value
	for lens: CanvasLayer in lenses:
		lens.set_enabled(value)
	if lens_label:
		lens_label.text = "K: lente " + ("ATIVA" if value else "DESLIGADA") + " · J limpa J1 · Delete limpa J2"
	if water_label:
		water_label.text = "G: comparar spray dos pneus · " + ("ATIVO" if spray_enabled else "DESLIGADO")

func _process(delta: float) -> void:
	super._process(delta)
	if started and not get_tree().paused and Input.is_action_just_pressed("wipe_lens"):
		lenses[0].clear_drops()

func set_spray(value: bool) -> void:
	super.set_spray(value)
	for lens: CanvasLayer in lenses:
		lens.spray_active = value
	if water_label:
		water_label.text = "G: comparar spray dos pneus · " + ("ATIVO" if value else "DESLIGADO")

func _unhandled_key_input(event: InputEvent) -> void:
	if started and event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_K:
			set_lens(not lens_enabled)
		elif event.physical_keycode == KEY_J:
			lenses[0].clear_drops()
		elif event.physical_keycode == KEY_DELETE and local_players:
			lenses[1].clear_drops()
		else:
			super._unhandled_key_input(event)
			return
		get_viewport().set_input_as_handled()
	else:
		super._unhandled_key_input(event)

func _exit_tree() -> void:
	# Single-player lens belongs to the root viewport, not the session subtree.
	for lens: CanvasLayer in lenses:
		if is_instance_valid(lens):
			lens.queue_free()
