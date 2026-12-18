extends Control

const MAPS := [
	{"id":"rio", "name":"RIO DE JANEIRO", "subtitle":"Cristo Redentor · montanha · baía", "image":"res://assets/ui/previews/maps/rio_concept_v2.png"},
	{"id":"egypt", "name":"CIRCUITO DAS PIRÂMIDES", "subtitle":"Egito · dunas · esfinge", "image":"res://assets/ui/previews/maps/egypt_concept_v2.png"},
	{"id":"saturn", "name":"ANÉIS DE SATURNO", "subtitle":"Espaço · anéis · prévia artística", "image":"res://assets/ui/previews/maps/saturn_concept.png"},
	{"id":"volcano", "name":"VULCÃO EM ERUPÇÃO", "subtitle":"3 retas longas · curvas S suaves · raio mínimo 80 m · salto de 16 m", "image":"res://assets/ui/previews/maps/volcano_layout.svg"},
	{"id":"interlagos", "name":"AUTÓDROMO DE INTERLAGOS", "subtitle":"São Paulo · 4.309 m · Senna S · Curva do Sol", "image":"res://assets/ui/previews/maps/interlagos_layout.svg"},
	{"id":"rio_reverse", "name":"RIO REVERSO", "subtitle":"Rio de Janeiro · sentido inverso", "image":"res://assets/ui/previews/maps/rio_concept_v2.png"},
	{"id":"egypt_reverse", "name":"EGITO REVERSO", "subtitle":"Circuito das Pirâmides · sentido inverso", "image":"res://assets/ui/previews/maps/egypt_concept_v2.png"},
	{"id":"saturn_reverse", "name":"SATURNO REVERSO", "subtitle":"Anéis de Saturno · sentido inverso", "image":"res://assets/ui/previews/maps/saturn_concept.png"},
	{"id":"interlagos_reverse", "name":"INTERLAGOS REVERSO", "subtitle":"Autódromo de Interlagos · sentido inverso", "image":"res://assets/ui/previews/maps/interlagos_layout.svg"},
]
# Only this entry is exposed in the player menu; the full roster remains in GameSelection.
const CARS := [
	{"id":"bluegt", "name":"BLUE GT TECHNIC", "subtitle":"Carro de competicao / numero 1", "image":"res://assets/ui/previews/cars/bluegt1.png"},
	{"id":"stock27", "name":"NASCAR 75 TECHNIC", "subtitle":"Branco / azul / vermelho", "image":"res://assets/ui/previews/cars/stock27.png"},
	{"id":"stock46", "name":"NASCAR 46 TECHNIC", "subtitle":"Azul / amarelo", "image":"res://assets/ui/previews/cars/stock46.png"},
	{"id":"stock88", "name":"NASCAR 88 TECHNIC", "subtitle":"Preto / dourado", "image":"res://assets/ui/previews/cars/stock88.png"},
	{"id":"p16lego", "name":"P16 LEGO", "subtitle":"Blocos · piloto LEGO", "image":"res://assets/ui/previews/cars/p16lego.png"},
	{"id":"mototaxi", "name":"MOTOTÁXI LEGO", "subtitle":"Moto de blocos · piloto LEGO", "image":"res://assets/ui/previews/cars/mototaxi.png"},
]
const RIO_WEATHER := [{"id":"sun", "name":"SOL CARIOCA"}, {"id":"rain", "name":"CHUVA"}, {"id":"night", "name":"NOITE"}]
const SATURN_WEATHER := [{"id":"space", "name":"ESPAÇO"}]
const VOLCANO_WEATHER := [{"id":"eruption", "name":"ERUPÇÃO AO ENTARDECER"}]
const EGYPT_WEATHER := [{"id":"sunset", "name":"PÔR DO SOL"}, {"id":"night", "name":"NOITE"}]
const INTERLAGOS_WEATHER := [{"id":"sun", "name":"DIA SECO"}, {"id":"rain", "name":"CHUVA"}]
const MODES := [
	{"id":"online", "name":"JOGAR ONLINE", "subtitle":"Salas online · teste experimental", "accent":"79d5ff"},
	{"id":"local", "name":"JOGAR LOCAL", "subtitle":"Dois jogadores no mesmo computador · circuito Rio", "accent":"f19c6d"},
	{"id":"arena", "name":"TREINAR", "subtitle":"Treino livre na pista escolhida", "accent":"79d5ff"},
	{"id":"ai", "name":"JOGAR CONTRA IA", "subtitle":"Corrida com dez carros", "accent":"f7c95a"},
	{"id":"options", "name":"OPÇÕES", "subtitle":"Volume e qualidade gráfica", "accent":"9be7d8"},
]
const LAP_OPTIONS := [3, 5, 8, 12]

var map_index := 0
var car_index := 0
var weather_index := 0
var mode_index := 0
var lap_index := 0
var rules_index := 0
const RULES := [
	{"id":"normal", "name":"CORRIDA NORMAL", "subtitle":"Corrida tradicional"},
	{"id":"desleal", "name":"CORRIDA DESLEAL", "subtitle":"Itens, armadilhas e rivalidade"},
]
var rules_name: Label
var rules_subtitle: Label
var mode_name: Label
var mode_subtitle: Label
var lap_name: Label
var map_image: TextureRect
var map_name: Label
var map_subtitle: Label
var car_image: TextureRect
var car_name: Label
var car_subtitle: Label
var weather_name: Label
var previous_weather := "sun"
var menu_screen: Control
var mode_buttons: Array[Button] = []
var menu_detail: Label
var menu_rules: Label
var menu_notice: Label
var choosing_mode := true
var screen := "modes"
var controls_player := 0
var capture_action := ""
var capture_kind := ""
const CONTROL_ROWS := [
	[{"id":"accelerate", "name":"ACELERAR"}, {"id":"brake", "name":"FREAR / RÉ"}, {"id":"handbrake", "name":"FREIO DE MÃO"}, {"id":"look_back", "name":"OLHAR PARA TRÁS"}, {"id":"left", "name":"ESQUERDA"}, {"id":"right", "name":"DIREITA"}, {"id":"camera", "name":"CÂMERA"}, {"id":"reset_car", "name":"RESTAURAR"}, {"id":"pause", "name":"PAUSAR"}, {"id":"wipe_lens", "name":"LIMPAR LENTE"}, {"id":"mute_audio", "name":"SOM"}, {"id":"camera_motion", "name":"MOVIMENTO CÂMERA"}, {"id":"fullscreen", "name":"TELA CHEIA"}, {"id":"use_item", "name":"USAR PODER"}, {"id":"discard_item", "name":"DESCARTAR PODER"}],
	[{"id":"p2_accelerate", "name":"ACELERAR"}, {"id":"p2_brake", "name":"FREAR / RÉ"}, {"id":"p2_handbrake", "name":"FREIO DE MÃO"}, {"id":"p2_look_back", "name":"OLHAR PARA TRÁS"}, {"id":"p2_left", "name":"ESQUERDA"}, {"id":"p2_right", "name":"DIREITA"}, {"id":"p2_camera", "name":"CÂMERA"}, {"id":"p2_reset", "name":"RESTAURAR"}, {"id":"p2_use_item", "name":"USAR PODER"}, {"id":"p2_discard_item", "name":"DESCARTAR PODER"}],
]

