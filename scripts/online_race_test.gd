extends Node

# Local-test-only integration of the relay. Finishing, results, recovery after
# disconnect and authoritative collision handling are not implemented yet.
var session: Node3D
var lobby: Node
var info: Dictionary
var remote_cars := {}
var players: Array = []
var elapsed_since_send := 0.0
const POSE_SEND_INTERVAL := 1.0 / 30.0
var started := false
var local_slot := 0
var notice: Label
var results_panel: PanelContainer
var results_text: Label
var return_button: Button
var finished := false
var start_lights: Label
var bots: Array = []
var bot_drivers: Array = []
var bot_finished := {}
var is_host := false
var phase: String:
	get:
		if not is_instance_valid(lobby) or not lobby.connecting: return "finished"
		if bool(info.get("ranked", false)): return str(lobby.room_state.get("phase", "finished"))
		if lobby.room_state.get("owner", "") != info.get("owner", ""): return "finished"
		return "racing" if started else "intro"
var power_cars: Dictionary = {}
var contacts: Node
var synchronized_contacts := false
var host_physics: Node
var authoritative := false
var grid_status: Label
var grid_go_button: Button
var grid_exit_button: Button
var garage_button: Button
var garage_panel: PanelContainer
var primary_picker: ColorPickerButton
var accent_picker: ColorPickerButton
var extra_color_pickers: Dictionary = {}
var draft_extra_colors: Dictionary = {}
var applied_extra_colors: Dictionary = {}
var preview_tire := Color.WHITE
var fire_toggle: CheckButton
var roof_picker: OptionButton
var draft_primary := Color.WHITE
var draft_accent := Color.WHITE
var applied_primary := Color.WHITE
var applied_accent := Color.WHITE
var preview_primary := Color.WHITE
var preview_accent := Color.WHITE
var green_cheer: AudioStreamPlayer
var rev_send_elapsed := 0.0
const COLORS := ["ea403c", "2d76db", "2dad79", "edb02b", "9857ce", "dc65b4"]

