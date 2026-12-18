class_name AiGrid
extends Node

# A lightweight nine-car field. Each bot owns the same driving controller used
# by the existing opponent prototype, while its visual identity cycles through
# the LEGO roster until dedicated team liveries are introduced.
var session: Node3D
var roster: Array[PrototypeIdentity] = []
var cars: Array[RacingCar] = []
var phase := "intro"
var intro_time := 0.0
var finish_order: Array[RacingCar] = []
var ranking: Label
var ranking_rows: Array[Label] = []
var ranking_panels: Array[PanelContainer] = []
var intro_camera: Camera3D
var start_lights: Array[MeshInstance3D] = []
var watching_finished := false
var spectating_other := false
var result_panel: PanelContainer
var result_title: Label
var final_ranking: VBoxContainer
var final_rows: Array[Label] = []
var final_panels: Array[PanelContainer] = []
var rivalry_label: Label
var unfair: Node3D
var watch_button: Button
var spectate_panel: PanelContainer
var display_message := ""
var result_time := 0.0
var race_elapsed := 0.0
var rank_refresh := 0.0
var last_track_progress := {}
var ranking_indices := {}
var initial_view := 1
var countdown := 3.0
var target_laps := 3
var board: Label
var actions: HBoxContainer
var team_names: Array[String] = []
var spectator := false
var watched_car := 0
var grid_start_index := 0
var grid_slots: Array[int] = []
var checkpoint_route_offsets: Array[int] = []
var checkpoint_route_start: int = 0
const TEAM_COLORS := ["d9362d", "2563c9", "16835d", "d78d18", "7b4fc8", "d04e93", "16a3ad", "e6e0d4", "3d4650"]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	target_laps = GameSelection.selected_laps
	spectator = GameSelection.selected_mode == "spectator"
	grid_start_index = session.track.nearest_index(session.car.global_position)
	_build_checkpoint_route_offsets()
	for slot in range(10): grid_slots.append(slot)
	grid_slots.shuffle()
	for slot in range(9):
		_spawn(slot)
	session.car.transform = _grid_transform(grid_slots[9])
	session.car.reset_physics_interpolation()
	session.car.freeze = true
	for bot: RacingCar in cars:
		bot.freeze = true
		for child in bot.get_children():
			if child is PrototypeAI: child.set_physics_process(false)
	if spectator:
		_add_spectator_driver()
	_wire_field_awareness()
	if session.track.checkpoint_crossed.is_connected(session._on_checkpoint): session.track.checkpoint_crossed.disconnect(session._on_checkpoint)
	session.track.checkpoint_crossed_by.connect(_player_checkpoint)
	_build_board()
	_update_board()
	_build_start_signal()
	_start_intro()
	if GameSelection.selected_rules == "desleal":
		unfair = preload("res://scripts/unfair_race.gd").new(); unfair.session = session; unfair.controller = self
		unfair.vehicles.append(session.car); unfair.vehicles.append_array(cars); unfair.human_cars.append(session.car); add_child(unfair)
	var minimap := session.find_child("TrackMinimap", true, false)
	if minimap:
		minimap.opponents = cars