var garage_play: Button
var garage_back: Button
var customization: Control
var focus_tweens: Dictionary = {}
var rule_buttons: Array[Button] = []
var button_styles: Dictionary = {}
var mode_styles: Dictionary = {}
var menu_sound: AudioStreamPlayer
var menu_music: AudioStreamPlayer
var menu_playlist: Array[String] = []
var menu_playlist_index := 0
var last_menu_track_path := ""
const MENU_TRACK_PATHS := [
	"res://musica jogo/Italian Engine Riff.mp3",
	"res://musica jogo/Monaco Midnight.mp3",
	"res://musica jogo/Nocturnal Loops 1.mp3",
	"res://musica jogo/Nocturnal Loops 2.mp3",
	"res://musica jogo/Schoolyard Groove.mp3",
	"res://musica jogo/Vance's Victory Lap.mp3",
	"res://musica jogo/Victorious Return.mp3",
]

func _ready() -> void:
	_setup_menu_sound()
	_setup_menu_music()
	var selected_map_id: String = GameSelection.selected_map + ("_reverse" if GameSelection.reverse_track else "")
	for i in MAPS.size():
		if MAPS[i].id == selected_map_id: map_index = i
	var saved_car_id := "mototaxi" if GameSelection.selected_car == GameSelection.index_for("mototaxi") else "p16lego"
	car_index = 1 if saved_car_id == "mototaxi" else 0
	var saved_mode_id := "arena" if GameSelection.selected_mode == "training" else GameSelection.selected_mode
	for i in MODES.size():
		if MODES[i].id == saved_mode_id: mode_index = i
	for i in LAP_OPTIONS.size():
		if LAP_OPTIONS[i] == GameSelection.selected_laps: lap_index = i
	for i in _weather().size():
		if _weather()[i].id==GameSelection.selected_weather: weather_index=i
	rules_index = 1 if GameSelection.selected_rules == "desleal" else 0
	DriverInput.configure()
	_build()
	_refresh()
	_build_mode_screen()
	if GameSelection.return_to_online_lobby and is_instance_valid(GameSelection.online_lobby):
		GameSelection.return_to_online_lobby=false
		_show_online()

func _setup_menu_sound() -> void:
	menu_sound = AudioStreamPlayer.new()
	menu_sound.volume_db = -15.0
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = 22050
	var samples := PackedByteArray()
	samples.resize(2205 * 2)
	for i in 2205:
		var envelope := pow(1.0 - float(i) / 2205.0, 3.0)
		var sample := int(sin(TAU * 660.0 * float(i) / 22050.0) * envelope * 10000.0)
		samples.encode_s16(i * 2, sample)
	sound.data = samples
	menu_sound.stream = sound
	add_child(menu_sound)
	get_tree().node_added.connect(_connect_menu_sound)

func _connect_menu_sound(node: Node) -> void:
	if node is BaseButton and is_ancestor_of(node):
		node.pressed.connect(func(): menu_sound.play())

func _setup_menu_music() -> void:
	menu_music = AudioStreamPlayer.new()
	menu_music.name = "MenuPlaylist"
	menu_music.bus = "Music"
	menu_music.volume_db = -12.0
	menu_music.finished.connect(_play_next_menu_track)
	add_child(menu_music)
	menu_playlist.clear()
	for path in MENU_TRACK_PATHS:
		if FileAccess.file_exists(path):
			menu_playlist.append(path)
	_shuffle_menu_playlist()
	_play_next_menu_track()

func _shuffle_menu_playlist() -> void:
	for i in range(menu_playlist.size() - 1, 0, -1):
		var j := randi_range(0, i)
		var temporary: String = menu_playlist[i]
		menu_playlist[i] = menu_playlist[j]
		menu_playlist[j] = temporary
	if menu_playlist.size() > 1 and menu_playlist[0] == last_menu_track_path:
		var swap_index := randi_range(1, menu_playlist.size() - 1)
		var temporary: String = menu_playlist[0]
		menu_playlist[0] = menu_playlist[swap_index]
		menu_playlist[swap_index] = temporary
	menu_playlist_index = 0

func _play_next_menu_track() -> void:
	if menu_playlist.is_empty():
		return
	if menu_playlist_index >= menu_playlist.size():
		_shuffle_menu_playlist()
	var path := menu_playlist[menu_playlist_index]
	menu_playlist_index += 1
	last_menu_track_path = path
	var stream := _load_menu_mp3(path)
	if not is_instance_valid(stream):
		_play_next_menu_track()
		return
	menu_music.stream = stream
	menu_music.play()

func _load_menu_mp3(path: String) -> AudioStreamMP3:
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

func _exit_tree() -> void:
	if is_instance_valid(menu_music):
		menu_music.stop()

func _style(color: Color, radius := 14) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.corner_radius_top_left = radius; box.corner_radius_top_right = radius
	box.corner_radius_bottom_left = radius; box.corner_radius_bottom_right = radius
	box.content_margin_left = 18; box.content_margin_right = 18
	box.content_margin_top = 14; box.content_margin_bottom = 14
	return box

func _garage_card(color: Color) -> StyleBoxFlat:
	var box := _style(Color(0.025, 0.075, 0.13, 0.94), 2)
	box.border_width_top = 7
	box.border_color = color
	box.shadow_color = Color(0.0, 0.02, 0.05, 0.4)
	box.shadow_size = 12
	box.shadow_offset = Vector2(0, 5)
	return box

func _label(text: String, size: int, color := Color.WHITE) -> Label:
	var item := Label.new(); item.text = text; item.add_theme_font_size_override("font_size", size); item.add_theme_color_override("font_color", color)
	return item

func _arrow(text: String, action: Callable) -> Button:
	var button := Button.new(); button.text = text; button.custom_minimum_size = Vector2(48, 48); button.add_theme_font_size_override("font_size", 26)
	button.add_theme_stylebox_override("normal", _style(Color("214b6d"), 10)); button.add_theme_stylebox_override("hover", _style(Color("f7a52c"), 10)); button.pressed.connect(action)
	return button

func _preview() -> TextureRect:
	var image := TextureRect.new(); image.custom_minimum_size = Vector2(350, 215); image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.add_theme_stylebox_override("panel", _style(Color("152332"), 12))
	return image