func _ready() -> void:
	lobby=GameSelection.online_lobby; info=GameSelection.online_race_info
	if not is_instance_valid(lobby): queue_free(); return
	players=info.get("players",[])
	var ranked := bool(info.get("ranked", false))
	# Ranked races always use the separate headless service as physics host.
	# The room owner is still a normal input client and must forward controls.
	is_host = not ranked and str(info.get("owner", lobby.room_state.get("owner", ""))) == lobby.peer_id
	for i in players.size():
		if str(players[i].get("id",""))==lobby.peer_id: local_slot=int(players[i].get("slot", i))
	var ghost_mode := bool(info.get("ghost", true))
	authoritative = not ghost_mode and bool(info.get("host_physics", false))
	synchronized_contacts = not ghost_mode and not authoritative and bool(info.get("synchronized_contacts", false))
	var ignore_car_contacts := ghost_mode or synchronized_contacts or (authoritative and not is_host)
	session.car.collision_mask = 1 if ignore_car_contacts else 3; session.car.car_contacts_enabled = not ignore_car_contacts
	var player_pose := _grid_pose(local_slot)
	session.car.freeze=true; session.car.global_transform=player_pose; session.car.reset_physics_interpolation()
	for i in players.size():
		var data: Dictionary=players[i]; var id:=str(data.get("id",""))
		if id==lobby.peer_id or lobby.grid_room and not bool(data.get("loaded", false)): continue
		var slot := int(data.get("slot", i))
		var remote=preload("res://scripts/online_remote_car.gd").new(); remote.name="OnlineRacer_%d" % slot; remote.pilot_name=str(data.get("name","PILOTO")); remote.palette=Color(COLORS[slot%COLORS.size()]); remote.appearance=data.get("appearance", {}); remote.ghost_mode=ignore_car_contacts
		remote.host_driven = authoritative and is_host
		if authoritative and session.has_method("start_session"):
			var roster := GameSelection.identities()
			remote.geometry_length_scale = roster[clampi(int(remote.appearance.get("car", 3)), 0, roster.size() - 1)].length_scale
		session.add_child(remote)
		var pose:=_grid_pose(slot); var q:=pose.basis.get_rotation_quaternion()
		remote.apply_pose({"seq":0,"position":[pose.origin.x,pose.origin.y,pose.origin.z],"rotation":[q.x,q.y,q.z,q.w]})
		remote.set_meta("appearance_snapshot", data.get("appearance", {})); remote.set_meta("slot", slot); remote_cars[id]=remote
	for i in int(info.get("bots", 0)):
		var bot_id := "bot-%d" % i
		var highest_slot := -1
		for player in players: highest_slot = maxi(highest_slot, int(player.get("slot", 0)))
		var slot := highest_slot + 1 + i
		if is_host:
			var bot: RacingCar = preload("res://scenes/f1_car.tscn").instantiate()
			bot.name = "OnlineBot_%d" % i; bot.set_meta("grid_slot", slot); bot.build_default_visuals = false; bot.geometry_length_scale = 1.12; bot.freeze = true; bot.set_physics_process(false); bot.transform = _grid_pose(slot); session.add_child(bot); bot.collision_mask = 1 if ignore_car_contacts else 3; bot.car_contacts_enabled = not ignore_car_contacts
			var identity: PrototypeIdentity = preload("res://resources/p16lego_identity.tres").duplicate(true); identity.primary = Color(COLORS[(i + players.size()) % COLORS.size()]); identity.prototype_name = "BOT %d" % (i + 1)
			var assembly := PrototypeAssembly.new(); assembly.car = bot; assembly.identity = identity; bot.add_child(assembly); assembly.configure_online_bot_visuals()
			bot.driver.set_physics_process(false)
			var driver := PrototypeAI.new(); driver.car = bot; driver.track = session.track; driver.other = session.car; driver.set_physics_process(false); bot.add_child(driver); driver.set_physics_process(false)
			bots.append(bot); bot_drivers.append(driver)
		else:
			var remote = preload("res://scripts/online_remote_car.gd").new(); remote.name = "OnlineBot_%d" % i; remote.pilot_name = "BOT %d" % (i + 1); remote.palette = Color(COLORS[(i + players.size()) % COLORS.size()]); remote.ghost_mode=ignore_car_contacts; remote.wait_engine_enabled = false; remote.set_meta("slot", slot); session.add_child(remote)
			var pose := _grid_pose(slot); var q := pose.basis.get_rotation_quaternion()
			remote.apply_pose({"seq":0,"position":[pose.origin.x,pose.origin.y,pose.origin.z],"rotation":[q.x,q.y,q.z,q.w]}); remote_cars[bot_id] = remote
	if is_host:
		for driver in bot_drivers:
			for bot in bots:
				if bot != driver.car: driver.rivals.append(bot)
			driver.rivals.append(session.car)
			for remote in remote_cars.values(): driver.rivals.append(remote.vehicle)
	lobby.remote_pose_received.connect(_on_pose)
	lobby.room_updated.connect(_on_room_updated)
	lobby.connection_lost.connect(_on_connection_lost)
	lobby.race_go.connect(_on_race_go)
	if lobby.has_signal("remote_rev_received"): lobby.remote_rev_received.connect(_on_remote_rev)
	if lobby.has_signal("grid_race_started"): lobby.grid_race_started.connect(_on_grid_race_started)
	if synchronized_contacts:
		contacts = preload("res://scripts/online_contacts.gd").new()
		contacts.race = self
		add_child(contacts)
	if authoritative:
		host_physics = preload("res://scripts/online_host_physics.gd").new()
		host_physics.race = self
		add_child(host_physics)
	if bool(info.get("unfair", false)):
		power_cars[lobby.peer_id] = session.car
		for id in remote_cars: power_cars[id] = remote_cars[id].vehicle
		for i in bots.size(): power_cars["bot-%d" % i] = bots[i]
		var powers := preload("res://scripts/online_unfair_race.gd").new()
		powers.name = "OnlinePowers"
		powers.session = session
		powers.controller = self
		powers.human_cars.append(session.car)
		for car in power_cars.values(): powers.vehicles.append(car)
		add_child(powers)
	session.lap_completed.connect(_on_lap_completed)
	if session.track.checkpoint_crossed.is_connected(session._on_checkpoint): session.track.checkpoint_crossed.disconnect(session._on_checkpoint)
	session.track.checkpoint_crossed_by.connect(_checkpoint)
	var layer:=CanvasLayer.new(); layer.layer=5; add_child(layer)
	notice=Label.new(); notice.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); notice.offset_left=-280; notice.offset_right=280; notice.offset_top=40; notice.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; notice.add_theme_font_size_override("font_size",34); notice.add_theme_color_override("font_color",Color("ffca40")); notice.add_theme_color_override("font_outline_color",Color.BLACK); notice.add_theme_constant_override("outline_size",5); layer.add_child(notice)
	start_lights=Label.new(); start_lights.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); start_lights.offset_left=-250; start_lights.offset_right=250; start_lights.offset_top=90; start_lights.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; start_lights.add_theme_font_size_override("font_size",48); start_lights.add_theme_color_override("font_color",Color("ff4545")); start_lights.add_theme_color_override("font_outline_color",Color.BLACK); start_lights.add_theme_constant_override("outline_size",6); layer.add_child(start_lights)
	results_panel=PanelContainer.new(); results_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER); results_panel.offset_left=-240; results_panel.offset_right=240; results_panel.offset_top=-150; results_panel.offset_bottom=150; layer.add_child(results_panel); results_panel.hide()
	var result_style := StyleBoxFlat.new(); result_style.bg_color=Color("10263a"); result_style.set_corner_radius_all(18); result_style.border_width_top=5; result_style.border_color=Color("ffbf3f"); result_style.content_margin_left=20; result_style.content_margin_right=20; result_style.content_margin_top=18; result_style.content_margin_bottom=18; results_panel.add_theme_stylebox_override("panel",result_style)
	var column:=VBoxContainer.new(); results_panel.add_child(column)
	results_text=Label.new(); results_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; results_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; results_text.custom_minimum_size=Vector2(440,160); column.add_child(results_text)
	results_text.add_theme_font_size_override("font_size",22); results_text.add_theme_color_override("font_color",Color("ffcf52"))
	if lobby.grid_room:
		grid_status = Label.new(); grid_status.position = Vector2(28, 250); grid_status.custom_minimum_size = Vector2(330, 60); grid_status.add_theme_font_size_override("font_size", 14); grid_status.add_theme_color_override("font_color", Color("eaf7ff")); grid_status.add_theme_color_override("font_outline_color", Color.BLACK); grid_status.add_theme_constant_override("outline_size", 4); layer.add_child(grid_status)
		garage_button = Button.new(); garage_button.text = "PERSONALIZAR"; garage_button.position = Vector2(28, 317); garage_button.custom_minimum_size = Vector2(164, 44); garage_button.pressed.connect(_toggle_garage); layer.add_child(garage_button)
		grid_go_button = Button.new(); grid_go_button.text = "LARGAR  ›"; grid_go_button.position = Vector2(208, 317); grid_go_button.custom_minimum_size = Vector2(164, 44); grid_go_button.pressed.connect(func(): lobby.request_grid_start()); layer.add_child(grid_go_button)
		grid_exit_button = Button.new(); grid_exit_button.text = "SAIR DA SALA"; grid_exit_button.position = Vector2(388, 317); grid_exit_button.custom_minimum_size = Vector2(164, 44); grid_exit_button.pressed.connect(_go_menu); layer.add_child(grid_exit_button)
		_build_garage(layer)
		grid_go_button.visible = is_host
		_update_grid_hud(lobby.room_state)
		lobby.grid_loaded()
		lobby.send_appearance()
	return_button=Button.new(); return_button.text="VOLTAR AO LOBBY"; return_button.pressed.connect(func(): lobby.return_to_lobby()); column.add_child(return_button)
	var menu_button:=Button.new(); menu_button.text="MENU"; menu_button.pressed.connect(_go_menu); column.add_child(menu_button)
	if float(info.get("start_at", 0)) <= 0: lobby.race_loaded()