func _build_board() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	board = Label.new()
	board.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	board.offset_left = -210; board.offset_right = 210
	board.offset_top = 26; board.offset_bottom = 128
	board.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	board.add_theme_font_size_override("font_size", 20)
	board.add_theme_color_override("font_shadow_color", Color.BLACK)
	board.add_theme_constant_override("shadow_offset_x", 2)
	board.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(board)
	board.add_theme_font_size_override("font_size", 44)
	var table := VBoxContainer.new(); table.position = Vector2(20, 22); table.add_theme_constant_override("separation", 3); layer.add_child(table)
	var heading := PanelContainer.new(); var heading_style := StyleBoxFlat.new(); heading_style.bg_color = Color("112534"); heading_style.set_corner_radius_all(8); heading_style.border_width_top = 3; heading_style.border_color = Color("34c3e7"); heading_style.content_margin_left = 10; heading_style.content_margin_right = 10; heading_style.content_margin_top = 5; heading_style.content_margin_bottom = 4; heading.add_theme_stylebox_override("panel", heading_style); table.add_child(heading)
	ranking = Label.new(); ranking.text = "CLASSIFICAÇÃO"; ranking.custom_minimum_size = Vector2(205, 20); ranking.add_theme_font_size_override("font_size", 14); ranking.add_theme_color_override("font_color", Color("79d5ff"))
	heading.add_child(ranking)
	for i in range(cars.size() + 1):
		var row := PanelContainer.new(); row.custom_minimum_size = Vector2(225, 27)
		var style := StyleBoxFlat.new(); style.bg_color = Color(0.025, 0.07, 0.13, 0.90); style.set_corner_radius_all(6); style.content_margin_left = 10; style.content_margin_right = 7
		row.add_theme_stylebox_override("panel", style); table.add_child(row); ranking_panels.append(row)
		var label := Label.new(); label.add_theme_font_size_override("font_size", 15); row.add_child(label); ranking_rows.append(label)
	var minimap := session.find_child("TrackMinimap", true, false)
	if minimap: minimap.position = Vector2(20, 460)
	var sector_label := session.find_child("RaceSectorLabel", true, false)
	if sector_label: sector_label.position = Vector2(260, 220)
	result_panel = PanelContainer.new(); result_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	result_panel.offset_left = -245; result_panel.offset_right = 245; result_panel.offset_top = 46; result_panel.offset_bottom = 200
	var result_style := StyleBoxFlat.new(); result_style.bg_color = Color(0.025, 0.07, 0.13, 0.94); result_style.set_corner_radius_all(16); result_style.border_width_top = 4; result_style.border_color = Color("ffba36"); result_style.content_margin_left = 18; result_style.content_margin_right = 18; result_style.content_margin_top = 12; result_style.content_margin_bottom = 12
	result_panel.add_theme_stylebox_override("panel", result_style); layer.add_child(result_panel)
	var result_box := VBoxContainer.new(); result_box.add_theme_constant_override("separation", 8); result_panel.add_child(result_box)
	var kicker := Label.new(); kicker.text = "CORRIDA CONCLUÍDA"; kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; kicker.add_theme_font_size_override("font_size", 14); kicker.add_theme_color_override("font_color", Color("a9c7d8")); result_box.add_child(kicker)
	result_title = Label.new(); result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; result_title.add_theme_font_size_override("font_size", 30); result_title.add_theme_color_override("font_color", Color("ffca4d")); result_box.add_child(result_title)
	var standings_title := Label.new(); standings_title.text = "CLASSIFICAÇÃO DA CORRIDA"; standings_title.add_theme_font_size_override("font_size", 13); standings_title.add_theme_color_override("font_color", Color("79d5ff")); result_box.add_child(standings_title)
	final_ranking = VBoxContainer.new(); final_ranking.add_theme_constant_override("separation", 3); result_box.add_child(final_ranking)
	for i in range(cars.size() + 1):
		var row := PanelContainer.new(); row.custom_minimum_size.y = 26
		var row_style := StyleBoxFlat.new(); row_style.bg_color = Color("142c40"); row_style.set_corner_radius_all(6); row_style.content_margin_left = 12; row_style.content_margin_right = 12; row.add_theme_stylebox_override("panel", row_style); final_ranking.add_child(row); final_panels.append(row)
		var label := Label.new(); label.add_theme_font_size_override("font_size", 15); row.add_child(label); final_rows.append(label)
	rivalry_label = Label.new(); rivalry_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; rivalry_label.add_theme_font_size_override("font_size", 13); rivalry_label.add_theme_color_override("font_color", Color("b9d8e4")); result_box.add_child(rivalry_label)
	actions = HBoxContainer.new(); actions.alignment = BoxContainer.ALIGNMENT_CENTER; actions.add_theme_constant_override("separation", 10); result_box.add_child(actions)
	watch_button = Button.new(); watch_button.text = "ASSISTIR"; watch_button.custom_minimum_size = Vector2(150, 42); watch_button.pressed.connect(func(): spectating_other = true; result_panel.hide(); spectate_panel.show(); _watch_next_unfinished()); actions.add_child(watch_button)
	var menu := Button.new(); menu.text = "MENU"; menu.custom_minimum_size = Vector2(150, 42); menu.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main_menu.tscn")); actions.add_child(menu)
	for button in [watch_button, menu]:
		var button_style := StyleBoxFlat.new(); button_style.bg_color = Color("214b6d") if button == watch_button else Color("f7ad2c"); button_style.set_corner_radius_all(10); button.add_theme_stylebox_override("normal", button_style)
		var hover_style := button_style.duplicate(); hover_style.bg_color = Color("ffcf55"); button.add_theme_stylebox_override("hover", hover_style)
		button.add_theme_color_override("font_color", Color.WHITE if button == watch_button else Color("172a47"))
	result_panel.hide()
	spectate_panel = PanelContainer.new(); spectate_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	spectate_panel.offset_left = -280; spectate_panel.offset_right = 280; spectate_panel.offset_top = -85; spectate_panel.offset_bottom = -20
	var spectate_style := StyleBoxFlat.new(); spectate_style.bg_color = Color(0.025, 0.07, 0.13, 0.94); spectate_style.set_corner_radius_all(14); spectate_style.content_margin_left = 12; spectate_style.content_margin_right = 12; spectate_style.content_margin_top = 8; spectate_style.content_margin_bottom = 8
	spectate_panel.add_theme_stylebox_override("panel", spectate_style); layer.add_child(spectate_panel)
	var spectate_actions := HBoxContainer.new(); spectate_actions.alignment = BoxContainer.ALIGNMENT_CENTER; spectate_actions.add_theme_constant_override("separation", 8); spectate_panel.add_child(spectate_actions)
	var next := Button.new(); next.text = "PRÓXIMO  [TAB / RB]"; next.pressed.connect(func(): watched_car += 1; _watch_next_unfinished()); spectate_actions.add_child(next)
	var back := Button.new(); back.text = "RESULTADO  [BACKSPACE / Y]"; back.pressed.connect(_return_to_result); spectate_actions.add_child(back)
	var exit := Button.new(); exit.text = "MENU"; exit.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main_menu.tscn")); spectate_actions.add_child(exit)
	spectate_panel.hide()