func _build() -> void:
	var backdrop := TextureRect.new(); backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; backdrop.texture = load("res://assets/ui/previews/brick_rush_piloto_original.png"); backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(backdrop)
	var veil := ColorRect.new(); veil.color = Color(0.025, 0.07, 0.13, 0.62); veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); veil.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(veil)
	var root := MarginContainer.new(); root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); root.add_theme_constant_override("margin_left", 44); root.add_theme_constant_override("margin_right", 44); root.add_theme_constant_override("margin_top", 28); root.add_theme_constant_override("margin_bottom", 28); add_child(root)
	var column := VBoxContainer.new(); column.size_flags_horizontal = Control.SIZE_EXPAND_FILL; column.size_flags_vertical = Control.SIZE_EXPAND_FILL; column.add_theme_constant_override("separation", 15); root.add_child(column)
	var title_row := HBoxContainer.new(); title_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL; column.add_child(title_row)
	var title := TextureRect.new(); title.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; title.texture = load("res://assets/ui/previews/brick_rush_graffiti.png"); title.custom_minimum_size = Vector2(240, 60); title.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; title_row.add_child(title)
	var spacer := Control.new(); spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL; title_row.add_child(spacer)
	var back := Button.new(); garage_back = back; back.text = "‹  VOLTAR AOS MODOS"; back.pressed.connect(func():
		if MODES[mode_index].id in ["local", "ai"]: _show_rules()
		else: _back_to_modes()); back.add_theme_stylebox_override("normal", _style(Color("214b6d"), 10)); back.add_theme_stylebox_override("hover", _style(Color("f7a52c"), 10)); title_row.add_child(back)
	var hint := _label("ESCOLHA SEU DESAFIO  /  PISTA  ·  CARRO  ·  CLIMA", 15, Color.WHITE); hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL; column.add_child(hint)
	var mode_card := PanelContainer.new(); mode_card.custom_minimum_size.y = 124; mode_card.add_theme_stylebox_override("panel", _style(Color("112534"), 12)); column.add_child(mode_card)
	var mode_box := VBoxContainer.new(); mode_box.add_theme_constant_override("separation", 4); mode_card.add_child(mode_box)
	var mode_row := HBoxContainer.new(); mode_row.add_theme_constant_override("separation", 14); mode_box.add_child(mode_row)
	mode_row.add_child(_arrow("‹", func(): _cycle_mode(-1); _refresh()))
	var mode_words := VBoxContainer.new(); mode_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL; mode_row.add_child(mode_words)
	mode_words.add_child(_label("00  MODO DE JOGO", 13, Color("a8bbc6")))
	mode_name = _label("", 22); mode_words.add_child(mode_name)
	mode_subtitle = _label("", 14, Color("c6d6dd")); mode_words.add_child(mode_subtitle)
	mode_row.add_child(_arrow("›", func(): _cycle_mode(1); _refresh()))
	var rules_row := HBoxContainer.new(); rules_row.add_theme_constant_override("separation", 12); mode_box.add_child(rules_row)
	rules_row.add_child(_label("REGRAS", 13, Color("a8bbc6")))
	rules_row.add_child(_arrow("‹", func(): rules_index = posmod(rules_index - 1, RULES.size()); _refresh()))
	rules_name = _label("", 17, Color("f7c95a")); rules_row.add_child(rules_name)
	rules_row.add_child(_arrow("›", func(): rules_index = posmod(rules_index + 1, RULES.size()); _refresh()))
	rules_subtitle = _label("", 14, Color("c6d6dd")); rules_subtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL; rules_row.add_child(rules_subtitle)
	var laps_row := HBoxContainer.new(); laps_row.alignment = BoxContainer.ALIGNMENT_CENTER; laps_row.add_theme_constant_override("separation", 8); rules_row.add_child(laps_row)
	laps_row.add_child(_label("VOLTAS", 13, Color("a8bbc6")))
	laps_row.add_child(_arrow("‹", func(): lap_index = posmod(lap_index - 1, LAP_OPTIONS.size()); _refresh()))
	lap_name = _label("", 16, Color("f7c95a")); lap_name.custom_minimum_size.x = 112; lap_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; laps_row.add_child(lap_name)
	laps_row.add_child(_arrow("›", func(): lap_index = posmod(lap_index + 1, LAP_OPTIONS.size()); _refresh()))
	mode_card.hide(); var cards := HBoxContainer.new(); cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL; cards.size_flags_vertical = Control.SIZE_EXPAND_FILL; cards.add_theme_constant_override("separation", 22); column.add_child(cards)
	var map_card := PanelContainer.new(); map_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL; map_card.add_theme_stylebox_override("panel", _garage_card(Color("34c3e7"))); cards.add_child(map_card)
	var map_box := VBoxContainer.new(); map_box.add_theme_constant_override("separation", 10); map_card.add_child(map_box)
	map_box.add_child(_label("01   ESCOLHA A PISTA", 17, Color("79d5ff")))
	map_image = _preview(); map_image.custom_minimum_size = Vector2(350, 215); map_image.size_flags_horizontal = Control.SIZE_EXPAND_FILL; map_box.add_child(map_image)
	var map_controls := HBoxContainer.new(); map_box.add_child(map_controls)
	map_controls.add_child(_arrow("‹", func(): _cycle_map(-1); _refresh()))
	var map_words := VBoxContainer.new(); map_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL; map_controls.add_child(map_words)
	map_name = _label("", 22); map_words.add_child(map_name); map_subtitle = _label("", 14, Color("b7c7cf")); map_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; map_subtitle.custom_minimum_size.y = 40; map_subtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL; map_words.add_child(map_subtitle)
	map_controls.add_child(_arrow("›", func(): _cycle_map(1); _refresh()))
	map_box.add_child(_label("ESCOLHA SEU PRÓXIMO DESAFIO", 12, Color("79d5ff")))
	var car_card := PanelContainer.new(); car_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL; car_card.add_theme_stylebox_override("panel", _garage_card(Color("f6ad29"))); cards.add_child(car_card)
	var car_box := VBoxContainer.new(); car_box.add_theme_constant_override("separation", 10); car_card.add_child(car_box)
	car_box.add_child(_label("02   SEU CARRO", 17, Color("f7c95a")))
	car_image = _preview(); car_box.add_child(car_image)
	var car_controls := HBoxContainer.new(); car_box.add_child(car_controls)
	car_controls.add_child(_arrow("‹", func(): car_index = posmod(car_index - 1, CARS.size()); _refresh()))
	var car_words := VBoxContainer.new(); car_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL; car_controls.add_child(car_words)
	car_name = _label("", 22); car_words.add_child(car_name); car_subtitle = _label("", 14, Color("b7c7cf")); car_words.add_child(car_subtitle)
	car_controls.add_child(_arrow("›", func(): car_index = posmod(car_index + 1, CARS.size()); _refresh()))
	car_box.add_child(_label("PRONTO PARA ACELERAR", 12, Color("f7c95a")))
	var customize := Button.new(); customize.name="CustomizeVehicle"; customize.text = "PERSONALIZAR  ›"; customize.custom_minimum_size.y = 48; customize.add_theme_stylebox_override("normal", _style(Color("214b6d"), 12)); customize.pressed.connect(_show_customization); car_box.add_child(customize)
	var weather_card := PanelContainer.new(); weather_card.custom_minimum_size.x = 275; weather_card.add_theme_stylebox_override("panel", _garage_card(Color("ef6047"))); cards.add_child(weather_card)
	var weather_box := VBoxContainer.new(); weather_box.add_theme_constant_override("separation", 14); weather_card.add_child(weather_box)
	weather_box.add_child(_label("03   PREPARE A CORRIDA", 17, Color("f19c6d")))
	rules_row.remove_child(laps_row); weather_box.add_child(laps_row)
	weather_name = _label("", 23); weather_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; weather_name.custom_minimum_size.y = 104; weather_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; weather_box.add_child(weather_name)
	var climate_controls := HBoxContainer.new(); climate_controls.alignment = BoxContainer.ALIGNMENT_CENTER; weather_box.add_child(climate_controls)
	climate_controls.add_child(_arrow("‹", func(): weather_index = posmod(weather_index - 1, _weather().size()); _refresh()))
	climate_controls.add_child(_arrow("›", func(): weather_index = posmod(weather_index + 1, _weather().size()); _refresh()))
	var climate_help := _label("O clima altera luz e atmosfera de cada mapa.", 14, Color("b7c7cf")); climate_help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; weather_box.add_child(climate_help)
	var explosion_toggle := CheckButton.new()
	explosion_toggle.text = "EXPLOSÃO DO CARRO"
	explosion_toggle.button_pressed = GameSelection.explosion_enabled
	explosion_toggle.add_theme_font_size_override("font_size", 15)
	explosion_toggle.toggled.connect(func(enabled: bool): GameSelection.explosion_enabled = enabled)
	weather_box.add_child(explosion_toggle)
	var ghost_toggle := CheckButton.new()
	ghost_toggle.text = "MODO FANTASMA"
	ghost_toggle.button_pressed = GameSelection.ghost_enabled
	ghost_toggle.tooltip_text = "Ligado: carros atravessam uns aos outros. Desligado: carros colidem."
	ghost_toggle.add_theme_font_size_override("font_size", 15)
	ghost_toggle.toggled.connect(func(enabled: bool): GameSelection.ghost_enabled = enabled)
	weather_box.add_child(ghost_toggle)
	var fill := Control.new(); fill.size_flags_vertical = Control.SIZE_EXPAND_FILL; weather_box.add_child(fill)
	var play := Button.new(); garage_play = play; play.text = "CORRER"; play.custom_minimum_size = Vector2(0, 62); play.add_theme_font_size_override("font_size", 23); play.add_theme_stylebox_override("normal", _gradient_button_style(true)); play.add_theme_color_override("font_color", Color("172a47")); play.add_theme_color_override("font_focus_color", Color("172a47")); play.add_theme_color_override("font_hover_color", Color("172a47")); play.add_theme_stylebox_override("hover", _style(Color("ffcf55"), 12)); play.pressed.connect(_play); weather_box.add_child(play)