func _weather_index(weather: String) -> int:
	match weather:
		"rain": return 1
		"night": return 2
		_: return 0

func _on_race_go(start_at: float) -> void:
	info["start_at"] = start_at

func _on_remote_rev(data: Dictionary) -> void:
	var remote: Node = remote_cars.get(str(data.get("id", "")))
	if is_instance_valid(remote): remote.set_wait_rev(float(data.get("value", 0.0)))

func _on_grid_race_started(data: Dictionary) -> void:
	if is_instance_valid(garage_panel) and garage_panel.visible: _discard_garage_draft()
	if is_instance_valid(garage_button): garage_button.disabled = true
	for key in data: info[key] = data[key]
	info["start_at"] = 0
	lobby.race_loaded()
	_update_grid_hud(lobby.room_state)
	grid_status.hide(); garage_button.hide(); grid_go_button.hide(); grid_exit_button.hide()

func _toggle_garage() -> void:
	if not is_instance_valid(garage_panel): return
	if garage_panel.visible:
		_discard_garage_draft()
	else:
		var identity := GameSelection.selected_identity()
		applied_primary = identity.primary; applied_accent = identity.accent
		draft_primary = applied_primary; draft_accent = applied_accent; preview_primary = applied_primary; preview_accent = applied_accent
		primary_picker.color = draft_primary; accent_picker.color = draft_accent
		for field in ["suit", "helmet", "tire", "gradient_end"]:
			var color: Color = _identity_color(identity, field)
			applied_extra_colors[field] = color; draft_extra_colors[field] = color
			(extra_color_pickers[field] as ColorPickerButton).color = color
		preview_tire = draft_extra_colors["tire"]
		fire_toggle.button_pressed = identity.garage_fire
		roof_picker.select(clampi(identity.garage_roof_accessory, 0, 3))
		garage_panel.show()