func _return_to_result() -> void:
	spectating_other = false
	spectate_panel.hide()
	result_panel.show()
	session.cameras.car = session.car; session.cameras.reset_feedback(); session.cameras.set_view(1)

func _process(delta: float) -> void:
	if get_tree().paused: return
	if phase == "intro":
		intro_time += delta
		var subject: RacingCar = session.car
		var target := subject.global_position + Vector3.UP * 0.6
		var offset := subject.global_basis * Vector3(4.8, 2.3, -5.5 + sin(intro_time * 0.7) * 1.2)
		intro_camera.global_position = intro_camera.global_position.lerp(target + offset, clampf(delta * 3.0, 0.0, 1.0))
		intro_camera.look_at(target, Vector3.UP)
		board.text = "BRICK RUSH"; board.add_theme_color_override("font_color", Color("ffca40"))
		if intro_time >= 4.8:
			phase = "countdown"
			session.car.start_rev_enabled = true
			for bot: RacingCar in cars: bot.visible = true
			var pose: Transform3D = session.car.global_transform
			intro_camera.global_position = pose * Vector3(0, 5.0, 15.0)
			intro_camera.look_at(pose * Vector3(0, 5.0, -1.0), Vector3.UP)
			session.cameras.process_mode = Node.PROCESS_MODE_PAUSABLE
			session.cameras.reset_feedback(); session.cameras.set_view(initial_view)
	elif phase == "countdown":
		countdown -= delta
		var number := maxi(1, ceili(countdown))
		board.text = str(number); board.add_theme_color_override("font_color", Color("ff5338") if number == 3 else (Color("ffbf32") if number == 2 else Color("f5ec71")))
		_update_start_signal(number, false)
		if countdown <= 0.0:
			phase = "racing"
			session.car.start_rev_enabled = false
			session.car.freeze = false
			for bot: RacingCar in cars:
				bot.freeze = false
				for child in bot.get_children():
					if child is PrototypeAI: child.set_physics_process(true)
			# Cars behind the start line must cross it before beginning their lap.
			var player_behind_line := grid_slots[9] >= 2
			session.lap_running = not player_behind_line
			session.expected_checkpoint = 0 if player_behind_line else 1
			_update_start_signal(0, true); board.text = "VAI!"; board.add_theme_color_override("font_color", Color("5bea81"))
			result_time = 1.0
	elif phase == "racing":
		race_elapsed += delta
		for bot: RacingCar in cars:
			if _bot_laps(bot) >= target_laps: _record_finish(bot)
		if session.lap >= target_laps and not finish_order.has(session.car):
			_record_finish(session.car)
			watching_finished = true
			var autopilot := PrototypeAI.new(); autopilot.car = session.car; autopilot.track = session.track; autopilot.other = cars[0]; session.car.add_child(autopilot); _wire_field_awareness()
			session.cameras.car = session.car; session.cameras.reset_feedback(); session.cameras.set_view(1)
			display_message = ("VOCÊ É O MAIS DESLEAL!" if GameSelection.selected_rules == "desleal" else "VOCÊ VENCEU!") if finish_order.find(session.car) == 0 else "VOCÊ TERMINOU EM %dº!" % (finish_order.find(session.car) + 1)
			result_title.text = display_message
			if is_instance_valid(unfair): rivalry_label.text = unfair.rivalry_text()
			result_panel.show()
		if spectating_other and is_instance_valid(session.cameras.car) and finish_order.has(session.cameras.car): _watch_next_unfinished()
		if watching_finished and is_instance_valid(unfair): rivalry_label.text = unfair.rivalry_text()
		if watching_finished: watch_button.disabled = finish_order.size() >= cars.size() + 1
		result_time = maxf(0.0, result_time - delta)
		board.text = "TAB: TROCAR PILOTO" if spectating_other else ("VAI!" if not watching_finished and result_time > 0.0 else "")
		board.add_theme_font_size_override("font_size", 20 if watching_finished and result_time <= 0.0 else 44)
		board.add_theme_color_override("font_color", Color("ffca40") if watching_finished else Color("5bea81"))
		rank_refresh -= delta
		if rank_refresh <= 0.0:
			rank_refresh = 0.15; _update_board()