func _weather() -> Array:
	var base: String = str(MAPS[map_index].id).trim_suffix("_reverse")
	return RIO_WEATHER if base == "rio" else (SATURN_WEATHER if base == "saturn" else (VOLCANO_WEATHER if base == "volcano" else (INTERLAGOS_WEATHER if base == "interlagos" else EGYPT_WEATHER)))

func _cycle_map(direction: int) -> void:
	if MODES[mode_index].id == "local":
		var local_tracks := ["rio", "interlagos", "rio_reverse", "interlagos_reverse"]
		var current := local_tracks.find(str(MAPS[map_index].id))
		map_index = MAPS.find_custom(func(entry: Dictionary): return entry.id == local_tracks[posmod(current + direction, local_tracks.size())])
	else: map_index = posmod(map_index + direction, MAPS.size())
	weather_index = 0
	if MAPS[map_index].id == "volcano": _force_volcano_mode()

func _cycle_mode(direction: int) -> void:
	if MAPS[map_index].id == "volcano":
		mode_index = 3 if MODES[mode_index].id == "arena" and direction > 0 else (2 if MODES[mode_index].id == "ai" and direction < 0 else (2 if direction < 0 else 3))
	else:
		mode_index = posmod(mode_index + direction, MODES.size())

func _force_volcano_mode() -> void:
	if MODES[mode_index].id not in ["arena", "ai"]: mode_index = 2

func _refresh() -> void:
	if MAPS[map_index].id == "volcano": _force_volcano_mode()
	var mode: Dictionary = MODES[mode_index]
	mode_name.text = mode.name
	mode_name.add_theme_color_override("font_color", Color(mode.accent))
	mode_subtitle.text = mode.subtitle
	rules_name.text = RULES[rules_index].name
	rules_subtitle.text = RULES[rules_index].subtitle
	lap_name.text = "%d VOLTAS" % LAP_OPTIONS[lap_index]
	if MODES[mode_index].id == "local" and str(MAPS[map_index].id).trim_suffix("_reverse") not in ["rio", "interlagos"]: map_index = 0
	if CARS[car_index].id == "mototaxi" and (MODES[mode_index].id != "arena" or str(MAPS[map_index].id).trim_suffix("_reverse") != "rio"):
		car_index=0
	var map: Dictionary = MAPS[map_index]
	var preview_path: String = str(map.image)
	map_image.texture = load(preview_path) as Texture2D if not preview_path.is_empty() and ResourceLoader.exists(preview_path) else null
	map_name.text = map.name; map_subtitle.text = "Corrida local em tela dividida" if MODES[mode_index].id == "local" else map.subtitle
	var car: Dictionary = CARS[car_index]
	var customize_button := find_child("CustomizeVehicle",true,false) as Button
	if customize_button:
		customize_button.disabled = car.id == "bluegt"
		customize_button.text = "PINTURA DA REFERENCIA" if car.id == "bluegt" else "PERSONALIZAR  >"
	car_image.texture = load(car.image) as Texture2D; car_name.text = car.name; car_subtitle.text = car.subtitle
	var options := _weather(); weather_index = posmod(weather_index, options.size())
	weather_name.text = options[weather_index].name

func _play() -> void:
	var mode: Dictionary = MODES[mode_index]
	GameSelection.selected_mode = mode.id
	GameSelection.selected_laps = LAP_OPTIONS[lap_index]
	GameSelection.selected_rules = RULES[rules_index].id
	if mode.id == "online":
		mode_subtitle.text = "Online sera ativado com salas privadas em uma proxima etapa."
		return
	var track_id: String = MAPS[map_index].id
	GameSelection.reverse_track = track_id.ends_with("_reverse")
	GameSelection.selected_map = track_id.trim_suffix("_reverse")
	GameSelection.selected_weather = _weather()[weather_index].id
	GameSelection.selected_car = GameSelection.index_for(CARS[car_index].id)
	if CARS[car_index].id == "mototaxi" and (mode.id != "arena" or GameSelection.selected_map != "rio"):
		GameSelection.selected_car = GameSelection.index_for("p16lego")
	GameSelection.launched_from_menu = true
	if mode.id == "arena":
		GameSelection.selected_mode = "training"
		var paths := {"rio":"res://scenes/cristo_technic.tscn", "egypt":"res://scenes/egypt_pyramids.tscn", "saturn":"res://scenes/saturn_race.tscn", "volcano":"res://scenes/volcano_race.tscn", "interlagos":"res://scenes/interlagos.tscn"}
		LoadingScreen.load_scene(paths[GameSelection.selected_map])
	elif mode.id == "local":
		LoadingScreen.load_scene("res://scenes/cristo_technic.tscn")
	else:
		var paths := {"rio":"res://scenes/cristo_technic.tscn", "egypt":"res://scenes/egypt_pyramids.tscn", "saturn":"res://scenes/saturn_race.tscn", "volcano":"res://scenes/volcano_race.tscn", "interlagos":"res://scenes/interlagos.tscn"}
		LoadingScreen.load_scene(paths[GameSelection.selected_map])

func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(customization): return
	if event.is_action_pressed("ui_cancel"):
		if screen == "garage":
			if MODES[mode_index].id in ["local", "ai"]: _show_rules()
			else: _back_to_modes()
		elif screen == "controls": _show_options()
		elif screen in ["rules", "options", "online", "ranking"]: _back_to_modes()
		else: return
		get_viewport().set_input_as_handled()
		return
	if screen == "garage" and event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_LEFT: car_index = posmod(car_index - 1, CARS.size())
			KEY_RIGHT: car_index = posmod(car_index + 1, CARS.size())
			KEY_UP: _cycle_map(-1)
			KEY_DOWN: weather_index = posmod(weather_index + 1, _weather().size())
			_: return
		_refresh()
		get_viewport().set_input_as_handled()

func _build_mode_screen() -> void:
	menu_screen = Control.new()
	menu_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(menu_screen)
	_back_to_modes()