func _build_garage(layer: CanvasLayer) -> void:
	garage_panel = PanelContainer.new(); garage_panel.position = Vector2(28, 350); garage_panel.custom_minimum_size = Vector2(460, 300); layer.add_child(garage_panel); garage_panel.hide()
	var box := VBoxContainer.new(); box.add_theme_constant_override("separation", 8); garage_panel.add_child(box)
	var title := Label.new(); title.text = "GARAGEM · PRÉVIA PRIVADA · APLICAR PARA COMPARTILHAR"; title.add_theme_font_size_override("font_size", 14); box.add_child(title)
	var row := HBoxContainer.new(); box.add_child(row)
	primary_picker = _color_picker_column(row, "PINTURA", draft_primary)
	accent_picker = _color_picker_column(row, "DESTAQUE", draft_accent)
	primary_picker.color_changed.connect(func(value: Color): draft_primary = value; _preview_draft_colors())
	accent_picker.color_changed.connect(func(value: Color): draft_accent = value; _preview_draft_colors())
	for pair_group in [[ ["suit", "ROUPA"], ["helmet", "CAPACETE"] ], [ ["tire", "PNEU"], ["gradient_end", "GRADIENTE"] ]]:
		var color_row := HBoxContainer.new(); box.add_child(color_row)
		for pair in pair_group:
			var picker := _color_picker_column(color_row, pair[1], Color.WHITE)
			extra_color_pickers[pair[0]] = picker
			var field_name: String = pair[0]
			picker.color_changed.connect(func(value: Color): draft_extra_colors[field_name] = value)
	var options := HBoxContainer.new(); box.add_child(options)
	fire_toggle = CheckButton.new(); fire_toggle.text = "CHAMAS"; options.add_child(fire_toggle)
	roof_picker = OptionButton.new(); roof_picker.add_item("TETO · NENHUM", 0); roof_picker.add_item("TETO · 1", 1); roof_picker.add_item("TETO · 2", 2); roof_picker.add_item("TETO · 3", 3); options.add_child(roof_picker)
	var actions := HBoxContainer.new(); box.add_child(actions)
	var cancel := Button.new(); cancel.text = "DESCARTAR RASCUNHO"; cancel.pressed.connect(_discard_garage_draft); actions.add_child(cancel)
	var apply := Button.new(); apply.text = "APLICAR À SALA"; apply.pressed.connect(_apply_garage_draft); actions.add_child(apply)
	_preview_draft_colors()

func _color_picker_column(parent: Node, label_text: String, initial: Color) -> ColorPickerButton:
	var column := VBoxContainer.new(); column.size_flags_horizontal = Control.SIZE_EXPAND_FILL; parent.add_child(column)
	var label := Label.new(); label.text = label_text; label.add_theme_font_size_override("font_size", 10); column.add_child(label)
	var picker := ColorPickerButton.new(); picker.color = initial; picker.custom_minimum_size.y = 30; picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL; picker.tooltip_text = label_text; column.add_child(picker)
	return picker

func _preview_draft_colors() -> void:
	if not is_instance_valid(session) or not is_instance_valid(session.assembly): return
	var next_tire: Color = draft_extra_colors.get("tire", preview_tire)
	_repaint_model(session.assembly.model, preview_primary, preview_accent, draft_primary, draft_accent, preview_tire, next_tire)
	preview_primary = draft_primary; preview_accent = draft_accent; preview_tire = next_tire