func _player_checkpoint(vehicle: RacingCar, index: int, forward: bool) -> void:
	if vehicle != session.car or phase != "racing" or watching_finished: return
	if index == 0 and session.expected_checkpoint == 1 and race_elapsed < 2.0: return
	session._on_checkpoint(index, forward)

func _record_finish(vehicle: RacingCar) -> void:
	if not finish_order.has(vehicle): finish_order.append(vehicle)

func _update_board() -> void:
	var field := _sorted_field()
	if is_instance_valid(final_ranking) and watching_finished:
		for i in field.size():
			var vehicle: RacingCar = field[i]
			var name := "VOCÊ" if vehicle == session.car else team_names[cars.find(vehicle)]
			final_rows[i].text = "%02d     %s%s" % [i + 1, name, "     ✓" if finish_order.has(vehicle) else "     · em corrida"]
			var row_style := final_panels[i].get_theme_stylebox("panel") as StyleBoxFlat
			row_style.bg_color = Color("f7ad2c") if vehicle == session.car else Color("142c40")
			final_rows[i].add_theme_color_override("font_color", Color("172a47") if vehicle == session.car else Color.WHITE)
	ranking.text = "CLASSIFICAÇÃO   %d / %d" % [mini(session.lap + 1, target_laps), target_laps]
	for i in field.size():
		var vehicle: RacingCar = field[i]
		var pilot := "VOCÊ" if vehicle == session.car else team_names[cars.find(vehicle)]
		ranking_rows[i].text = "%02d    %s%s" % [i + 1, pilot, "   ✓" if finish_order.has(vehicle) else ""]
		var style := ranking_panels[i].get_theme_stylebox("panel") as StyleBoxFlat
		style.bg_color = Color("ed9f2e") if vehicle == session.car else Color(0.025, 0.07, 0.13, 0.86)
		ranking_rows[i].add_theme_color_override("font_color", Color("132337") if vehicle == session.car else Color.WHITE)
	session.car.set_meta("race_position", field.find(session.car) + 1)