func _screen_base(title: String, subtitle: String) -> void:
	for child in menu_screen.get_children():
		menu_screen.remove_child(child)
		child.queue_free()
	var artwork := TextureRect.new(); artwork.texture = load("res://assets/ui/previews/brick_rush_piloto_original.png"); artwork.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); artwork.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; artwork.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; artwork.mouse_filter = Control.MOUSE_FILTER_IGNORE; menu_screen.add_child(artwork)
	var logo_font := SystemFont.new(); logo_font.font_names = PackedStringArray(["Ink Free", "Segoe Print", "Arial"]); logo_font.font_weight = 700; logo_font.font_italic = false
	var brand := TextureRect.new(); brand.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; brand.texture = load("res://assets/ui/previews/brick_rush_graffiti.png"); brand.position = Vector2(42, -2); brand.size = Vector2(405, 110); brand.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; brand.mouse_filter = Control.MOUSE_FILTER_IGNORE; menu_screen.add_child(brand)
	var tagline := _label("ANOTHER BRICK IN THE RUSH", 14, Color("f1e9dd")); tagline.position = Vector2(104, 99); tagline.add_theme_font_override("font", logo_font); menu_screen.add_child(tagline)
	var heading := _label(title, 14, Color("30455b")); heading.position = Vector2(58, 132); menu_screen.add_child(heading)
	menu_notice = _label(subtitle, 15, Color("243c52")); menu_notice.position = Vector2(58, 627); menu_screen.add_child(menu_notice)

func _gradient_button_style(selected: bool) -> StyleBoxTexture:
	if button_styles.has(selected): return button_styles[selected]
	var image := Image.create(256, 64, false, Image.FORMAT_RGBA8)
	var top_left := Color("ffda55") if selected else Color("164d72")
	var bottom_right := Color("f18b27") if selected else Color("102943")
	for y in image.get_height():
		for x in image.get_width():
			var point := Vector2(x + 0.5, y + 0.5)
			var center := Vector2(clampf(point.x, 18.0, 238.0), clampf(point.y, 18.0, 46.0))
			var alpha := clampf(18.5 - point.distance_to(center), 0.0, 1.0)
			var blend := clampf(float(x) / 255.0 * 0.62 + float(y) / 63.0 * 0.38, 0.0, 1.0)
			var color := top_left.lerp(bottom_right, blend)
			color = color.lightened(0.08 * (1.0 - float(y) / 63.0))
			color.a = alpha if selected else alpha * 0.90
			image.set_pixel(x, y, color)
	var style := StyleBoxTexture.new()
	style.texture = ImageTexture.create_from_image(image)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_texture_margin(side, 20.0)
		style.set_content_margin(side, 18.0 if side == SIDE_LEFT or side == SIDE_RIGHT else 14.0)
	button_styles[selected] = style
	return style

func _menu_button(text: String, y: float, action: Callable) -> Button:
	var button := Button.new(); button.text = text; button.position = Vector2(58, y); button.size = Vector2(455, 46); button.pivot_offset = Vector2(227.5, 23); button.alignment = HORIZONTAL_ALIGNMENT_LEFT; button.add_theme_font_size_override("font_size", 19)
	button.add_theme_stylebox_override("normal", _gradient_button_style(false))
	button.add_theme_stylebox_override("hover", _gradient_button_style(true))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("pressed", _gradient_button_style(true))
	button.add_theme_color_override("font_hover_color", Color("172a47"))
	button.add_theme_color_override("font_focus_color", Color("172a47"))
	button.pressed.connect(action)
	button.mouse_entered.connect(func(): button.grab_focus())
	button.focus_entered.connect(func(): _animate_button(button, true))
	button.focus_exited.connect(func(): _animate_button(button, false))
	menu_screen.add_child(button)
	return button

func _animate_button(button: Button, selected: bool) -> void:
	if focus_tweens.has(button) and is_instance_valid(focus_tweens[button]): focus_tweens[button].kill()
	button.add_theme_stylebox_override("normal", _gradient_button_style(selected))
	button.add_theme_color_override("font_color", Color("172a47") if selected else Color.WHITE)
	var tween := create_tween(); focus_tweens[button] = tween
	tween.tween_property(button, "scale", Vector2(1.04, 1.12) if selected else Vector2.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _mode_style(selected: bool) -> StyleBoxTexture:
	if mode_styles.has(selected): return mode_styles[selected]
	var img:=Image.create(512,72,false,Image.FORMAT_RGBA8)
	for y in 72:
		for x in 512:
			var edge:=float(72-y)*0.23
			if x < edge or x > 511.0-edge: continue
			var t:=float(x)/511.0
			var color:=Color("ffdd63").lerp(Color("ed9e17"),t) if selected else Color("20252e").lerp(Color("10151e"),t)
			if x>390 and int((x+y*0.55)/22)%3==0: color=color.lightened(.08)
			if y<2 or y>69: color=color.lightened(.16)
			color.a=.97 if selected else .94
			img.set_pixel(x,y,color)
	var style:=StyleBoxTexture.new(); style.texture=ImageTexture.create_from_image(img)
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]: style.set_texture_margin(side, 18)
	mode_styles[selected]=style
	return style

