extends Control

signal back_requested
signal race_started(info: Dictionary)
signal remote_pose_received(info: Dictionary)
signal room_updated(info: Dictionary)
signal connection_lost
signal customize_requested
signal race_go(start_at: float)
signal grid_race_started(info: Dictionary)
signal remote_rev_received(info: Dictionary)
signal collision_received(data: Dictionary)
signal host_physics_message(data: Dictionary)

var address: LineEdit
var nickname: LineEdit
var code_entry: LineEdit
var message: Label
var player_list: Label
var ready_button: Button
var start_button: Button
var ranked_code_button: Button
var create_button: Button
var join_button: Button
var request: HTTPRequest
var auth_request: HTTPRequest
var auth_button: Button
var ranked_entry_button: Button
var account_token := ""
var account_origin := ""
var auth_session_id := ""
var auth_poll_secret := ""
var auth_session_endpoint := ""
var auth_poll_elapsed := 0.0
var auth_polling := false
var auth_request_stage := ""
var ranked_mode := false
var ranked_create_pending := false
var socket := WebSocketPeer.new()
var peer_id := ""
var room_code := ""
var previous_state := WebSocketPeer.STATE_CLOSED
var player_ready := false
var connecting := false
var connection_started := 0
var race_id := ""
var pose_sequence := 0
var race_available := false
var server_clock_offset_ms := 0.0
var pose_clock_offset_ms := 0.0
var room_state: Dictionary = {}
var grid_room := false
var keep_connection := false
var map_picker: OptionButton
var weather_picker: OptionButton
var bot_picker: OptionButton
var garage_button: Button
var explosion_toggle: CheckButton
var ghost_toggle: CheckButton
var unfair_toggle: CheckButton
signal power_message(data: Dictionary)
var bot_sequences := {}
var tournament_button: Button
var tournament_dialog: ConfirmationDialog
var tournament_length: OptionButton
var tournament_tracks: Array[OptionButton] = []
var tournament_weathers: Array[OptionButton] = []
var tournament_summary: Label
var standings_button: Button
var standings_dialog: AcceptDialog
var standings_text: Label
var ceremony_shown := false
var room_panel: PanelContainer
var room_heading: VBoxContainer
var room_actions: HBoxContainer
var room_code_label: Label
var player_scroll: ScrollContainer
var player_heading: Label
var settings_note: Label
var grid_toggle: CheckButton
const MAP_IDS := ["rio", "egypt", "saturn", "interlagos", "rio_reverse", "egypt_reverse", "saturn_reverse", "interlagos_reverse"]
const MAP_NAMES := ["Rio de Janeiro", "Circuito das Pirâmides", "Anéis de Saturno", "Interlagos · dia seco", "Rio reverso", "Egito reverso", "Saturno reverso", "Interlagos reverso · dia seco"]