func _discard_garage_draft() -> void:
	if is_instance_valid(session.assembly): _repaint_model(session.assembly.model, preview_primary, preview_accent, applied_primary, applied_accent, preview_tire, applied_extra_colors.get("tire", preview_tire))
	preview_primary = applied_primary; preview_accent = applied_accent; preview_tire = applied_extra_colors.get("tire", preview_tire)
	draft_extra_colors = applied_extra_colors.duplicate(true)
	garage_panel.hide()

func _repaint_model(model: Node, old_primary: Color, old_accent: Color, new_primary: Color, new_accent: Color, old_tire: Color, new_tire: Color) -> void:
	if not is_instance_valid(model): return
	for child in model.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := child as MeshInstance3D
		if mesh_node.mesh == null: continue
		for surface in mesh_node.mesh.get_surface_count():
			var material := mesh_node.get_active_material(surface)
			if not material is StandardMaterial3D: continue
			var current := (material as StandardMaterial3D).albedo_color
			var replacement := new_primary if current.is_equal_approx(old_primary) else (new_accent if current.is_equal_approx(old_accent) else (new_tire if current.is_equal_approx(old_tire) else current))
			if replacement == current: continue
			var copy := (material as StandardMaterial3D).duplicate() as StandardMaterial3D; copy.albedo_color = replacement
			mesh_node.set_surface_override_material(surface, copy)

func _apply_garage_draft() -> void:
	var identity := GameSelection.selected_identity()
	identity.primary = draft_primary; identity.accent = draft_accent
	identity.pilot_suit = draft_extra_colors.get("suit", identity.pilot_suit); identity.pilot_helmet = draft_extra_colors.get("helmet", identity.pilot_helmet)
	identity.garage_tire_color = draft_extra_colors.get("tire", identity.garage_tire_color); identity.garage_gradient_end = draft_extra_colors.get("gradient_end", identity.garage_gradient_end)
	identity.garage_fire = fire_toggle.button_pressed; identity.garage_roof_accessory = roof_picker.get_selected_id()
	applied_primary = draft_primary; applied_accent = draft_accent
	applied_extra_colors = draft_extra_colors.duplicate(true)
	preview_primary = applied_primary; preview_accent = applied_accent
	if is_instance_valid(session.assembly):
		session.assembly.identity.primary = draft_primary; session.assembly.identity.accent = draft_accent
		session.assembly.identity.pilot_suit = identity.pilot_suit; session.assembly.identity.pilot_helmet = identity.pilot_helmet; session.assembly.identity.garage_tire_color = identity.garage_tire_color; session.assembly.identity.garage_gradient_end = identity.garage_gradient_end
		session.assembly.identity.garage_fire = identity.garage_fire; session.assembly.identity.garage_roof_accessory = identity.garage_roof_accessory
		for child in session.car.get_children():
			if child.get_script() == preload("res://scripts/garage_cosmetics.gd"): child.queue_free()
		var cosmetics := preload("res://scripts/garage_cosmetics.gd").new(); cosmetics.identity = session.assembly.identity; session.car.add_child(cosmetics)
	if is_instance_valid(lobby): lobby.send_appearance()
	garage_panel.hide()

func _identity_color(identity: PrototypeIdentity, field: String) -> Color:
	match field:
		"suit": return identity.pilot_suit
		"helmet": return identity.pilot_helmet
		"tire": return identity.garage_tire_color
		"gradient_end": return identity.garage_gradient_end
	return Color.WHITE

func _update_grid_hud(state: Dictionary) -> void:
	if not is_instance_valid(grid_status): return
	if float(info.get("start_at", 0)) <= 0:
		var was_host := is_host
		info["owner"] = str(state.get("owner", ""))
		is_host = str(state.get("owner", "")) == lobby.peer_id
		grid_go_button.visible = is_host
		if is_host and not was_host and bots.is_empty() and int(info.get("bots", state.get("bots", 0))) > 0:
			_promote_grid_bots()
	var pilots: Array = state.get("players", [])
	var rows := PackedStringArray(["SALA %s  ·  %s" % [lobby.room_code, str(state.get("map", "rio")).to_upper()]])
	for pilot in pilots:
		var ready := "PRONTO" if bool(pilot.get("loaded", false)) else "CARREGANDO"
		rows.append("%s  ·  %s" % [str(pilot.get("name", "PILOTO")), ready])
	grid_status.text = "\n".join(rows)
	if is_instance_valid(grid_go_button):
		grid_go_button.disabled = state.get("phase", "lobby") != "lobby" or state.get("owner", "") != lobby.peer_id or pilots.any(func(p): return not bool(p.get("loaded", false))) or pilots.size() + int(state.get("bots", 0)) < 2