func _sorted_field() -> Array[RacingCar]:
	var field: Array[RacingCar] = [session.car]
	field.append_array(cars)
	var positions := {}
	for vehicle in field: positions[vehicle] = _progress(vehicle)
	field.sort_custom(func(a: RacingCar, b: RacingCar) -> bool:
		var ai := finish_order.find(a); var bi := finish_order.find(b)
		if ai >= 0 or bi >= 0: return ai >= 0 and (bi < 0 or ai < bi)
		return positions[a] > positions[b])
	return field

func _progress(vehicle: RacingCar) -> float:
	var lap_count: int = session.lap if vehicle == session.car else _bot_laps(vehicle)
	var start: int = grid_start_index
	var count: int = session.track.points.size()
	var previous: int = int(ranking_indices.get(vehicle, grid_start_index))
	var position := previous
	var best := INF
	# Follow the current stretch through crossovers and stacked road sections.
	for offset in range(-36, 37):
		var candidate := posmod(previous + offset, count)
		var distance: float = vehicle.global_position.distance_squared_to(session.track.points[candidate])
		if distance < best:
			best = distance
			position = candidate
	# Recover a vehicle that has been moved far from its local search window,
	# while restricting the recovered index to its current checkpoint sector.
	if best > 30.0 * 30.0:
		position = _nearest_in_expected_sector(vehicle)
		best = vehicle.global_position.distance_squared_to(session.track.points[position])
	ranking_indices[vehicle] = position
	var relative := posmod(position - start, session.track.points.size())
	if lap_count == 0 and relative > session.track.points.size() / 2:
		if vehicle == session.car and session.expected_checkpoint == 0:
			relative -= session.track.points.size()
		for child: Node in vehicle.get_children():
			if child is PrototypeAI and child.expected_checkpoint == 0: relative -= session.track.points.size()
	var value := float(lap_count * count + relative)
	# The nearest point can cross the start-line seam just before the lap
	# checkpoint fires (or oscillate across it). Keep the continuous equivalent
	# closest to the previously observed progress until the checkpoint catches up.
	if last_track_progress.has(vehicle):
		var last := float(last_track_progress[vehicle])
		if absf(value - last) > float(count) * 0.5:
			value += roundf((last - value) / float(count)) * float(count)
	last_track_progress[vehicle] = value
	return value

func _build_checkpoint_route_offsets() -> void:
	checkpoint_route_offsets.resize(5)
	var root: Node = session.track.get_node_or_null("Generated")
	var start_gate: Node3D
	for gate in (root.get_children() if root else []):
		if gate is Area3D and int(gate.get_meta("index", -1)) == 0: start_gate = gate; break
	if not start_gate:
		checkpoint_route_start = grid_start_index
		for i in 5: checkpoint_route_offsets[i] = int(round(float(i) * session.track.points.size() / 5.0))
		return
	var start: int = session.track.nearest_index(start_gate.global_position)
	checkpoint_route_start = start
	for gate in root.get_children():
		if gate is Area3D and gate.has_meta("index"):
			var index := int(gate.get_meta("index"))
			checkpoint_route_offsets[index] = posmod(session.track.nearest_index(gate.global_position) - start, session.track.points.size())