func _ready() -> void:
	var config_panel := _card_panel(Vector2(42, 152), Vector2(554, 520), Color("f2a72d"))
	room_panel = _card_panel(Vector2(614, 152), Vector2(624, 520), Color("54bde8"))
	var config_column := VBoxContainer.new(); config_column.add_theme_constant_override("separation", 11); config_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL; config_panel.add_child(config_column)
	config_column.add_child(_section_title("CONFIGURAÇÃO DA CORRIDA", "ESCOLHA PISTA, CLIMA E REGRAS"))
	var choices := HBoxContainer.new(); choices.add_theme_constant_override("separation", 8); config_column.add_child(choices)
	map_picker=OptionButton.new(); map_picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	for label in MAP_NAMES: map_picker.add_item(label)
	map_picker.tooltip_text="O anfitrião escolhe a pista para todos"
	choices.add_child(map_picker)
	map_picker.item_selected.connect(func(index: int):
		if socket.get_ready_state()==WebSocketPeer.STATE_OPEN: socket.send_text(JSON.stringify({"type":"map", "map":MAP_IDS[index]}))
		_refresh_weather(MAP_IDS[index], "sun")
	)
	garage_button = _button(choices,"GARAGEM",func(): customize_requested.emit()); garage_button.disabled = true
	map_picker.disabled = false
	var race_options := HBoxContainer.new(); race_options.add_theme_constant_override("separation", 8); config_column.add_child(race_options)
	weather_picker = OptionButton.new(); weather_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL; weather_picker.disabled = false; race_options.add_child(weather_picker)
	bot_picker = OptionButton.new(); bot_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bot_picker.disabled = false; race_options.add_child(bot_picker)
	for count in 7: bot_picker.add_item("Bots: %d" % count, count)
	tournament_button = _button(race_options, "TORNEIO", _open_tournament)
	tournament_button.disabled = true
	_refresh_weather("rio", "sun")
	weather_picker.item_selected.connect(func(_index: int): _send_options())
	bot_picker.item_selected.connect(func(_index: int): _send_options())
	ghost_toggle = CheckButton.new(); ghost_toggle.text = "MODO FANTASMA"; ghost_toggle.button_pressed = true; ghost_toggle.tooltip_text = "Ligado: carros atravessam uns aos outros. Desligado: carros colidem."; ghost_toggle.add_theme_font_size_override("font_size", 13); ghost_toggle.disabled = false; config_column.add_child(ghost_toggle)
	ghost_toggle.toggled.connect(func(enabled: bool):
		if socket.get_ready_state() == WebSocketPeer.STATE_OPEN: socket.send_text(JSON.stringify({"type":"ghost", "enabled":enabled})))
	unfair_toggle = CheckButton.new()
	unfair_toggle.text = "CORRIDA DESLEAL"
	unfair_toggle.disabled = false
	config_column.add_child(unfair_toggle)
	unfair_toggle.toggled.connect(func(enabled: bool):
		if socket.get_ready_state() == WebSocketPeer.STATE_OPEN: socket.send_text(JSON.stringify({"type":"unfair", "enabled":enabled})))
	explosion_toggle = CheckButton.new(); explosion_toggle.text = "EXPLOSÃO DOS CARROS"; explosion_toggle.button_pressed = true; explosion_toggle.add_theme_font_size_override("font_size", 13); explosion_toggle.disabled = false; config_column.add_child(explosion_toggle)
	explosion_toggle.toggled.connect(func(enabled: bool):
		if socket.get_ready_state() == WebSocketPeer.STATE_OPEN: socket.send_text(JSON.stringify({"type":"explosion", "enabled":enabled})))
	settings_note = _small_label("Entre em uma sala para configurar uma corrida com outros pilotos.", Color("8497a6")); settings_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; config_column.add_child(settings_note)
	grid_toggle = CheckButton.new(); grid_toggle.text = "ABRIR NA PISTA · LARGADA NA SALA"; grid_toggle.button_pressed = true; grid_toggle.add_theme_font_size_override("font_size", 12); config_column.add_child(grid_toggle)
	var room_scroll := ScrollContainer.new(); room_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; room_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO; room_panel.add_child(room_scroll)
	var room_column := VBoxContainer.new(); room_column.add_theme_constant_override("separation", 8); room_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL; room_scroll.add_child(room_column)
	room_heading = _section_title("ENTRAR OU CRIAR SALA", "ATÉ 15 JOGADORES · CÓDIGO DE 4 DÍGITOS"); room_column.add_child(room_heading)
	address=_field(room_column,"Endereço do servidor (https://...)",160)
	address.text = _configured_auth_endpoint() if not _configured_auth_endpoint().is_empty() else "https://brick-rush-online-test.vamo-lutar.workers.dev"
	nickname=_field(room_column,"Seu apelido",20)
	var account_row := HBoxContainer.new(); account_row.add_theme_constant_override("separation", 8); room_column.add_child(account_row)
	auth_button = _button(account_row, "ENTRAR COM GOOGLE", _begin_google_login)
	ranked_entry_button = _button(account_row, "RANQUEADA  ›", open_ranked_queue)
	var account_note := _small_label("Identidade estável para classificação ranqueada", Color("8497a6")); account_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL; account_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; account_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; account_row.add_child(account_note)
	_load_account_identity()
	room_actions = HBoxContainer.new(); room_actions.add_theme_constant_override("separation", 10); room_column.add_child(room_actions)
	var create_card := _mini_card(room_actions, "CRIAR SALA", "GERE UM CÓDIGO PARA SEUS AMIGOS")
	var join_card := _mini_card(room_actions, "ENTRAR EM UMA SALA", "DIGITE O CÓDIGO DE 4 DÍGITOS")
	room_code_label = _small_label("CÓDIGO DA SALA", Color("9bdcf4")); join_card.add_child(room_code_label)
	code_entry=_field(join_card,"4 números",4); code_entry.text_changed.connect(func(value: String):
		var digits := ""
		for character in value:
			if character in "0123456789": digits += character
		if value != digits: code_entry.text=digits; code_entry.caret_column=digits.length())
	create_button=_button(create_card,"＋  CRIAR SALA",_create_room)
	join_button=_button(join_card,"ENTRAR  ›",_join_room)
	ranked_code_button=_button(room_column,"COPIAR CÓDIGO DA SALA",_copy_room_code); ranked_code_button.hide()
	ready_button=_button(room_column,"PRONTO",_toggle_ready); ready_button.disabled=true
	ready_button.hide()
	tournament_summary=Label.new(); tournament_summary.add_theme_font_size_override("font_size", 13); tournament_summary.add_theme_color_override("font_color", Color("79d5ff")); tournament_summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; config_column.add_child(tournament_summary)
	standings_button = _button(config_column, "VER CLASSIFICAÇÃO", func(): standings_dialog.popup_centered())
	standings_button.hide()
	player_heading = _small_label("PILOTOS NA SALA", Color("9bdcf4")); room_column.add_child(player_heading); player_heading.hide()
	player_scroll = ScrollContainer.new(); player_scroll.custom_minimum_size.y = 148; player_scroll.size_flags_vertical = Control.SIZE_SHRINK_BEGIN; room_column.add_child(player_scroll)
	player_list=Label.new(); player_list.text="JOGADORES  0 / 15\n\nSua sala está esperando os pilotos."; player_list.add_theme_font_size_override("font_size",14); player_list.add_theme_color_override("font_color",Color("e7f1f7")); player_scroll.add_child(player_list)
	player_scroll.hide()
	start_button=_button(room_column,"INICIAR CORRIDA  ›",_start_race); start_button.hide(); start_button.disabled=true
	message=Label.new(); message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; message.custom_minimum_size.y=42; message.add_theme_font_size_override("font_size",13); message.add_theme_color_override("font_color",Color("c4d2dc")); message.text="Sala experimental: escolha um apelido para criar ou entrar."; room_column.add_child(message)
	_button(room_column,"‹  VOLTAR AO MENU",func(): _disconnect(); back_requested.emit())
	request=HTTPRequest.new(); add_child(request); request.request_completed.connect(_created)
	auth_request=HTTPRequest.new(); add_child(auth_request); auth_request.request_completed.connect(_on_auth_response)
	nickname.grab_focus()
	_build_tournament_dialog()

func _card_panel(at: Vector2, dimensions: Vector2, accent: Color) -> PanelContainer:
	var panel := PanelContainer.new(); panel.position = at; panel.size = dimensions
	var style := StyleBoxFlat.new(); style.bg_color = Color("111b27", .97); style.border_color = accent; style.set_border_width_all(2); style.set_corner_radius_all(2)
	style.content_margin_left = 17; style.content_margin_right = 17; style.content_margin_top = 16; style.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", style); add_child(panel); return panel