func _promote_grid_bots() -> void:
	var highest_slot := -1
	for player in players: highest_slot = maxi(highest_slot, int(player.get("slot", 0)))
	for i in int(info.get("bots", 0)):
		var bot_id := "bot-%d" % i
		var proxy: Node = remote_cars.get(bot_id)
		if not is_instance_valid(proxy): continue
		var slot := highest_slot + 1 + i
		proxy.set_meta("slot", slot); proxy.host_driven = true; proxy.set_bot_proxy_active(false); proxy.vehicle.freeze = true; proxy.vehicle.transform = _grid_pose(slot); proxy.vehicle.collision_mask = session.car.collision_mask; proxy.vehicle.car_contacts_enabled = session.car.car_contacts_enabled
		var driver := PrototypeAI.new(); driver.car = proxy.vehicle; driver.track = session.track; driver.other = session.car; driver.set_physics_process(false); proxy.vehicle.add_child(driver); driver.set_physics_process(false)
		for other in bots:
			if other != proxy.vehicle: driver.rivals.append(other)
		for other_remote in remote_cars.values():
			if other_remote != proxy and not str(other_remote.name).begins_with("OnlineBot_"): driver.rivals.append(other_remote.vehicle)
		driver.rivals.append(session.car)
		bots.append(proxy.vehicle); bot_drivers.append(driver)
		if power_cars.has(bot_id): power_cars[bot_id] = proxy.vehicle

func _grid_pose(slot: int) -> Transform3D:
	var count: int=session.track.points.size()
	var gate: Node3D = session.track.get_node_or_null("Generated/Checkpoint0")
	var index: int=session.track.nearest_index(gate.global_position if gate else session.track.spawn_transform().origin)
	var distance := 6.0 + float(int(slot/2))*9.0; var travelled:=0.0
	while travelled<distance:
		var previous:=posmod(index-1,count); travelled+=session.track.points[index].distance_to(session.track.points[previous]); index=previous
	var pose: Transform3D=session.track.road_transform(index)
	pose.origin+=pose.basis.x*(-2.5 if slot%2==0 else 2.5)-Vector3.UP*.2
	return pose

func _process(delta: float) -> void:
	if not is_instance_valid(lobby) or not lobby.connecting:
		notice.text="CONEXÃO PERDIDA"; return
	if float(info.get("start_at", 0)) <= 0:
		session.car.start_rev_enabled = true
		if lobby.grid_room and lobby.room_state.get("phase", "lobby") == "lobby":
			rev_send_elapsed += delta
			if rev_send_elapsed >= 0.2:
				rev_send_elapsed = 0.0; lobby.send_grid_rev(session.car.delivered_throttle)
		notice.text="AGUARDANDO OS PILOTOS"
		start_lights.text="○  ○  ○"
		return
	var remaining: float=(float(info.get("start_at",0))-Time.get_unix_time_from_system()*1000.0-float(lobby.server_clock_offset_ms))/1000.0
	if not started:
		session.car.start_rev_enabled = true
		notice.text="PREPARE-SE  ·  LARGADA" if remaining>1.0 else "ATENÇÃO!"
		var lit := clampi(6 - ceili(remaining), 0, 5)
		start_lights.text = "● ".repeat(lit) + "○ ".repeat(5-lit)
		if remaining<=0:
			started=true; session.car.start_rev_enabled=false; session.car.freeze=false; session.expected_checkpoint=0; session.lap_running=false; notice.text="VAI!"; start_lights.text="●  ●  ●  ●  ●"; start_lights.add_theme_color_override("font_color", Color("55ed80"))
			if lobby.grid_room:
				for remote in remote_cars.values(): remote.set_wait_rev(0.0)
				session.cameras.set_view(1)
				_play_green_cheer()
			for remote in remote_cars.values():
				if remote.name.begins_with("OnlineBot_"): remote.set_bot_proxy_active(true)
			for i in bots.size(): _set_bot_active(bots[i], true); bot_drivers[i].set_physics_process(true)
			if authoritative and is_host:
				for remote in remote_cars.values(): remote.vehicle.freeze = false
	else:
		if remaining < -1.5: notice.text=""; start_lights.hide()
		if authoritative: return
		elapsed_since_send+=delta
		if elapsed_since_send>=POSE_SEND_INTERVAL:
			elapsed_since_send=fmod(elapsed_since_send, POSE_SEND_INTERVAL); lobby.send_pose(session.car.global_position,session.car.global_basis.get_rotation_quaternion(),session.car.linear_velocity, session.car.reset_epoch, session.car.geometry_length_scale)
			for i in bots.size():
				var bot: RacingCar = bots[i]
				lobby.send_bot_pose(i, bot.global_position, bot.global_basis.get_rotation_quaternion(), bot.linear_velocity, bot.reset_epoch)
				if bot_drivers[i].completed_circuits >= int(info.get("laps", 3)) and not bot_finished.has(i):
					bot_finished[i] = true; lobby.finish_bot(i)

