extends Control
signal closed

var primary: Color
var accent: Color
var nickname: String
var text_color: Color
var text_offset: float
var text_scale: float
var gradient_enabled: bool
var gradient_end: Color
var tire: Color
var suit: Color
var helmet: Color
var helmet_style: int
var icon_path := ""
var roof_accessory := 0
var fire := false
var viewport: SubViewport
var pivot: Node3D
var preview_car: RacingCar
var preview_assembly: PrototypeAssembly
var build_timer: Timer
var dragging := false
var status: Label
var nickname_input: LineEdit
var primary_picker: ColorPickerButton
var accent_picker: ColorPickerButton
var mototaxi := false
var moto_outfit := 0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mototaxi = GameSelection.selected_car == GameSelection.index_for("mototaxi")
	if mototaxi:
		primary=GameSelection.mototaxi_primary; accent=GameSelection.mototaxi_accent
		suit=GameSelection.mototaxi_suit; helmet=GameSelection.mototaxi_helmet; tire=GameSelection.mototaxi_tire
		moto_outfit=GameSelection.mototaxi_outfit
		_build_ui(); _build_preview(); return
	primary = GameSelection.garage_primary; accent = GameSelection.garage_accent
	nickname = GameSelection.garage_nickname; text_color = GameSelection.garage_text_color
	text_offset = GameSelection.garage_text_offset; text_scale = GameSelection.garage_text_scale
	gradient_enabled = GameSelection.garage_gradient_enabled; gradient_end = GameSelection.garage_gradient_end
	tire = GameSelection.garage_tire; suit = GameSelection.garage_suit; helmet = GameSelection.garage_helmet; helmet_style = GameSelection.garage_helmet_style
	icon_path = GameSelection.garage_icon_path; roof_accessory = GameSelection.garage_roof_accessory; fire = GameSelection.garage_fire
	_build_ui()
	_build_preview()