func _mini_card(parent: Node, title: String, subtitle: String) -> VBoxContainer:
	var panel := PanelContainer.new(); panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new(); style.bg_color = Color("192635"); style.border_color = Color("3b5266"); style.set_border_width_all(1); style.set_corner_radius_all(2)
	style.content_margin_left = 10; style.content_margin_right = 10; style.content_margin_top = 9; style.content_margin_bottom = 9
	panel.add_theme_stylebox_override("panel", style); parent.add_child(panel)
	var content := VBoxContainer.new(); content.add_theme_constant_override("separation", 6); panel.add_child(content)
	var heading := Label.new(); heading.text = title; heading.add_theme_font_size_override("font_size", 13); heading.add_theme_color_override("font_color", Color("fff0c7")); content.add_child(heading)
	var detail := Label.new(); detail.text = subtitle; detail.add_theme_font_size_override("font_size", 9); detail.add_theme_color_override("font_color", Color("9aaebd")); detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; content.add_child(detail)
	return content

func _section_title(title: String, subtitle: String) -> VBoxContainer:
	var group := VBoxContainer.new(); group.add_theme_constant_override("separation", 3)
	var heading := Label.new(); heading.text = title; heading.add_theme_font_size_override("font_size", 19); heading.add_theme_color_override("font_color", Color("fff0c7")); group.add_child(heading)
	var detail := Label.new(); detail.text = subtitle; detail.add_theme_font_size_override("font_size", 10); detail.add_theme_color_override("font_color", Color("9aaebd")); group.add_child(detail)
	return group

func _small_label(value: String, color: Color) -> Label:
	var label := Label.new(); label.text = value; label.add_theme_font_size_override("font_size", 11); label.add_theme_color_override("font_color", color); return label

func _build_tournament_dialog() -> void:
	standings_dialog = AcceptDialog.new(); standings_dialog.title = "CLASSIFICAÇÃO DO TORNEIO"; standings_dialog.size = Vector2i(440, 420); add_child(standings_dialog); _style_dialog(standings_dialog)
	standings_text = Label.new(); standings_text.add_theme_font_size_override("font_size", 18); standings_dialog.add_child(standings_text)
	tournament_dialog = ConfirmationDialog.new(); tournament_dialog.title = "CONFIGURAR TORNEIO"; tournament_dialog.size = Vector2i(560, 680); add_child(tournament_dialog); _style_dialog(tournament_dialog)
	tournament_dialog.get_ok_button().text = "SALVAR"; tournament_dialog.get_cancel_button().text = "CANCELAR"
	var column := VBoxContainer.new(); column.add_theme_constant_override("separation", 5); tournament_dialog.add_child(column)
	tournament_length = OptionButton.new(); tournament_length.add_item("Corrida única", 0); tournament_length.add_item("Campeonato · 5 corridas", 5); tournament_length.add_item("Campeonato · 10 corridas", 10); column.add_child(tournament_length)
	for i in 10:
		var row := HBoxContainer.new(); column.add_child(row)
		var label := Label.new(); label.text = "%02d" % (i + 1); label.custom_minimum_size.x = 40; row.add_child(label)
		var picker := OptionButton.new(); picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for track in MAP_NAMES: picker.add_item(track)
		picker.select(i % MAP_IDS.size()); row.add_child(picker); tournament_tracks.append(picker)
		var climate := OptionButton.new(); climate.custom_minimum_size.x = 112; row.add_child(climate); tournament_weathers.append(climate)
		var stage_index := i
		picker.item_selected.connect(func(_index: int): _refresh_tournament_weather(stage_index))
		_refresh_tournament_weather(stage_index)
	tournament_length.item_selected.connect(func(_index: int): _refresh_tournament_dialog())
	tournament_dialog.confirmed.connect(_save_tournament)
	_refresh_tournament_dialog()

func _style_dialog(dialog: AcceptDialog) -> void:
	var panel := StyleBoxFlat.new(); panel.bg_color = Color("102234"); panel.set_corner_radius_all(14); panel.border_width_top = 4; panel.border_color = Color("f7ad2c"); panel.content_margin_left = 16; panel.content_margin_right = 16; panel.content_margin_top = 14; panel.content_margin_bottom = 14
	dialog.add_theme_stylebox_override("panel", panel)
	dialog.add_theme_color_override("title_color", Color("ffca4d"))

func _refresh_tournament_dialog() -> void:
	var count := tournament_length.get_selected_id()
	for i in tournament_tracks.size():
		tournament_tracks[i].get_parent().visible = i < count
		_refresh_tournament_weather(i)

func _open_tournament() -> void:
	var cup: Variant = room_state.get("tournament")
	var tracks: Array = cup.get("tracks", []) if cup is Dictionary else []
	tournament_length.select(1 if tracks.size() == 5 else (2 if tracks.size() == 10 else 0))
	for i in mini(tracks.size(), tournament_tracks.size()):
		var stage: Variant = tracks[i]
		var map_id := str(stage.get("map", "rio")) if stage is Dictionary else str(stage)
		var climate_id := str(stage.get("weather", "sun")) if stage is Dictionary else "sun"
		var index := MAP_IDS.find(map_id); if index >= 0: tournament_tracks[i].select(index)
		_refresh_tournament_weather(i, climate_id)
	_refresh_tournament_dialog(); tournament_dialog.popup_centered()

func _save_tournament() -> void:
	if socket.get_ready_state() != WebSocketPeer.STATE_OPEN: return
	var count := tournament_length.get_selected_id()
	var tracks: Array = []
	for i in count: tracks.append({"map": MAP_IDS[tournament_tracks[i].selected], "weather": tournament_weathers[i].get_item_metadata(tournament_weathers[i].selected)})
	socket.send_text(JSON.stringify({"type":"tournament", "tracks":tracks if count > 0 else null}))

func _refresh_tournament_weather(index: int, selected: String = "sun") -> void:
	if index < 0 or index >= tournament_tracks.size(): return
	var map: String = MAP_IDS[tournament_tracks[index].selected].trim_suffix("_reverse")
	var options := [["Dia", "sun"]]
	if map == "rio": options = [["Dia", "sun"], ["Chuva", "rain"], ["Noite", "night"]]
	elif map == "egypt": options = [["Pôr do sol", "sun"], ["Noite", "night"]]
	elif map == "interlagos": options = [["Dia seco", "sun"]]
	var picker := tournament_weathers[index]; picker.clear()
	for entry in options:
		picker.add_item(entry[0]); picker.set_item_metadata(picker.item_count - 1, entry[1])
		if entry[1] == selected: picker.select(picker.item_count - 1)