func _on_pose(data: Dictionary) -> void:
	var remote: Node=remote_cars.get(str(data.get("id","")))
	if is_instance_valid(remote): remote.apply_pose(data)
	if is_instance_valid(contacts): contacts.record_remote(data)

func _play_green_cheer() -> void:
	if not is_instance_valid(green_cheer):
		green_cheer = AudioStreamPlayer.new(); green_cheer.stream = load("res://assets/audio/championship_cheer.ogg"); green_cheer.bus = "Crowd"; green_cheer.volume_db = -3.0; add_child(green_cheer)
	green_cheer.play()

func power_car_finished(car: RacingCar) -> bool:
	if car == session.car: return finished
	var id: Variant = power_cars.find_key(car)
	if id == null: return true
	if str(id).begins_with("bot-"): return bot_finished.has(str(id).trim_prefix("bot-").to_int())
	for result in lobby.room_state.get("results", []):
		if result.get("id") == id: return true
	for player in lobby.room_state.get("players", []):
		if player.get("id") == id: return false
	return true

func _checkpoint(vehicle: RacingCar, index: int, forward: bool) -> void:
	if authoritative:
		if started and is_host: host_physics.checkpoint(vehicle, index, forward)
		return
	if started and not finished and vehicle==session.car: session._on_checkpoint(index,forward)

func _on_lap_completed(number: int, _seconds: float) -> void:
	if authoritative: return
	if finished or number < int(info.get("laps",3)): return
	finished=true; session.lap_running=false; lobby.finish_race(); results_panel.show(); return_button.grab_focus()
	_update_results(lobby.room_state)

func _on_room_updated(state: Dictionary) -> void:
	_update_grid_hud(state)
	if lobby.grid_room: _sync_grid_roster(state.get("players", []), state.get("phase", "") == "racing")
	if lobby.grid_room and state.get("phase", "") == "lobby" and (started or finished):
		started = false; finished = false; info["start_at"] = 0.0; session.car.freeze = true; session.car.start_rev_enabled = true
		session.expected_checkpoint = 0; session.lap_running = false; elapsed_since_send = 0.0; results_panel.hide()
		session.lap = 0; session.elapsed = 0.0; session.last_lap = 0.0; session.best = INF
		session.car.global_transform = _grid_pose(local_slot); session.car.linear_velocity = Vector3.ZERO; session.car.angular_velocity = Vector3.ZERO; session.car.reset_physics_interpolation()
		for id in remote_cars:
			var remote: Node = remote_cars[id]
			if is_instance_valid(remote):
				remote.reset_to_grid(_grid_pose(int(remote.get_meta("slot", 0))))
				if remote.name.begins_with("OnlineBot_"): remote.set_bot_proxy_active(false)
		if is_instance_valid(garage_button): garage_button.disabled = false
		grid_status.show(); garage_button.show(); grid_exit_button.show(); grid_go_button.visible = is_host
		for i in bots.size():
			_set_bot_active(bots[i], false); bots[i].freeze = true; bots[i].global_transform = _grid_pose(int(bots[i].get_meta("grid_slot", players.size() + i))); bots[i].linear_velocity = Vector3.ZERO; bots[i].angular_velocity = Vector3.ZERO; bot_drivers[i].set_physics_process(false)
		lobby.grid_loaded()

	if state.get("phase", "") == "lobby" and not lobby.grid_room and (started or synchronized_contacts or authoritative):
		GameSelection.return_to_online_lobby=true
		get_tree().paused=false
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	elif authoritative and not finished and state.get("results", []).any(func(result): return result.get("id") == lobby.peer_id):
		finished = true
		session.lap_running = false
		results_panel.show()
		return_button.grab_focus()
		_update_results(state)
	elif finished: _update_results(state)

func _set_bot_active(bot: RacingCar, active: bool) -> void:
	bot.set_physics_process(active)
	if is_instance_valid(bot.driver): bot.driver.set_physics_process(false)