func _nearest_in_expected_sector(vehicle: RacingCar) -> int:
	var count: int = session.track.points.size()
	var start := checkpoint_route_start
	var expected: int = session.expected_checkpoint
	if vehicle != session.car:
		for child in vehicle.get_children():
			if child is PrototypeAI: expected = child.expected_checkpoint; break
	var previous_checkpoint := posmod(expected - 1, 5)
	var from_offset := checkpoint_route_offsets[previous_checkpoint]
	var to_offset := checkpoint_route_offsets[expected]
	if to_offset < from_offset: to_offset += count
	var best := INF
	var nearest := posmod(start + from_offset, count)
	for offset in range(from_offset, to_offset + 1):
		var candidate := posmod(start + offset, count)
		var distance: float = vehicle.global_position.distance_squared_to(session.track.points[candidate])
		if distance < best: best = distance; nearest = candidate
	return nearest

func _bot_laps(vehicle: RacingCar) -> int:
	for child: Node in vehicle.get_children():
		if child is PrototypeAI: return child.completed_circuits
	return 0

func _start_intro() -> void:
	initial_view = session.cameras.view_index
	session.cameras.process_mode = Node.PROCESS_MODE_DISABLED
	intro_camera = Camera3D.new(); intro_camera.far = 7500; session.add_child(intro_camera)
	var subject: RacingCar = session.car
	for bot: RacingCar in cars: bot.visible = false
	intro_camera.global_position = subject.global_position + subject.global_basis * Vector3(4.8, 2.9, -5.5)
	intro_camera.look_at(subject.global_position + Vector3.UP * 0.6, Vector3.UP); intro_camera.make_current()

func _build_start_signal() -> void:
	var signal_root := Node3D.new(); signal_root.name = "RaceStartSignal"; session.add_child(signal_root)
	var start: int = session.track.nearest_index(session.track.spawn_transform().origin)
	signal_root.global_transform = session.track.road_transform(start)
	RacingGeometry.box(signal_root, Vector3(6.2, 1.0, 0.7), Vector3(0, 9.0, 0), Color("17222d"))
	for i in range(3):
		var lamp := RacingGeometry.box(signal_root, Vector3(1.0, 0.65, 0.15), Vector3((i - 1) * 1.6, 9.0, 0.43), Color("30343b"))
		start_lights.append(lamp)

func _update_start_signal(number: int, go: bool) -> void:
	for i in start_lights.size():
		var material := start_lights[i].material_override as StandardMaterial3D
		var lit := go or i >= number - 1
		material.albedo_color = (Color("35ed69") if go else Color("fa3028")) if lit else Color("30343b")
		material.emission_enabled = lit; material.emission = material.albedo_color; material.emission_energy_multiplier = 1.5

func _watch_next_unfinished() -> void:
	var candidates: Array[RacingCar] = []
	for bot: RacingCar in _sorted_field():
		if bot != session.car and not finish_order.has(bot): candidates.append(bot)
	if candidates.is_empty():
		_return_to_result(); return
	watched_car = posmod(watched_car, candidates.size())
	session.cameras.car = candidates[watched_car]; session.cameras.reset_feedback(); session.cameras.set_view(1)

func _spawn(slot: int) -> void:
	var identity := _team_identity(slot)
	team_names.append(identity.prototype_name)
	var bot := preload("res://scenes/f1_car.tscn").instantiate() as RacingCar
	bot.name = "AI_%02d" % (slot + 1)
	bot.set_meta("ai_grid", true)
	bot.build_default_visuals = false
	bot.geometry_length_scale = identity.length_scale
	bot.process_mode = Node.PROCESS_MODE_PAUSABLE
	bot.transform = _grid_transform(grid_slots[slot])
	session.add_child(bot)
	bot.collision_mask = 3
	var assembly := PrototypeAssembly.new()
	assembly.car = bot
	assembly.identity = identity
	bot.add_child(assembly)
	var ai_cockpit := assembly.model.get_node_or_null("HumanCockpit")
	if ai_cockpit: ai_cockpit.visible = false
	assembly.configure_online_bot_visuals()
	var number := assembly.model.get_node_or_null("Exterior/LegoRaceNumber") as Label3D
	if number: number.text = "%02d" % (slot + 2)
	var driver := PrototypeAI.new()
	driver.car = bot
	driver.track = session.track
	driver.other = session.car
	driver.passing_side = -1.0 if slot % 2 == 0 else 1.0
	bot.add_child(driver)
	cars.append(bot)