func _field(parent: Node, placeholder: String, limit: int) -> LineEdit:
	var field := LineEdit.new(); field.placeholder_text=placeholder; field.max_length=limit; field.custom_minimum_size.y=38
	var normal := StyleBoxFlat.new(); normal.bg_color = Color("202d3a"); normal.border_color = Color("506579"); normal.set_border_width_all(1); normal.set_corner_radius_all(2); normal.content_margin_left = 10; normal.content_margin_right = 10
	var focus := normal.duplicate() as StyleBoxFlat; focus.border_color = Color("71c9ec"); focus.set_border_width_all(2)
	field.add_theme_stylebox_override("normal", normal); field.add_theme_stylebox_override("focus", focus); field.add_theme_color_override("font_color", Color("f3f7fa")); field.add_theme_color_override("font_placeholder_color", Color("91a2b1")); parent.add_child(field); return field

func _refresh_weather(map: String, selected: String) -> void:
	if not is_instance_valid(weather_picker): return
	map = map.trim_suffix("_reverse")
	weather_picker.clear()
	var choices := [["Dia", "sun"]]
	if map == "rio": choices = [["Dia", "sun"], ["Chuva", "rain"], ["Noite", "night"]]
	elif map == "egypt": choices = [["Pôr do sol", "sun"], ["Noite", "night"]]
	elif map == "saturn": choices = [["Espaço", "sun"]]
	elif map == "interlagos": choices = [["Dia seco", "sun"]]
	for entry in choices:
		weather_picker.add_item(entry[0]); weather_picker.set_item_metadata(weather_picker.item_count - 1, entry[1])
		if entry[1] == selected: weather_picker.select(weather_picker.item_count - 1)

func _send_options() -> void:
	if socket.get_ready_state() == WebSocketPeer.STATE_OPEN and is_instance_valid(weather_picker) and weather_picker.selected >= 0:
		socket.send_text(JSON.stringify({"type":"options", "weather":weather_picker.get_item_metadata(weather_picker.selected), "bots":bot_picker.selected}))

func _button(parent: Node, label: String, action: Callable) -> Button:
	var button := Button.new(); button.text=label; button.custom_minimum_size=Vector2(125,42); button.size_flags_horizontal=Control.SIZE_EXPAND_FILL; button.add_theme_font_size_override("font_size", 14)
	var normal := StyleBoxFlat.new(); normal.bg_color = Color("23445a"); normal.border_color = Color("4d819c"); normal.set_border_width_all(1); normal.set_corner_radius_all(2); normal.content_margin_left = 10; normal.content_margin_right = 10
	var hover := normal.duplicate() as StyleBoxFlat; hover.bg_color = Color("326885"); hover.border_color = Color("8bdafa")
	var pressed := hover.duplicate() as StyleBoxFlat; pressed.bg_color = Color("172e40")
	button.add_theme_stylebox_override("normal", normal); button.add_theme_stylebox_override("hover", hover); button.add_theme_stylebox_override("focus", hover); button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_color_override("font_color", Color("f3f8fc")); button.add_theme_color_override("font_hover_color", Color.WHITE); button.pressed.connect(action); parent.add_child(button); return button

func _base_url() -> String:
	return _normalize_origin(address.text)

func _configured_auth_endpoint() -> String:
	return _normalize_origin(str(ProjectSettings.get_setting("application/config/online_auth_endpoint", "")))

func _normalize_origin(value: String) -> String:
	var normalized := value.strip_edges().trim_suffix("/")
	var separator := normalized.find("://")
	if separator <= 0: return ""
	var scheme := normalized.substr(0, separator).to_lower()
	if scheme not in ["https", "http"]: return ""
	var authority := normalized.substr(separator + 3)
	if authority.is_empty() or authority.contains("/") or authority.contains("?") or authority.contains("#") or authority.contains("@"): return ""
	authority = authority.to_lower()
	if scheme == "https" and authority.ends_with(":443"): authority = authority.trim_suffix(":443")
	if scheme == "http" and authority.ends_with(":80"): authority = authority.trim_suffix(":80")
	return scheme + "://" + authority

func _set_join_fields_visible(value: bool) -> void:
	for field in [address, nickname, code_entry, room_code_label, room_actions]: field.visible = value
	if is_instance_valid(grid_toggle): grid_toggle.visible = value
	if is_instance_valid(room_heading):
		var heading := room_heading.get_child(0) as Label
		var detail := room_heading.get_child(1) as Label
		heading.text = "ENTRAR OU CRIAR SALA" if value else "SALA ONLINE"
		detail.text = "ATÉ 15 JOGADORES · CÓDIGO DE 4 DÍGITOS" if value else "AGUARDANDO PILOTOS · CONFIGURAÇÕES À ESQUERDA"

func _disable_room_controls() -> void:
	garage_button.disabled = true; map_picker.disabled = true; weather_picker.disabled = true; bot_picker.disabled = true
	ghost_toggle.disabled = true; unfair_toggle.disabled = true; explosion_toggle.disabled = true; tournament_button.disabled = true
	settings_note.text = "Entre em uma sala para configurar uma corrida com outros pilotos."

func _room_token() -> String:
	var key := (_base_url() + "/" + room_code + "/" + nickname.text.strip_edges()).sha256_text()
	var saved := ConfigFile.new()
	saved.load("user://online_identities.cfg")
	var token := str(saved.get_value("rooms", key, ""))
	if token.length() != 64:
		token = Crypto.new().generate_random_bytes(32).hex_encode()
		saved.set_value("rooms", key, token)
		saved.save("user://online_identities.cfg")
	return token