func _mode_button(index: int, action: Callable) -> Button:
	var layouts := [
		{"position": Vector2(44, 166), "size": Vector2(562, 232)},
		{"position": Vector2(44, 412), "size": Vector2(366, 210)},
		{"position": Vector2(426, 412), "size": Vector2(366, 210)},
		{"position": Vector2(622, 166), "size": Vector2(614, 232)},
		{"position": Vector2(808, 412), "size": Vector2(428, 210)},
	]
	var accent_colors := [Color("287bd2"), Color("ed9852"), Color("3fb78a"), Color("e4403e"), Color("e4b444")]
	var image_paths := [
		"res://assets/ui/previews/maps/rio_concept_v2.png",
		"res://assets/ui/previews/cars/p16lego.png",
		"res://assets/ui/previews/maps/egypt_preview.png",
		"res://assets/ui/previews/maps/saturn_concept.png",
		"res://assets/ui/previews/lego_racing_cover.png",
	]
	var details: Array[String] = ["ENCONTRE UMA SALA E CORRA COM OUTROS JOGADORES", "DOIS JOGADORES NA MESMA TELA", "TREINE EM CIRCUITOS E MELHORE SEU TEMPO", "DISPUTE COM A INTELIGÊNCIA ARTIFICIAL", "VOLUME E QUALIDADE GRÁFICA"]
	var layout: Dictionary = layouts[index]
	var button := Button.new()
	button.position = layout.position
	button.size = layout.size
	button.pivot_offset = button.size * 0.5
	button.add_theme_stylebox_override("normal", _style(Color(0, 0, 0, 0), 0))
	button.add_theme_stylebox_override("hover", _style(Color(0, 0, 0, 0), 0))
	button.add_theme_stylebox_override("pressed", _style(Color(0, 0, 0, 0), 0))
	button.add_theme_stylebox_override("focus", _style(Color(0, 0, 0, 0), 0))
	var image := TextureRect.new()
	image.texture = load(image_paths[index])
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(image)
	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.035, 0.06, 0.37)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(shade)
	var title_band := ColorRect.new()
	title_band.color = accent_colors[index]
	title_band.position = Vector2.ZERO
	title_band.size = Vector2(button.size.x, 48)
	title_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(title_band)
	var title := _label(MODES[index].name, 19, Color.WHITE)
	title.position = Vector2(16, 11)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(title)
	var subtitle := _label(details[index], 11, Color("f1f3f4"))
	subtitle.position = Vector2(17, button.size.y - 44)
	subtitle.size = Vector2(button.size.x - 34, 32)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(subtitle)
	var focus_ring := Panel.new()
	focus_ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	focus_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_ring.visible = false
	var outline := _style(Color(0, 0, 0, 0), 0)
	outline.content_margin_left = 0
	outline.content_margin_right = 0
	outline.content_margin_top = 0
	outline.content_margin_bottom = 0
	outline.border_width_left = 3
	outline.border_width_top = 3
	outline.border_width_right = 3
	outline.border_width_bottom = 3
	outline.border_color = Color("fff0a8")
	focus_ring.add_theme_stylebox_override("panel", outline)
	button.add_child(focus_ring)
	button.pressed.connect(action)
	button.mouse_entered.connect(func(): button.grab_focus())
	button.focus_entered.connect(func():
		focus_ring.show()
		var tween := create_tween()
		tween.tween_property(button, "scale", Vector2(1.018, 1.035), 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
	button.focus_exited.connect(func():
		focus_ring.hide()
		var tween := create_tween()
		tween.tween_property(button, "scale", Vector2.ONE, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
	menu_screen.add_child(button)
	return button

func _back_to_modes() -> void:
	screen = "modes"; choosing_mode = true; menu_screen.show(); mode_buttons.clear(); focus_tweens.clear()
	_screen_base("", "")
	var shade_image:=Image.create(512,1,false,Image.FORMAT_RGBA8)
	for x in 512:
		var alpha:=.84 * (1.0-smoothstep(.30,.94,float(x)/511.0))
		shade_image.set_pixel(x,0,Color(.03,.04,.06,alpha))
	var shade:=TextureRect.new(); shade.texture=ImageTexture.create_from_image(shade_image); shade.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); shade.mouse_filter=Control.MOUSE_FILTER_IGNORE; menu_screen.add_child(shade); menu_screen.move_child(shade,1)
	for i in MODES.size():
		var button := _mode_button(i, func(): mode_index = i; _continue_from_mode())
		button.focus_entered.connect(func(): mode_index = i)
		mode_buttons.append(button)
	var focus_map := [
		{"left": -1, "right": 3, "up": -1, "down": 1},
		{"left": -1, "right": 2, "up": 0, "down": -1},
		{"left": 1, "right": 4, "up": 3, "down": -1},
		{"left": 0, "right": -1, "up": -1, "down": 4},
		{"left": 2, "right": -1, "up": 3, "down": -1},
	]
	for index in mode_buttons.size():
		var button := mode_buttons[index]
		var neighbors: Dictionary = focus_map[index]
		for direction in ["left", "right", "up", "down"]:
			var target_index: int = neighbors[direction]
			if target_index >= 0:
				button.set("focus_neighbor_" + direction, button.get_path_to(mode_buttons[target_index]))
	mode_buttons[clampi(mode_index, 0, mode_buttons.size() - 1)].grab_focus()
	var ranking_button := _menu_button("RANKING SEMANAL  ›", 654, _show_ranking)
	ranking_button.position = Vector2(58, 654); ranking_button.size = Vector2(455, 46)

func _show_ranking() -> void:
	screen = "ranking"; choosing_mode = true; menu_screen.show(); focus_tweens.clear()
	_screen_base("RANKING SEMANAL", "RIO · CORRIDA NORMAL · 3 VOLTAS")
	var card := PanelContainer.new(); card.position = Vector2(530, 142); card.size = Vector2(650, 470)
	card.add_theme_stylebox_override("panel", _style(Color("102943"), 18)); menu_screen.add_child(card)
	var content := VBoxContainer.new(); content.add_theme_constant_override("separation", 14); card.add_child(content)
	var period_row := HBoxContainer.new(); content.add_child(period_row)
	var result_label := _label("CARREGANDO RANKING…", 15, Color("c6d6dd")); result_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL; period_row.add_child(result_label)
	var current_button := _arrow("ATUAL", func(): _load_ranking("current", result_label, content))
	var previous_button := _arrow("ANTERIOR", func(): _load_ranking("previous", result_label, content))
	period_row.add_child(current_button); period_row.add_child(previous_button)
	var wins_title := _label("VITÓRIAS DA SEMANA", 19, Color("f7c95a")); content.add_child(wins_title)
	var wins_rows := VBoxContainer.new(); wins_rows.name = "WinsRows"; wins_rows.add_theme_constant_override("separation", 5); content.add_child(wins_rows)
	var lap_title := _label("MELHOR VOLTA", 19, Color("79d5ff")); content.add_child(lap_title)
	var lap_rows := VBoxContainer.new(); lap_rows.name = "LapRows"; lap_rows.add_theme_constant_override("separation", 5); content.add_child(lap_rows)
	var back := _menu_button("‹  VOLTAR AOS MODOS", 654, _back_to_modes); back.position = Vector2(58, 654)
	var ranking_enabled := bool(ProjectSettings.get_setting("application/config/ranking_public_enabled", false)) and not str(ProjectSettings.get_setting("application/config/ranking_api_url", "")).strip_edges().trim_suffix("/").is_empty()
	if ranking_enabled:
		var ranked := _menu_button("ENTRAR NA CORRIDA RANQUEADA  ›", 596, _open_ranked_from_ranking); ranked.position = Vector2(58, 596); ranked.size = Vector2(455, 46)
	_load_ranking("current", result_label, content)

func _open_ranked_from_ranking() -> void:
	_show_online()
	var lobby: Node = GameSelection.online_lobby
	if is_instance_valid(lobby): lobby.call_deferred("open_ranked_queue")

func _load_ranking(period: String, status: Label, content: VBoxContainer) -> void:
	status.text = "RANKING ONLINE FECHADO NESTA VERSÃO" if not bool(ProjectSettings.get_setting("application/config/ranking_public_enabled", false)) else "BUSCANDO RESULTADOS…"
	for rows_name in ["WinsRows", "LapRows"]:
		var rows := content.get_node_or_null(rows_name) as VBoxContainer
		if rows == null: continue
		for child in rows.get_children(): child.queue_free()
	var wins := content.get_node("WinsRows") as VBoxContainer
	var laps := content.get_node("LapRows") as VBoxContainer
	if not bool(ProjectSettings.get_setting("application/config/ranking_public_enabled", false)):
		wins.add_child(_label("Resultados oficiais aparecerão aqui quando a leitura pública for ativada.", 14, Color("c6d6dd")))
		return
	var base_url := str(ProjectSettings.get_setting("application/config/ranking_api_url", "")).trim_suffix("/")
	if base_url.is_empty(): status.text = "ENDEREÇO DO RANKING NÃO CONFIGURADO"; return
	var request := HTTPRequest.new(); add_child(request)
	request.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray):
		request.queue_free()
		if result != HTTPRequest.RESULT_SUCCESS or code != 200:
			status.text = "NÃO FOI POSSÍVEL CARREGAR O RANKING"; return
		var parsed = JSON.parse_string(body.get_string_from_utf8())
		if not parsed is Dictionary: status.text = "RESPOSTA DE RANKING INVÁLIDA"; return
		var payload: Dictionary = parsed
		var week := str(payload.get("week", payload.get("week_start", "")))
		status.text = "SEMANA DE %s" % week.substr(0, 10) if week.length() >= 10 else "RESULTADOS OFICIAIS"
		var wins_data: Array = payload.get("wins", payload.get("categories", {}).get("wins", []))
		var laps_data: Array = payload.get("fastest_laps", payload.get("categories", {}).get("best_lap", []))
		for index in mini(wins_data.size(), 8):
			var row: Dictionary = wins_data[index]
			wins.add_child(_label("%02d   %-24s  %s VITÓRIAS" % [int(row.get("place", index + 1)), str(row.get("name", row.get("pilot_name", "PILOTO"))), str(row.get("wins", 0))], 16, Color.WHITE))
		for index in mini(laps_data.size(), 8):
			var row: Dictionary = laps_data[index]
			var millis := int(row.get("best_lap_ms", 0)); var time_text := "%d:%02d.%03d" % [millis / 60000, (millis / 1000) % 60, millis % 1000]
			laps.add_child(_label("%02d   %-24s  %s" % [int(row.get("place", index + 1)), str(row.get("name", row.get("pilot_name", "PILOTO"))), time_text], 16, Color.WHITE))
	)
	var request_error := request.request(base_url + "/ranking?week=" + period)
	if request_error != OK: request.queue_free(); status.text = "NÃO FOI POSSÍVEL CONECTAR AO RANKING"

func _continue_from_mode() -> void:
	match MODES[mode_index].id:
		"online": _show_online()
		"options": _show_options()
		"arena": rules_index = 0; _show_garage()
		"local", "ai": _show_rules()

func _show_rules() -> void:
	screen = "rules"; choosing_mode = true; menu_screen.show(); rule_buttons.clear(); focus_tweens.clear()
	_screen_base("ESCOLHA AS REGRAS", "")
	var normal := _choice_card("CORRIDA NORMAL", "CORRIDA TRADICIONAL", "res://assets/ui/previews/maps/rio_concept_v2.png", Color("287bd2"), Vector2(82, 178), Vector2(536, 382), func(): rules_index = 0; _show_garage())
	var unfair := _choice_card("CORRIDA DESLEAL", "ITENS, ARMADILHAS E RIVALIDADE", "res://assets/ui/previews/maps/egypt_concept_v2.png", Color("d53c36"), Vector2(640, 178), Vector2(536, 382), func(): rules_index = 1; _show_garage())
	var back := _menu_button("‹  VOLTAR", 590, _back_to_modes)
	back.position.x = 82
	back.size.x = 300
	rule_buttons = [normal, unfair, back]
	rule_buttons[clampi(rules_index, 0, 1)].grab_focus()

func _choice_card(title_text: String, subtitle_text: String, image_path: String, accent: Color, at: Vector2, dimensions: Vector2, action: Callable) -> Button:
	var button := Button.new()
	button.position = at
	button.size = dimensions
	button.pivot_offset = dimensions * 0.5
	for state in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var image := TextureRect.new()
	image.texture = load(image_path)
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(image)
	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.035, 0.06, 0.42)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(shade)
	var banner := ColorRect.new()
	banner.color = accent
	banner.size = Vector2(dimensions.x, 54)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(banner)
	var title := _label(title_text, 24)
	title.position = Vector2(18, 13)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(title)
	var subtitle := _label(subtitle_text, 15, Color("f1f3f4"))
	subtitle.position = Vector2(18, dimensions.y - 46)
	subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(subtitle)
	var focus_ring := Panel.new()
	focus_ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	focus_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_ring.visible = false
	var outline := _style(Color(0, 0, 0, 0), 0)
	outline.content_margin_left = 0
	outline.content_margin_right = 0
	outline.content_margin_top = 0
	outline.content_margin_bottom = 0
	outline.border_width_left = 4
	outline.border_width_top = 4
	outline.border_width_right = 4
	outline.border_width_bottom = 4
	outline.border_color = Color("fff0a8")
	focus_ring.add_theme_stylebox_override("panel", outline)
	button.add_child(focus_ring)
	button.pressed.connect(action)
	button.mouse_entered.connect(func(): button.grab_focus())
	button.focus_entered.connect(func(): focus_ring.show())
	button.focus_exited.connect(func(): focus_ring.hide())
	menu_screen.add_child(button)
	return button