func _panel(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new(); style.bg_color = color; style.set_corner_radius_all(16)
	style.content_margin_left = 20; style.content_margin_right = 20; style.content_margin_top = 14; style.content_margin_bottom = 14
	return style

func _label(text: String, size := 16, color := Color.WHITE) -> Label:
	var label := Label.new(); label.text = text; label.add_theme_font_size_override("font_size", size); label.add_theme_color_override("font_color", color); return label

func _build_ui() -> void:
	var background := TextureRect.new(); background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; background.texture = load("res://assets/ui/previews/brick_rush_wall_break.png"); background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; add_child(background)
	var veil := ColorRect.new(); veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); veil.color = Color(0.02,0.05,0.10,0.73); veil.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(veil)
	var title := _label("GARAGEM  /  MOTOTÁXI LEGO" if mototaxi else "GARAGEM  /  P16 LEGO", 29, Color("ffca4d")); title.position = Vector2(40, 24); add_child(title)
	var intro := _label("PERSONALIZE SUA MOTO E PILOTO" if mototaxi else "CRIE O SEU CARRO", 14, Color("b4d0df")); intro.position = Vector2(42, 68); add_child(intro)
	var container := SubViewportContainer.new(); container.position = Vector2(535, 98); container.size = Vector2(705, 530); container.stretch = true; container.mouse_filter = Control.MOUSE_FILTER_STOP; add_child(container)
	viewport = SubViewport.new(); viewport.size = Vector2i(705,530); viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS; viewport.own_world_3d = true; container.add_child(viewport)
	container.gui_input.connect(_preview_input)
	var hint := _label("ARRASTE PARA GIRAR  ·  ◀ / ▶ TAMBÉM GIRAM", 14, Color("c2d3df")); hint.position = Vector2(685, 640); add_child(hint)
	var panel := PanelContainer.new(); panel.position = Vector2(40, 100); panel.size = Vector2(455, 528); panel.add_theme_stylebox_override("panel", _panel(Color(0.025, 0.075, 0.13, 0.96))); add_child(panel)
	var panel_content := VBoxContainer.new(); panel.add_child(panel_content)
	var scroll := ScrollContainer.new(); scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL; scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; panel_content.add_child(scroll)
	var column := VBoxContainer.new(); column.size_flags_horizontal = Control.SIZE_EXPAND_FILL; column.add_theme_constant_override("separation", 8); scroll.add_child(column)
	if mototaxi:
		column.add_child(_label("PINTURA DA MOTO", 18, Color("ffca4d")))
		_color_row(column, "TANQUE E PARALAMAS", primary, func(c: Color): primary=c; _schedule_rebuild())
		_color_row(column, "CHASSI E DETALHES", accent, func(c: Color): accent=c; _schedule_rebuild())
		_color_row(column, "PNEUS", tire, func(c: Color): tire=c; _schedule_rebuild())
		column.add_child(_label("PILOTO LEGO", 18, Color("ffca4d")))
		var outfits:=OptionButton.new(); outfits.add_item("COLETE DE MOTOTÁXI"); outfits.add_item("MACACÃO CLÁSSICO"); outfits.select(moto_outfit); column.add_child(outfits)
		outfits.item_selected.connect(func(value: int): moto_outfit=value; _schedule_rebuild())
		_color_row(column, "COR DA ROUPA", suit, func(c: Color): suit=c; _schedule_rebuild())
		_color_row(column, "COR DO CAPACETE", helmet, func(c: Color): helmet=c; _schedule_rebuild())
		status = _label("", 14, Color("89e7c1")); column.add_child(status)
		var actions:=HBoxContainer.new(); actions.add_theme_constant_override("separation",10); panel_content.add_child(actions)
		var save:=Button.new(); save.text="SALVAR PERSONALIZAÇÃO"; save.size_flags_horizontal=Control.SIZE_EXPAND_FILL; save.custom_minimum_size.y=44; save.add_theme_stylebox_override("normal",_panel(Color("efa62e"))); save.add_theme_color_override("font_color",Color("172842")); save.pressed.connect(_save_mototaxi); actions.add_child(save)
		var close:=Button.new(); close.text="VOLTAR"; close.custom_minimum_size=Vector2(120,44); close.pressed.connect(func(): closed.emit(); queue_free()); actions.add_child(close)
		build_timer=Timer.new(); build_timer.one_shot=true; build_timer.wait_time=.2; build_timer.timeout.connect(_build_preview); add_child(build_timer)
		return
	column.add_child(_label("PINTURA", 18, Color("ffca4d")))
	_color_row(column, "COR PRINCIPAL", primary, func(c: Color): primary = c; _schedule_rebuild())
	_color_row(column, "COR DE DESTAQUE", accent, func(c: Color): accent = c; _schedule_rebuild())
	var gradient_toggle := CheckBox.new(); gradient_toggle.text = "PINTURA EM GRADIENTE"; gradient_toggle.button_pressed = gradient_enabled; column.add_child(gradient_toggle)
	gradient_toggle.toggled.connect(func(on: bool): gradient_enabled = on; _schedule_rebuild())
	_color_row(column, "COR FINAL DO GRADIENTE", gradient_end, func(c: Color): gradient_end = c; _schedule_rebuild())
	_color_row(column, "COR DOS PNEUS", tire, func(c: Color): tire = c; _schedule_rebuild())
	_color_row(column, "ROUPA DO PILOTO", suit, func(c: Color): suit = c; _schedule_rebuild())
	_color_row(column, "COR DO CAPACETE", helmet, func(c: Color): helmet = c; _schedule_rebuild())
	var helmets := OptionButton.new(); helmets.add_item("CAPACETE CLÁSSICO"); helmets.add_item("ORELHINHAS"); helmets.add_item("MOICANO"); helmets.add_item("BLASTER DE BRINQUEDO"); helmets.add_item("GATO"); helmets.add_item("CAFÉ"); helmets.select(helmet_style); column.add_child(helmets)
	helmets.item_selected.connect(func(value: int): helmet_style = value; _schedule_rebuild())
	column.add_child(_label("ADESIVO COM APELIDO", 18, Color("ffca4d")))
	var input := LineEdit.new(); nickname_input = input; input.placeholder_text = "Digite seu apelido"; input.text = nickname; input.max_length = 16; input.custom_minimum_size.y = 36; column.add_child(input)
	input.text_changed.connect(func(value: String): nickname = value; _schedule_rebuild())
	_color_row(column, "COR DO APELIDO", text_color, func(c: Color): text_color = c; _schedule_rebuild())
	_slider_row(column, "POSIÇÃO", -0.25, 0.25, 0.01, text_offset, func(value: float): text_offset = value; _schedule_rebuild())
	_slider_row(column, "TAMANHO", 0.7, 1.4, 0.05, text_scale, func(value: float): text_scale = value; _schedule_rebuild())
	column.add_child(_label("ACESSÓRIOS DIVERTIDOS", 18, Color("ffca4d")))
	var flames := CheckBox.new(); flames.text = "FOGO AO REDOR DO CARRO"; flames.button_pressed = fire; column.add_child(flames)
	flames.toggled.connect(func(value: bool): fire = value; _schedule_rebuild())
	status = _label("", 14, Color("89e7c1")); column.add_child(status)
	var actions := HBoxContainer.new(); actions.add_theme_constant_override("separation", 10); panel_content.add_child(actions)
	var save := Button.new(); save.text = "SALVAR CARRO"; save.size_flags_horizontal = Control.SIZE_EXPAND_FILL; save.custom_minimum_size.y = 44; save.add_theme_stylebox_override("normal", _panel(Color("efa62e"))); save.add_theme_color_override("font_color", Color("172842")); save.pressed.connect(_save); actions.add_child(save)
	var close := Button.new(); close.text = "VOLTAR"; close.custom_minimum_size = Vector2(120,44); close.pressed.connect(func(): closed.emit(); queue_free()); actions.add_child(close)
	build_timer = Timer.new(); build_timer.one_shot = true; build_timer.wait_time = 0.2; build_timer.timeout.connect(_build_preview); add_child(build_timer)