func _load_account_identity() -> void:
	var saved := ConfigFile.new()
	if saved.load("user://online_account.cfg") != OK: return
	account_token = str(saved.get_value("google", "account_token", ""))
	account_origin = _normalize_origin(str(saved.get_value("google", "account_origin", "")))
	var saved_name := str(saved.get_value("google", "name", ""))
	if account_origin != _configured_auth_endpoint(): account_token = ""; account_origin = ""
	if account_token.is_empty(): return
	if nickname.text.strip_edges().is_empty() and not saved_name.is_empty(): nickname.text = saved_name
	if is_instance_valid(auth_button): auth_button.text = "GOOGLE · CONECTADO"

func _begin_google_login() -> void:
	if auth_polling or not is_instance_valid(auth_request): return
	auth_session_endpoint = _configured_auth_endpoint()
	if auth_session_endpoint.is_empty() or _base_url() != auth_session_endpoint:
		message.text = "Login Google disponível somente no servidor configurado para esta versão."; return
	auth_button.disabled = true; auth_button.text = "ABRINDO GOOGLE…"; message.text = "Preparando o login seguro do Google…"
	var err := auth_request.request(auth_session_endpoint + "/auth/google/start", ["Content-Type: application/json"], HTTPClient.METHOD_POST, "{}")
	if err != OK:
		auth_button.disabled = false; auth_button.text = "ENTRAR COM GOOGLE"; message.text = "Não foi possível iniciar o login. Tente novamente."
	else: auth_request_stage = "start"

func _poll_google_login() -> void:
	if not auth_polling or auth_request.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED: return
	auth_request_stage = "poll"
	var body := JSON.stringify({"session_id": auth_session_id, "poll_secret": auth_poll_secret})
	var err := auth_request.request(auth_session_endpoint + "/auth/google/poll", ["Content-Type: application/json"], HTTPClient.METHOD_POST, body)
	if err != OK:
		auth_polling = false; auth_button.disabled = false; auth_button.text = "ENTRAR COM GOOGLE"; message.text = "Login não confirmado. Você pode tentar de novo."