func _team_identity(slot: int) -> PrototypeIdentity:
	# All AI entries use the same LEGO chassis family, but each receives an
	# independent resource palette. This avoids shared-material recoloring.
	var identity := roster[3].duplicate(true) as PrototypeIdentity
	identity.primary = Color(TEAM_COLORS[slot])
	identity.accent = Color("f3f0df") if slot % 2 == 0 else Color("20252c")
	identity.pilot_suit = identity.primary.darkened(.18)
	identity.pilot_helmet = identity.accent
	identity.prototype_name = "EQUIPE %02d" % (slot + 2)
	return identity

func _grid_transform(slot: int) -> Transform3D:
	var point_count: int = session.track.points.size()
	# Build from the player's actual spawn point. Rio happens to start near index
	# zero, but Egypt starts at index 16; using an absolute negative index there
	# scattered the grid around a different part of the circuit.
	var start_index: int = grid_start_index
	# Five physical 8.5 m rows behind the player. Point density differs between
	# circuits, so index offsets are not a reliable measure of grid spacing.
	var row: int = int(slot / 2)
	var index := start_index
	var covered := 0.0
	var is_saturn: bool = session.track.get_script().resource_path.ends_with("saturn_track.gd")
	var wanted := float(row) * (12.0 if is_saturn else 8.5)
	while covered < wanted:
		var previous: int = posmod(index - 1, point_count)
		covered += session.track.points[index].distance_to(session.track.points[previous])
		index = previous
	var pose: Transform3D = session.track.call("road_transform", index)
	var side := -1.0 if slot % 2 == 0 else 1.0
	pose.origin += pose.basis.x * side * (3.0 if is_saturn else 2.45) - Vector3.UP * 0.20
	return pose

func _add_spectator_driver() -> void:
	var driver := PrototypeAI.new()
	driver.car = session.car
	driver.track = session.track
	driver.passing_side = 1.0
	session.car.add_child(driver)
	session.car.set_meta("ai_grid", true)
	# A high chase view gives a clear read of each LEGO car and its racing line.
	session.cameras.chase_offset = Vector3(0, 10.5, 3.6)
	session.cameras.chase_target = Vector3(0, 0.25, -1.15)
	session.cameras.chase_base_fov = 58.0
	_set_watched_car(0)

func _wire_field_awareness() -> void:
	var field: Array[RacingCar] = [session.car]
	field.append_array(cars)
	for vehicle: RacingCar in field:
		for child: Node in vehicle.get_children():
			if child is PrototypeAI:
				child.rivals = field

func _unhandled_input(event: InputEvent) -> void:
	if not (spectator or watching_finished): return
	var next := false
	var back := false
	if event is InputEventKey and event.pressed and not event.echo:
		next = event.keycode == KEY_TAB
		back = event.keycode == KEY_BACKSPACE
	elif event is InputEventJoypadButton and event.pressed:
		next = event.button_index == JOY_BUTTON_RIGHT_SHOULDER
		back = event.button_index == JOY_BUTTON_Y
	if back and spectating_other:
		_return_to_result(); get_viewport().set_input_as_handled()
	elif next:
		watched_car += 1
		if watching_finished:
			spectating_other = true; result_panel.hide(); spectate_panel.show(); _watch_next_unfinished()
		else: _set_watched_car(watched_car)
		get_viewport().set_input_as_handled()

func _set_watched_car(index: int) -> void:
	var field := _sorted_field()
	if field.is_empty():
		return
	watched_car = posmod(index, field.size())
	var watched: RacingCar = field[watched_car]
	session.cameras.car = watched
	session.cameras.reset_feedback()
	session.cameras.set_view(1)

func _watched_name() -> String:
	var field := _sorted_field()
	if field.is_empty():
		return "--"
	var watched: RacingCar = field[posmod(watched_car, field.size())]
	return "VOCE" if watched == session.car else team_names[cars.find(watched)]