func _color_row(parent: VBoxContainer, title: String, color: Color, callback: Callable) -> void:
	var row := HBoxContainer.new(); parent.add_child(row)
	var label := _label(title, 14, Color("d5e6eb")); label.size_flags_horizontal = Control.SIZE_EXPAND_FILL; label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; row.add_child(label)
	var picker := ColorPickerButton.new();
	if title == "COR PRINCIPAL": primary_picker = picker
	elif title == "COR DE DESTAQUE": accent_picker = picker
	picker.color = color; picker.edit_alpha = false; picker.custom_minimum_size = Vector2(92, 33); row.add_child(picker); picker.color_changed.connect(callback)

func _slider_row(parent: VBoxContainer, title: String, minimum: float, maximum: float, step: float, value: float, callback: Callable) -> void:
	var row := HBoxContainer.new(); parent.add_child(row)
	var label := _label(title, 14, Color("d5e6eb")); label.custom_minimum_size.x = 120; label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; row.add_child(label)
	var slider := HSlider.new(); slider.min_value = minimum; slider.max_value = maximum; slider.step = step; slider.value = value; slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL; slider.custom_minimum_size.y = 28; row.add_child(slider); slider.value_changed.connect(callback)

func _schedule_rebuild() -> void:
	status.text = "ALTERAÇÕES NÃO SALVAS"
	build_timer.start()

func _build_preview() -> void:
	var previous_angle := pivot.rotation.y if is_instance_valid(pivot) else 0.0
	if is_instance_valid(pivot): pivot.free()
	if not viewport.has_node("PreviewWorld"):
		var world := Node3D.new(); world.name = "PreviewWorld"; viewport.add_child(world)
		var environment := WorldEnvironment.new(); var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color("132c45"); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("d8eaff"); env.ambient_light_energy = 0.85; environment.environment = env; world.add_child(environment)
		var light := DirectionalLight3D.new(); light.rotation_degrees = Vector3(-45,-35,0); light.light_energy = 1.6; world.add_child(light)
		_build_garage_space(world)
		var camera := Camera3D.new(); camera.position = Vector3(2.6,2.25,-3.8) if mototaxi else Vector3(2.8,2.6,7.0); camera.fov = 32 if mototaxi else 35; world.add_child(camera); camera.look_at(Vector3(0,.70,0) if mototaxi else Vector3(0,0.1,0), Vector3.UP); camera.make_current()
	var world := viewport.get_node("PreviewWorld") as Node3D
	pivot = Node3D.new(); pivot.rotation.y = previous_angle; world.add_child(pivot)
	preview_car = preload("res://scenes/f1_car.tscn").instantiate() as RacingCar; preview_car.build_default_visuals = false; preview_car.geometry_length_scale = 1.12; preview_car.freeze = true; pivot.add_child(preview_car)
	if mototaxi:
		var moto_identity := (load("res://resources/mototaxi_identity.tres") as PrototypeIdentity).duplicate(true) as PrototypeIdentity
		moto_identity.primary=primary; moto_identity.accent=accent; moto_identity.pilot_suit=suit; moto_identity.pilot_helmet=helmet
		moto_identity.pilot_outfit=moto_outfit; moto_identity.garage_tire_color=tire
		preview_assembly=PrototypeAssembly.new(); preview_assembly.car=preview_car; preview_assembly.identity=moto_identity; preview_car.add_child(preview_assembly)
		return
	var identity := (load("res://resources/p16lego_identity.tres") as PrototypeIdentity).duplicate(true) as PrototypeIdentity
	identity.primary = primary; identity.accent = accent; identity.garage_gradient_enabled = gradient_enabled; identity.garage_gradient_end = gradient_end; identity.pilot_suit = suit; identity.pilot_helmet = helmet; identity.garage_tire_color = tire; identity.garage_helmet_style = helmet_style; identity.garage_nickname = nickname.strip_edges(); identity.garage_text_color = text_color; identity.garage_text_offset = text_offset; identity.garage_text_scale = text_scale
	identity.garage_icon_path = icon_path; identity.garage_roof_accessory = roof_accessory; identity.garage_fire = fire
	preview_assembly = PrototypeAssembly.new(); preview_assembly.car = preview_car; preview_assembly.identity = identity; preview_car.add_child(preview_assembly)