func _show_online() -> void:
	screen="online"; choosing_mode=true; menu_screen.show(); focus_tweens.clear()
	_screen_base("SALA ONLINE EXPERIMENTAL", "")
	var lobby = GameSelection.online_lobby
	if is_instance_valid(lobby) and lobby.connecting:
		lobby.reparent(menu_screen); lobby.show(); lobby.keep_connection=false
		lobby.call_deferred("show_tournament_ceremony_if_ready")
	else:
		lobby = preload("res://scripts/online_lobby.gd").new(); menu_screen.add_child(lobby)
		GameSelection.online_lobby=lobby
	lobby.back_requested.connect(_back_to_modes)
	lobby.room_updated.connect(func(state: Dictionary):
		if bool(state.get("grid_room", false)) and not lobby.keep_connection:
			_launch_online_test.call_deferred(lobby, state)
	)
	lobby.customize_requested.connect(func():
		_show_customization()
		customization.closed.connect(func():
			if is_instance_valid(lobby): lobby.send_appearance()
		)
	)
	lobby.race_started.connect(func(info: Dictionary): _launch_online_test.call_deferred(lobby, info))

func _launch_online_test(lobby: Node, info: Dictionary) -> void:
	if not is_instance_valid(lobby) or not lobby.connecting: return
	var track_id: String = str(info.get("map", "rio"))
	var track_key := track_id.trim_suffix("_reverse")
	var paths := {"rio":"res://scenes/cristo_technic.tscn", "egypt":"res://scenes/egypt_pyramids.tscn", "saturn":"res://scenes/saturn_race.tscn", "interlagos":"res://scenes/interlagos.tscn"}
	if not paths.has(track_key):
		lobby.message.text = "Esta pista não está disponível nesta versão. Atualize o jogo para entrar nesta sala."
		return
	lobby.keep_connection=true; lobby.reparent(get_tree().root); lobby.hide()
	GameSelection.online_lobby=lobby; GameSelection.online_race_info=info
	GameSelection.reverse_track = track_id.ends_with("_reverse")
	GameSelection.explosion_enabled = bool(info.get("explosion", true))
	GameSelection.ghost_enabled = bool(info.get("ghost", true))
	GameSelection.selected_mode="online"; GameSelection.selected_map=track_id.trim_suffix("_reverse"); GameSelection.selected_weather=str(info.get("weather", "sun")); GameSelection.selected_rules="normal"; GameSelection.selected_laps=3; GameSelection.launched_from_menu=true
	LoadingScreen.load_scene(paths[GameSelection.selected_map])

func _show_garage() -> void:
	screen = "garage"; choosing_mode = false; menu_screen.hide(); _refresh()
	garage_back.text = "‹  VOLTAR ÀS REGRAS" if MODES[mode_index].id in ["local", "ai"] else "‹  VOLTAR AOS MODOS"
	garage_play.grab_focus()