func _sync_grid_roster(current_players: Array, in_race: bool = false) -> void:
	var present := {}
	var eligible := {}
	for data in current_players:
		if not data is Dictionary: continue
		var id := str(data.get("id", "")); present[id] = true
		if bool(data.get("loaded", false)) or in_race and bool(data.get("ready", false)): eligible[id] = true
		if id == lobby.peer_id or not bool(data.get("loaded", false)) and not in_race: continue
		if remote_cars.has(id):
			var existing: Node = remote_cars[id]
			if existing.get_meta("appearance_snapshot", {}) == data.get("appearance", {}): continue
			remote_cars.erase(id); existing.queue_free()
		var slot := int(data.get("slot", remote_cars.size() + 1))
		var remote = preload("res://scripts/online_remote_car.gd").new()
		remote.name = "OnlineRacer_%d" % slot; remote.pilot_name = str(data.get("name", "PILOTO")); remote.palette = Color(COLORS[slot % COLORS.size()]); remote.appearance = data.get("appearance", {}); remote.ghost_mode = bool(info.get("ghost", true)) or synchronized_contacts or (authoritative and not is_host)
		remote.host_driven = authoritative and is_host
		session.add_child(remote)
		var pose := _grid_pose(slot); var q := pose.basis.get_rotation_quaternion()
		remote.apply_pose({"seq":0, "position":[pose.origin.x,pose.origin.y,pose.origin.z], "rotation":[q.x,q.y,q.z,q.w]})
		remote.set_meta("appearance_snapshot", data.get("appearance", {}))
		remote.set_meta("slot", slot)
		remote_cars[id] = remote
	for id in remote_cars.keys():
		if str(id).begins_with("bot-") or (present.has(str(id)) and (started or eligible.has(str(id)))): continue
		var stale: Node = remote_cars[id]
		remote_cars.erase(id)
		if is_instance_valid(stale): stale.queue_free()
	players = current_players.duplicate(true)
	info["players"] = players

func _update_results(state: Dictionary) -> void:
	var lines:=PackedStringArray(["★  CLASSIFICAÇÃO  ★", ""])
	results_text.add_theme_font_size_override("font_size", 16 if state.get("results", []).size() > 10 else 22)
	for result in state.get("results", []): lines.append("%dº  %s" % [int(result.get("position",0)),str(result.get("name",""))])
	var is_host: bool=state.get("owner","")==lobby.peer_id
	var waiting := state.get("tournament") is Dictionary and not bool(state.get("can_advance", false))
	return_button.disabled=not is_host or waiting
	if waiting: lines.append("\nAguardando os pilotos concluírem a corrida")
	if not is_host: lines.append("\nAguardando o anfitrião voltar ao lobby")
	results_text.text="\n".join(lines)

func _on_connection_lost() -> void:
	notice.text="CONEXÃO PERDIDA"
	session.car.start_rev_enabled = false
	for remote in remote_cars.values(): remote.set_wait_rev(0.0)
	results_text.text="Conexão perdida. Volte ao menu para tentar novamente."
	return_button.disabled=true; results_panel.show()

func _go_menu() -> void:
	lobby._disconnect(); lobby.queue_free(); GameSelection.online_lobby=null; GameSelection.return_to_online_lobby=false
	get_tree().paused=false; get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _exit_tree() -> void:
	if is_instance_valid(lobby) and lobby.remote_pose_received.is_connected(_on_pose): lobby.remote_pose_received.disconnect(_on_pose)
	if is_instance_valid(lobby) and lobby.room_updated.is_connected(_on_room_updated): lobby.room_updated.disconnect(_on_room_updated)
	if is_instance_valid(lobby) and lobby.connection_lost.is_connected(_on_connection_lost): lobby.connection_lost.disconnect(_on_connection_lost)
	if is_instance_valid(lobby) and lobby.race_go.is_connected(_on_race_go): lobby.race_go.disconnect(_on_race_go)
	if is_instance_valid(lobby) and lobby.has_signal("grid_race_started") and lobby.grid_race_started.is_connected(_on_grid_race_started): lobby.grid_race_started.disconnect(_on_grid_race_started)
	if is_instance_valid(lobby) and lobby.has_signal("remote_rev_received") and lobby.remote_rev_received.is_connected(_on_remote_rev): lobby.remote_rev_received.disconnect(_on_remote_rev)