func _build_garage_space(world: Node3D) -> void:
	# A compact workshop surrounds the actual car model in the preview viewport.
	RacingGeometry.box(world, Vector3(16, 0.15, 16), Vector3(0, -1.00, 0), Color("59646b"))
	RacingGeometry.box(world, Vector3(16, 6.8, 0.25), Vector3(0, 2.35, -5.4), Color("aebdc3"))
	RacingGeometry.box(world, Vector3(0.25, 6.8, 16), Vector3(-7.2, 2.35, 0), Color("8799a2"))
	# Roller door, masonry seams and structural beams.
	RacingGeometry.box(world, Vector3(5.5, 4.5, 0.08), Vector3(0, 1.30, -5.22), Color("435b69"))
	for i in range(10):
		RacingGeometry.box(world, Vector3(5.4, 0.045, 0.07), Vector3(0, -0.65 + i * 0.43, -5.15), Color("263d4b"))
	for x in [-3.0, 3.0]:
		RacingGeometry.box(world, Vector3(0.25, 5.0, 0.25), Vector3(x, 1.5, -5.10), Color("263746"))
	for x in [-5.8, -4.3, 4.3, 5.8]:
		RacingGeometry.box(world, Vector3(0.10, 6.5, 0.10), Vector3(x, 2.25, -5.20), Color("71878e"))
	RacingGeometry.box(world, Vector3(15, 0.2, 0.22), Vector3(0, 3.9, -5.05), Color("e1ad31"))
	# Painted working bay lines sit just above the floor.
	for x in [-3.1, 3.1]:
		RacingGeometry.box(world, Vector3(0.09, 0.012, 8.4), Vector3(x, -0.915, 0), Color("f1bd36"))
	RacingGeometry.box(world, Vector3(6.2, 0.012, 0.09), Vector3(0, -0.914, -3.8), Color("f1bd36"))
	# Toolbox and shelves establish a workshop rather than a plain studio.
	RacingGeometry.box(world, Vector3(1.35, 1.35, 0.65), Vector3(-4.35, -0.25, -4.55), Color("c3382f"))
	for y in [0.0, -0.32, -0.62]:
		RacingGeometry.box(world, Vector3(1.1, 0.045, 0.03), Vector3(-4.35, y, -4.20), Color("d5dadd"))
	RacingGeometry.box(world, Vector3(1.8, 0.1, 0.5), Vector3(4.5, 0.5, -4.85), Color("304655"))
	for i in range(3):
		RacingGeometry.box(world, Vector3(0.28, 0.48, 0.24), Vector3(3.95 + i * 0.53, 0.79, -4.78), [Color("df4b31"), Color("e8bb42"), Color("329dc1")][i])
	# Light panels are visible fixtures with local illumination.
	for x in [-3.3, 3.3]:
		var fixture := RacingGeometry.box(world, Vector3(2.2, 0.16, 0.16), Vector3(x, 3.45, -5.0), Color("f5e6b8"))
		var mat := fixture.material_override as StandardMaterial3D; mat.emission_enabled = true; mat.emission = Color("fff0c9"); mat.emission_energy_multiplier = 1.4
		var lamp := OmniLight3D.new(); lamp.position = Vector3(x, 3.0, -3.8); lamp.light_energy = 1.4; lamp.omni_range = 12; world.add_child(lamp)
	var sign := Label3D.new(); sign.text = "BRICK RUSH  /  OFICINA"; sign.font_size = 70; sign.pixel_size = 0.009; sign.position = Vector3(0, 3.45, -5.0); sign.modulate = Color("ffe192"); sign.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; world.add_child(sign)

func _preview_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT: dragging = event.pressed
	elif event is InputEventMouseMotion and dragging and is_instance_valid(pivot): pivot.rotation.y += event.relative.x * 0.012

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		closed.emit(); queue_free(); get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		if is_instance_valid(pivot): pivot.rotation.y += -0.2 if event.is_action_pressed("ui_left") else 0.2
		get_viewport().set_input_as_handled()

func _save() -> void:
	GameSelection.garage_icon_path = icon_path; GameSelection.garage_roof_accessory = roof_accessory; GameSelection.garage_fire = fire
	GameSelection.garage_gradient_enabled = gradient_enabled; GameSelection.garage_gradient_end = gradient_end
	GameSelection.garage_tire = tire; GameSelection.garage_suit = suit; GameSelection.garage_helmet = helmet; GameSelection.garage_helmet_style = helmet_style
	GameSelection.save_garage(primary, accent, nickname, text_color, text_offset, text_scale)
	status.text = "CARRO SALVO!"

func _save_mototaxi() -> void:
	GameSelection.mototaxi_outfit=moto_outfit
	GameSelection.save_mototaxi_garage(primary,accent,suit,helmet,tire)
	status.text="MOTOTÁXI SALVO!"