func _show_options() -> void:
	screen = "options"; choosing_mode = true; menu_screen.show(); focus_tweens.clear()
	_screen_base("OPÇÕES", "Alterações salvas automaticamente · Esc para voltar")
	var master_label := _label("VOLUME GERAL  %d%%" % int(GameSelection.volume * 100), 16, Color("172842")); master_label.position = Vector2(58, 154); menu_screen.add_child(master_label)
	var master_slider := HSlider.new(); master_slider.position = Vector2(58, 180); master_slider.size = Vector2(455, 24); master_slider.min_value = 0; master_slider.max_value = 1; master_slider.step = 0.05; master_slider.value = GameSelection.volume; menu_screen.add_child(master_slider)
	master_slider.value_changed.connect(func(value: float): GameSelection.set_volume(value); master_label.text = "VOLUME GERAL  %d%%" % int(value * 100))
	var music_label := _label("MÚSICA  %d%%" % int(GameSelection.music_volume * 100), 16, Color("172842")); music_label.position = Vector2(58, 217); menu_screen.add_child(music_label)
	var music_slider := HSlider.new(); music_slider.position = Vector2(58, 243); music_slider.size = Vector2(455, 24); music_slider.min_value = 0; music_slider.max_value = 1; music_slider.step = 0.05; music_slider.value = GameSelection.music_volume; menu_screen.add_child(music_slider)
	music_slider.value_changed.connect(func(value: float): GameSelection.set_music_volume(value); music_label.text = "MÚSICA  %d%%" % int(value * 100))
	var crowd_label := _label("TORCIDA  %d%%" % int(GameSelection.crowd_volume * 100), 16, Color("172842")); crowd_label.position = Vector2(58, 280); menu_screen.add_child(crowd_label)
	var crowd_slider := HSlider.new(); crowd_slider.position = Vector2(58, 306); crowd_slider.size = Vector2(455, 24); crowd_slider.min_value = 0; crowd_slider.max_value = 1; crowd_slider.step = 0.05; crowd_slider.value = GameSelection.crowd_volume; menu_screen.add_child(crowd_slider)
	crowd_slider.value_changed.connect(func(value: float): GameSelection.set_crowd_volume(value); crowd_label.text = "TORCIDA  %d%%" % int(value * 100))
	var quality_label := _label("QUALIDADE GRÁFICA", 16, Color("172842")); quality_label.position = Vector2(58, 347); menu_screen.add_child(quality_label)
	var picker := OptionButton.new(); picker.position = Vector2(58, 373); picker.size = Vector2(455, 40); picker.add_item("SIMPLES"); picker.add_item("EQUILIBRADO"); picker.add_item("ALTO"); picker.select(GameSelection.graphics_quality); menu_screen.add_child(picker)
	picker.item_selected.connect(func(index: int): GameSelection.set_graphics_quality(index))
	var resolution_label := _label("RESOLUÇÃO", 16, Color("172842")); resolution_label.position = Vector2(58, 424); menu_screen.add_child(resolution_label)
	var resolution := OptionButton.new(); resolution.position = Vector2(58, 450); resolution.size = Vector2(455, 40)
	for size: Vector2i in GameSelection.RESOLUTIONS: resolution.add_item("%d × %d" % [size.x, size.y])
	resolution.select(GameSelection.resolution_index); resolution.item_selected.connect(func(index: int): GameSelection.set_resolution(index)); menu_screen.add_child(resolution)
	_menu_button("CONTROLES  ›", 510, _show_controls)
	_menu_button("‹  VOLTAR", 570, _back_to_modes)
	master_slider.grab_focus()


func _show_controls() -> void:
	screen = "controls"; choosing_mode = true; capture_action = ""; capture_kind = ""; menu_screen.show(); focus_tweens.clear()
	_screen_base("CONTROLES", "Escolha uma ação para alterar · Esc volta")
	var player := Button.new(); player.text = "JOGADOR %d  ⇄" % (controls_player + 1); player.position = Vector2(58, 160); player.size = Vector2(455, 38); menu_screen.add_child(player)
	player.pressed.connect(func(): controls_player = 1 - controls_player; _show_controls())
	var header := _label("AÇÃO                                      TECLA               CONTROLE", 12, Color("172842")); header.position = Vector2(58, 205); menu_screen.add_child(header)
	var scroll := ScrollContainer.new(); scroll.position = Vector2(50, 230); scroll.size = Vector2(480, 315); scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; menu_screen.add_child(scroll)
	var list := VBoxContainer.new(); list.size_flags_horizontal = Control.SIZE_EXPAND_FILL; list.add_theme_constant_override("separation", 4); scroll.add_child(list)
	for entry in CONTROL_ROWS[controls_player]:
		var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 5); list.add_child(row)
		var name := _label(entry.name, 14, Color("172842")); name.custom_minimum_size = Vector2(183, 36); name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; row.add_child(name)
		for kind in ["key", "button"]:
			var button := Button.new(); button.custom_minimum_size = Vector2(112, 36); button.text = _binding_name(entry.id, kind); row.add_child(button)
			if kind == "button" and controls_player == 1: button.disabled = true; button.text = "—"
			else: button.pressed.connect(func(): capture_action = entry.id; capture_kind = kind; menu_notice.text = "Pressione uma tecla" if kind == "key" else "Pressione um botão do controle"; menu_notice.text += " · Esc cancela")
	var defaults := Button.new(); defaults.text = "RESTAURAR PADRÃO"; defaults.position = Vector2(58, 564); defaults.size = Vector2(220, 42); defaults.pressed.connect(func(): GameSelection.clear_input_bindings(); DriverInput.restore_defaults(); _show_controls()); menu_screen.add_child(defaults)
	var back := Button.new(); back.text = "‹  VOLTAR"; back.position = Vector2(292, 564); back.size = Vector2(221, 42); back.pressed.connect(_show_options); menu_screen.add_child(back)
	player.grab_focus()

func _binding_name(action: String, kind: String) -> String:
	if GameSelection.input_bindings.has(action) and GameSelection.input_bindings[action].has(kind):
		var code: int = GameSelection.input_bindings[action][kind]
		return OS.get_keycode_string(code) if kind == "key" else "BOTÃO %d" % code
	for event in InputMap.action_get_events(action):
		if kind == "key" and event is InputEventKey: return OS.get_keycode_string(event.physical_keycode)
		if kind == "button" and event is InputEventJoypadButton: return "BOTÃO %d" % event.button_index
		if kind == "button" and event is InputEventJoypadMotion: return "ANALÓGICO"
	return "—"

func _input(event: InputEvent) -> void:
	if screen != "controls" or capture_action.is_empty(): return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		capture_action = ""; capture_kind = ""; menu_notice.text = "Alteração cancelada."; get_viewport().set_input_as_handled(); return
	var code := -1
	if capture_kind == "key" and event is InputEventKey and event.pressed and not event.echo: code = event.physical_keycode
	if capture_kind == "button" and event is InputEventJoypadButton and event.pressed: code = event.button_index
	if code < 0: return
	for group in CONTROL_ROWS:
		for other in group:
			if other.id == capture_action: continue
			for existing in InputMap.action_get_events(other.id):
				if (capture_kind == "key" and existing is InputEventKey and existing.physical_keycode == code) or (capture_kind == "button" and existing is InputEventJoypadButton and existing.button_index == code):
					menu_notice.text = "Já usado em %s. Escolha outro comando." % other.name; get_viewport().set_input_as_handled(); return
	GameSelection.set_input_binding(capture_action, capture_kind, code)
	get_viewport().set_input_as_handled()
	_show_controls()
	menu_notice.text = "Comando atualizado e salvo."

func _show_customization() -> void:
	if CARS[car_index].id == "bluegt":
		return
	if str(CARS[car_index].id).begins_with("stock"):
		car_index = 1 + (car_index % 3)
		_refresh()
		return
	GameSelection.selected_car = GameSelection.index_for(CARS[car_index].id)
	customization = preload("res://scripts/car_customization.gd").new()
	customization.closed.connect(func(): customization = null)
	add_child(customization)
