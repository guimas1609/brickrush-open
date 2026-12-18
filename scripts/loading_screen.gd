extends CanvasLayer

var overlay: Control
var status: Label
var loading := false
var previous_mute := false
var dots := 0.0

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	overlay = Control.new(); overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); overlay.mouse_filter = Control.MOUSE_FILTER_STOP; add_child(overlay)
	var background := ColorRect.new(); background.color = Color("091625"); background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); overlay.add_child(background)
	var artwork := TextureRect.new(); artwork.texture = load("res://assets/ui/previews/brick_rush_piloto_original.png"); artwork.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; artwork.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; artwork.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); artwork.modulate = Color(.42,.48,.56,.52); overlay.add_child(artwork)
	var shade := ColorRect.new(); shade.color = Color(0.02, 0.06, 0.12, .68); shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); overlay.add_child(shade)
	var center := CenterContainer.new(); center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); overlay.add_child(center)
	var panel := PanelContainer.new(); panel.custom_minimum_size = Vector2(460, 215); var style := StyleBoxFlat.new(); style.bg_color = Color(.025,.07,.13,.96); style.set_corner_radius_all(20); style.border_width_top = 5; style.border_color = Color("f7ad2c"); style.content_margin_left = 32; style.content_margin_right = 32; style.content_margin_top = 24; style.content_margin_bottom = 24; panel.add_theme_stylebox_override("panel", style); center.add_child(panel)
	var column := VBoxContainer.new(); column.alignment = BoxContainer.ALIGNMENT_CENTER; column.add_theme_constant_override("separation", 16); panel.add_child(column)
	var logo := TextureRect.new(); logo.texture = load("res://assets/ui/previews/brick_rush_graffiti.png"); logo.custom_minimum_size = Vector2(270,70); logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; column.add_child(logo)
	status = Label.new(); status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; status.add_theme_font_size_override("font_size", 23); status.add_theme_color_override("font_color", Color("ffca4d")); column.add_child(status)
	var detail := Label.new(); detail.text = "PREPARANDO A PISTA"; detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; detail.add_theme_font_size_override("font_size", 14); detail.add_theme_color_override("font_color", Color("b7c7cf")); column.add_child(detail)
	overlay.hide()

func _process(delta: float) -> void:
	if loading:
		dots += delta
		status.text = "CARREGANDO" + ".".repeat(int(dots * 2.5) % 4)

func begin() -> bool:
	if loading: return false
	loading = true; dots = 0.0; status.text = "CARREGANDO..."; overlay.show()
	var bus := AudioServer.get_bus_index("Master")
	previous_mute = AudioServer.is_bus_mute(bus)
	AudioServer.set_bus_mute(bus, true)
	return true

func finish() -> void:
	if not loading: return
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), previous_mute)
	loading = false; overlay.hide()

func load_scene(path: String) -> void:
	if not begin(): return
	await get_tree().process_frame
	await get_tree().process_frame
	var error := ResourceLoader.load_threaded_request(path, "PackedScene")
	if error != OK:
		finish(); push_error("Não foi possível carregar a corrida: " + path); return
	while true:
		var state := ResourceLoader.load_threaded_get_status(path)
		if state == ResourceLoader.THREAD_LOAD_LOADED: break
		if state == ResourceLoader.THREAD_LOAD_FAILED or state == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			finish(); push_error("Não foi possível carregar a corrida: " + path); return
		await get_tree().process_frame
	var scene := ResourceLoader.load_threaded_get(path) as PackedScene
	if scene == null or get_tree().change_scene_to_packed(scene) != OK:
		finish(); push_error("Não foi possível iniciar a corrida: " + path); return
	# Rio starts its scene on a deferred call; keep the cover and mute through it.
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	finish()

func run_action(action: Callable) -> void:
	if not begin(): return
	await get_tree().process_frame
	await get_tree().process_frame
	action.call()
	await get_tree().process_frame
	await get_tree().process_frame
	finish()