func _on_auth_response(result: int, status: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if auth_request_stage == "start":
		if result != HTTPRequest.RESULT_SUCCESS or status != 200 or not parsed is Dictionary:
			auth_button.disabled = false; auth_button.text = "ENTRAR COM GOOGLE"; message.text = "Login do Google indisponível. Confira a configuração do servidor."; return
		auth_session_id = str(parsed.get("session_id", "")); auth_poll_secret = str(parsed.get("poll_secret", ""))
		var auth_url := str(parsed.get("authorization_url", ""))
		if auth_session_id.is_empty() or auth_poll_secret.is_empty() or not auth_url.begins_with("https://accounts.google.com/"):
			auth_button.disabled = false; auth_button.text = "ENTRAR COM GOOGLE"; message.text = "Resposta de login inválida."; return
		var open_error := OS.shell_open(auth_url)
		if open_error != OK:
			auth_button.disabled = false; auth_button.text = "ENTRAR COM GOOGLE"; message.text = "Não foi possível abrir o navegador."; return
		auth_polling = true; auth_poll_elapsed = 1.0; auth_button.text = "AGUARDANDO GOOGLE…"; message.text = "Conclua o login na janela do navegador e volte ao jogo."
	elif auth_request_stage == "poll":
		if result != HTTPRequest.RESULT_SUCCESS or status != 200 or not parsed is Dictionary:
			if status == 410 or status == 403:
				auth_polling = false; auth_button.disabled = false; auth_button.text = "ENTRAR COM GOOGLE"; message.text = "A sessão de login expirou. Tente novamente."
			return
		if str(parsed.get("status", "")) == "complete":
			auth_token_received(str(parsed.get("account_token", "")), str(parsed.get("name", "PILOTO")))

func auth_token_received(token: String, player_name: String) -> void:
	if token.is_empty(): return
	account_token = token; account_origin = auth_session_endpoint; auth_polling = false; auth_session_id = ""; auth_poll_secret = ""
	var saved := ConfigFile.new(); saved.set_value("google", "account_token", account_token); saved.set_value("google", "account_origin", account_origin); saved.set_value("google", "name", player_name); saved.save("user://online_account.cfg")
	if nickname.text.strip_edges().is_empty() or nickname.text.strip_edges() == "PILOTO": nickname.text = player_name.left(24)
	auth_button.disabled = false; auth_button.text = "GOOGLE · CONECTADO"; message.text = "Conta Google conectada. Identidade ranqueada confirmada."
	if ranked_mode:
		create_button.text = "＋  CRIAR SALA RANQUEADA"
		join_button.text = "ENTRAR NA SALA  ›"
		message.text = "Crie uma sala ranqueada e compartilhe o código, ou digite o código recebido. Rio · normal · 3 voltas · 2 pilotos."

func show_tournament_ceremony_if_ready() -> void:
	var cup: Variant = room_state.get("tournament")
	if not is_visible_in_tree() or not (cup is Dictionary) or not bool(cup.get("complete", false)) or ceremony_shown: return
	ceremony_shown = true
	var podium = preload("res://scripts/championship_podium.gd").new()
	podium.standings = cup.get("standings", []).duplicate(true)
	get_tree().root.add_child(podium)

func _valid_input(require_code: bool) -> bool:
	var base := _base_url()
	var local_http := base == "http://localhost" or base == "http://127.0.0.1" or base.begins_with("http://localhost:") or base.begins_with("http://127.0.0.1:")
	if not (base.begins_with("https://") or local_http):
		message.text="Informe o endereço HTTPS do servidor."; return false
	if nickname.text.strip_edges().is_empty(): message.text="Escolha seu apelido antes de entrar."; return false
	if require_code:
		var regex := RegEx.new(); regex.compile("^[0-9]{4}$")
		if regex.search(code_entry.text.strip_edges()) == null: message.text="Informe os 4 números da sala."; return false
	return true

func _create_room() -> void:
	if connecting or not _valid_input(false): return
	if ranked_mode and (_base_url() != account_origin or account_origin != _configured_auth_endpoint()): message.text = "Use o servidor de login configurado para criar uma sala ranqueada."; return
	message.text="Criando sala..."; create_button.disabled=true; join_button.disabled=true
	ranked_create_pending = ranked_mode
	var create_url := _base_url()
	if ranked_mode:
		create_url += "/rooms?ranked=1"
	else:
		var weather := str(weather_picker.get_item_metadata(weather_picker.selected)) if weather_picker.selected >= 0 else "sun"
		create_url += "/rooms?grid=%s&map=%s&weather=%s&bots=%d&ghost=%s&unfair=%s&explosion=%s" % ["1" if grid_toggle.button_pressed else "0", MAP_IDS[map_picker.selected], weather, bot_picker.get_selected_id(), str(ghost_toggle.button_pressed), str(unfair_toggle.button_pressed), str(explosion_toggle.button_pressed)]
	var err := request.request(create_url,[],HTTPClient.METHOD_POST)
	if err != OK: message.text="Não foi possível iniciar a solicitação."; create_button.disabled=false; join_button.disabled=false

func _copy_room_code() -> void:
	if room_code.is_empty(): return
	DisplayServer.clipboard_set(room_code)
	ranked_code_button.text = "CÓDIGO %s COPIADO" % room_code

func _created(result: int, status: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	create_button.disabled=false; join_button.disabled=false
	if result != HTTPRequest.RESULT_SUCCESS or status != 201: message.text="Servidor indisponível. Confira o endereço e tente novamente."; return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not parsed is Dictionary or not parsed.has("code"): message.text="Resposta inválida do servidor."; return
	if parsed.has("ranked"): ranked_mode = bool(parsed.get("ranked", false))
	ranked_create_pending = false
	code_entry.text=str(parsed.code); _join_room()

func open_ranked_queue() -> void:
	ranked_mode = true
	if account_token.is_empty() or account_origin != _configured_auth_endpoint() or _base_url() != account_origin:
		message.text = "Entre com Google para entrar na classificação ranqueada."
		if is_instance_valid(auth_button): auth_button.grab_focus()
		return
	if connecting: _disconnect(false)
	create_button.text = "＋  CRIAR SALA RANQUEADA"
	join_button.text = "ENTRAR NA SALA  ›"
	map_picker.select(MAP_IDS.find("rio")); _refresh_weather("rio", "sun"); bot_picker.select(0)
	message.text = "Crie uma sala ranqueada e compartilhe o código, ou digite o código recebido. Rio · normal · 3 voltas · 2 pilotos."

func _join_room() -> void:
	if connecting or not _valid_input(true): return
	if ranked_mode and (account_token.is_empty() or _base_url() != account_origin or account_origin != _configured_auth_endpoint()): message.text = "Entre com Google no servidor configurado para entrar em uma sala ranqueada."; return
	# Room snapshots can include six small player icons.
	socket.inbound_buffer_size = 4194304
	socket.outbound_buffer_size = 131072
	room_code=code_entry.text.strip_edges(); var base := _base_url()
	var url := ("wss://"+base.trim_prefix("https://")) if base.begins_with("https://") else ("ws://"+base.trim_prefix("http://"))
	var err := socket.connect_to_url(url+"/rooms/"+room_code)
	if err != OK: message.text="Não foi possível conectar à sala."; return
	connecting=true; connection_started=Time.get_ticks_msec(); previous_state=WebSocketPeer.STATE_CONNECTING; create_button.disabled=true; join_button.disabled=true; message.text="Conectando..."

func _process(_delta: float) -> void:
	if auth_polling:
		auth_poll_elapsed += _delta
		if auth_poll_elapsed >= 1.0:
			auth_poll_elapsed = 0.0
			_poll_google_login()
	if not connecting: return
	socket.poll()
	var state := socket.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN:
		while socket.get_available_packet_count() > 0:
			var parsed: Variant=JSON.parse_string(socket.get_packet().get_string_from_utf8())
			if parsed is Dictionary: _on_message(parsed)
	elif state == WebSocketPeer.STATE_CLOSED:
		connecting=false; ready_button.disabled=true; ready_button.hide(); player_heading.hide(); player_scroll.hide(); _disable_room_controls(); create_button.disabled=false; join_button.disabled=false; player_list.text="JOGADORES  0 / 15"; message.text="Conexão encerrada ou sala indisponível."; player_ready=false
		_set_join_fields_visible(true)
		connection_lost.emit()
	elif Time.get_ticks_msec()-connection_started > 12000:
		_disconnect(); message.text="A conexão demorou demais. Confira o servidor."
	previous_state=state

func _on_message(data: Dictionary) -> void:
	match str(data.get("type","")):
		"connected":
			peer_id=str(data.get("id","")); race_available=bool(data.get("race_available",false))
			if data.has("server_time"):
				server_clock_offset_ms=float(data.server_time)-Time.get_unix_time_from_system()*1000.0
				pose_clock_offset_ms = server_clock_offset_ms
				if data.get("contact_clock", false):
					socket.send_text(JSON.stringify({"type":"clock", "sent_at":Time.get_unix_time_from_system() * 1000.0}))
			var join_data := {"type":"join","name":nickname.text.strip_edges(),"protocol":10,"token":_room_token(),"ranked":ranked_mode}
			if ranked_mode: join_data["account_token"] = account_token
			socket.send_text(JSON.stringify(join_data))
		"room":
			room_state=data
			grid_room = bool(data.get("grid_room", false))
			ranked_mode = ranked_mode or bool(data.get("ranked", false))
			var was_entering := address.visible
			_set_join_fields_visible(false)
			ranked_code_button.visible = ranked_mode
			if ranked_mode: ranked_code_button.text = "COPIAR CÓDIGO DA SALA · %s" % room_code
			player_heading.show(); player_scroll.show()
			room_updated.emit(data)
			var players: Array=data.get("players",[]); var lines := PackedStringArray(["JOGADORES  %d / %d" % [players.size(), int(data.get("capacity", 15))]])
			for player in players:
				var name := str(player.get("name","")); var mark := "✓" if player.get("ready",false) else "○"
				lines.append("%s  %s%s" % [mark,name,"  ·  ANFITRIÃO" if player.get("id","")==data.get("owner","") else ""])
				if player.get("id","")==peer_id: player_ready=bool(player.get("ready",false))
			player_list.text="\n".join(lines); ready_button.disabled=false; ready_button.show(); ready_button.text="CANCELAR" if player_ready else "PRONTO"
			garage_button.disabled = false
			settings_note.text = "Pista e regras foram definidas ao criar este código." if grid_room else ("Você é o anfitrião. Configure a corrida e aguarde todos os pilotos." if data.get("owner", "") == peer_id else "O anfitrião desta sala controla as opções da corrida.")
			map_picker.disabled=grid_room or ranked_mode or data.get("owner","")!=peer_id
			var cup: Variant = data.get("tournament")
			if not (cup is Dictionary) or not bool(cup.get("complete", false)): ceremony_shown = false
			else: call_deferred("show_tournament_ceremony_if_ready")
			var cup_active: bool = cup is Dictionary and not bool(cup.get("complete", false))
			tournament_button.disabled = grid_room or ranked_mode or data.get("owner", "") != peer_id or (cup_active and int(cup.get("completed", 0)) > 0)
			map_picker.disabled = map_picker.disabled or cup_active
			tournament_summary.text = ""
			standings_button.visible = cup is Dictionary and not cup.get("standings", []).is_empty()
			if cup is Dictionary:
				tournament_summary.text = "TORNEIO · %d / %d CORRIDAS%s" % [int(cup.get("completed",0)), cup.get("tracks",[]).size(), " · FINAL" if cup.get("complete",false) else ""]
				var lines_cup := PackedStringArray()
				for entry in cup.get("standings", []): lines_cup.append("%dº %s  ·  %d pts" % [entry.rank, entry.name, entry.points])
				standings_text.text = "\n".join(lines_cup)
			var map_index := MAP_IDS.find(str(data.get("map", "rio")))
			if map_index >= 0: map_picker.select(map_index)
			_refresh_weather(str(data.get("map", "rio")), str(data.get("weather", "sun")))
			bot_picker.select(0 if ranked_mode else clampi(int(data.get("bots", 0)), 0, 6))
			ghost_toggle.set_pressed_no_signal(bool(data.get("ghost", true)))
			ghost_toggle.disabled = grid_room or ranked_mode or data.get("owner", "") != peer_id or data.get("phase", "") != "lobby"
			unfair_toggle.set_pressed_no_signal(bool(data.get("unfair", false)))
			unfair_toggle.disabled = ranked_mode or ghost_toggle.disabled or not data.has("unfair")
			explosion_toggle.set_pressed_no_signal(bool(data.get("explosion", true)))
			explosion_toggle.disabled = grid_room or data.get("owner", "") != peer_id or data.get("phase", "") != "lobby"
			weather_picker.disabled=grid_room or ranked_mode or data.get("owner","")!=peer_id or cup_active; bot_picker.disabled=grid_room or ranked_mode or data.get("owner","")!=peer_id
			var ready_humans := players.filter(func(p): return bool(p.get("ready", false)) and (not ranked_mode or bool(p.get("authenticated", false)))).size()
			var authority_online := bool(data.get("authority_online", false))
			start_button.text = "INICIAR CORRIDA OFICIAL  ›" if ranked_mode else "INICIAR CORRIDA  ›"
			start_button.visible=race_available and data.get("owner","")==peer_id and data.get("phase","")=="lobby"
			start_button.disabled=ready_humans < (2 if ranked_mode else 1) or (ranked_mode and not authority_online) or players.size()+int(data.get("bots",0))<2 or players.size()+int(data.get("bots",0))>15 or players.any(func(p): return not p.get("ready",false))
			if cup is Dictionary and cup.get("complete",false): start_button.disabled = true
			if was_entering: ready_button.call_deferred("grab_focus")
			if ranked_mode:
				if not authority_online: message.text = "Sala ranqueada · código %s · aguardando servidor oficial de corrida." % room_code
				elif ready_humans < 2: message.text = "Sala ranqueada · código %s · aguardando outro piloto pronto." % room_code
				else: message.text = "Dois pilotos prontos. O anfitrião pode iniciar a corrida oficial."
			elif grid_room: message.text = "Sala %s · preparando a pista para a largada." % room_code
			else: message.text="Sala %s · corrida online experimental." % room_code
			if not bool(data.get("ghost", true)) and players.any(func(p): return int(p.get("protocol", 0)) < 9):
				message.text += "\nTodos precisam atualizar para usar a nova física de colisão."
		"error":
			var code := str(data.get("code", "ERRO"))
			message.text = "Atualize o jogo de todos os pilotos para usar Interlagos." if code == "ATUALIZE_TODOS_OS_JOGADORES" else ("Esta pista não está disponível nesta versão." if code == "PISTA_INVALIDA" else "Não foi possível concluir: %s" % code)
			if room_state.is_empty(): _disconnect(false)
		"race_start":
			race_id=str(data.get("race_id","")); pose_sequence=0
			if not race_id.is_empty():
				var cup: Variant = room_state.get("tournament")
				if cup is Dictionary:
					var stage_index := int(cup.get("completed", 0)); var stages: Array = cup.get("tracks", [])
					if stage_index < stages.size() and stages[stage_index] is Dictionary: data["weather"] = stages[stage_index].get("weather", "sun")
				if grid_room: grid_race_started.emit(data)
				else: race_started.emit(data)
		"race_go":
			if data.get("race_id", "")==race_id: race_go.emit(float(data.get("start_at", 0)))
		"pose":
			if not race_id.is_empty() and data.get("race_id","")==race_id and data.get("id","")!=peer_id: remote_pose_received.emit(data)
		"rev":
			if grid_room and data.get("id", "") != peer_id: remote_rev_received.emit(data)
		"power_input", "power_state":
			if not race_id.is_empty() and data.get("race_id", "") == race_id: power_message.emit(data)
		"collision":
			if not race_id.is_empty() and data.get("race_id", "") == race_id: collision_received.emit(data)
		"race_input", "race_state":
			if not race_id.is_empty() and data.get("race_id", "") == race_id: host_physics_message.emit(data)
		"clock":
			var received_at := Time.get_unix_time_from_system() * 1000.0
			pose_clock_offset_ms = float(data.server_time) - (float(data.sent_at) + received_at) * 0.5

func send_collision(sequence: int, cars: Array, strength: float) -> void:
	if race_id.is_empty() or socket.get_ready_state() != WebSocketPeer.STATE_OPEN: return
	socket.send_text(JSON.stringify({"type":"collision", "race_id":race_id, "seq":sequence, "cars":cars, "strength":strength}))

func send_host_physics(data: Dictionary) -> void:
	if race_id.is_empty() or socket.get_ready_state() != WebSocketPeer.STATE_OPEN: return
	data["race_id"] = race_id
	socket.send_text(JSON.stringify(data))

func send_power(data: Dictionary) -> void:
	if race_id.is_empty() or socket.get_ready_state() != WebSocketPeer.STATE_OPEN: return
	data["race_id"] = race_id
	socket.send_text(JSON.stringify(data))

func send_pose(position: Vector3, rotation: Quaternion, velocity: Vector3, reset_epoch: int = 0, length_scale: float = 1.0) -> void:
	if race_id.is_empty() or socket.get_ready_state()!=WebSocketPeer.STATE_OPEN: return
	pose_sequence+=1
	socket.send_text(JSON.stringify({"type":"pose","race_id":race_id,"seq":pose_sequence,"position":[position.x,position.y,position.z],"rotation":[rotation.x,rotation.y,rotation.z,rotation.w],"velocity":[velocity.x,velocity.y,velocity.z],"reset_epoch":reset_epoch,"length_scale":length_scale,"sample_time":Time.get_unix_time_from_system() * 1000.0 + pose_clock_offset_ms}))

func send_bot_pose(index: int, position: Vector3, rotation: Quaternion, velocity: Vector3, reset_epoch: int = 0) -> void:
	if race_id.is_empty() or socket.get_ready_state()!=WebSocketPeer.STATE_OPEN: return
	var sequence := int(bot_sequences.get(index, 0)) + 1; bot_sequences[index] = sequence
	socket.send_text(JSON.stringify({"type":"bot_pose", "race_id":race_id, "bot":index, "seq":sequence, "position":[position.x,position.y,position.z], "rotation":[rotation.x,rotation.y,rotation.z,rotation.w], "velocity":[velocity.x,velocity.y,velocity.z],"reset_epoch":reset_epoch}))

func finish_bot(index: int) -> void:
	if not race_id.is_empty() and socket.get_ready_state()==WebSocketPeer.STATE_OPEN: socket.send_text(JSON.stringify({"type":"bot_finish", "race_id":race_id, "bot":index}))

func finish_race() -> void:
	if not race_id.is_empty() and socket.get_ready_state()==WebSocketPeer.STATE_OPEN:
		socket.send_text(JSON.stringify({"type":"finish","race_id":race_id}))

func race_loaded() -> void:
	if not race_id.is_empty() and socket.get_ready_state()==WebSocketPeer.STATE_OPEN:
		socket.send_text(JSON.stringify({"type":"loaded","race_id":race_id}))

func grid_loaded() -> void:
	if grid_room and socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		socket.send_text(JSON.stringify({"type":"grid_loaded"}))

func send_grid_rev(value: float) -> void:
	if grid_room and socket.get_ready_state() == WebSocketPeer.STATE_OPEN and room_state.get("phase", "lobby") == "lobby":
		socket.send_text(JSON.stringify({"type":"rev", "value":clampf(value, 0.0, 1.0)}))

func return_to_lobby() -> void:
	if socket.get_ready_state()==WebSocketPeer.STATE_OPEN: socket.send_text(JSON.stringify({"type":"return"}))

func _toggle_ready() -> void:
	if socket.get_ready_state()==WebSocketPeer.STATE_OPEN:
		send_appearance()
		socket.send_text(JSON.stringify({"type":"ready","ready":not player_ready}))

func send_appearance() -> void:
	if socket.get_ready_state()!=WebSocketPeer.STATE_OPEN: return
	var identity := GameSelection.selected_identity()
	var appearance := {"primary":identity.primary.to_html(false), "accent":identity.accent.to_html(false), "suit":identity.pilot_suit.to_html(false), "helmet":identity.pilot_helmet.to_html(false), "tire":identity.garage_tire_color.to_html(false), "gradient_end":identity.garage_gradient_end.to_html(false)}
	appearance["fire"] = identity.garage_fire
	appearance["car"] = GameSelection.selected_car
	socket.send_text(JSON.stringify({"type":"appearance","appearance":appearance}))

func _start_race() -> void:
	if race_available and socket.get_ready_state()==WebSocketPeer.STATE_OPEN: socket.send_text(JSON.stringify({"type":"start", "map":MAP_IDS[map_picker.selected]}))

func request_grid_start() -> void:
	if grid_room and race_available and socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		socket.send_text(JSON.stringify({"type":"start", "map":str(room_state.get("map", "rio"))}))

func _disconnect(reset_message: bool = true) -> void:
	if socket.get_ready_state() != WebSocketPeer.STATE_CLOSED: socket.close()
	# Drop the old peer immediately so its TCP connection cannot occupy a slot
	# when the lobby screen stops polling after the player leaves.
	socket = WebSocketPeer.new(); peer_id = ""; race_id = ""; room_state = {}; race_available = false; start_button.hide()
	connecting=false; player_ready=false; ready_button.disabled=true; ready_button.hide(); player_heading.hide(); player_scroll.hide(); _disable_room_controls(); create_button.disabled=false; join_button.disabled=false; player_list.text="JOGADORES  0 / 15"
	_set_join_fields_visible(true)
	if reset_message: message.text="Desconectado da sala."

func _exit_tree() -> void:
	if not keep_connection and socket.get_ready_state() != WebSocketPeer.STATE_CLOSED: socket.close()
