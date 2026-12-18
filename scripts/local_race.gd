extends Node
var duo: Node
var phase: String="intro"
var intro_time := 0.0
var finished: Array[int] = []
var intro_cameras: Array[Camera3D] = []
var lights: Array[MeshInstance3D] = []
var rank_labels: Array[Label] = []
var result_backdrops: Array[PanelContainer] = []
var countdown:=3.0
var target_laps:=3
var wins: Dictionary={}
var labels: Array[Label]=[]
var panels: Array[Control]=[]
var race_time:=0.0
var winner:=-1
var ranking_indices := {}
var unfair: Node3D
var score_path: String="user://local_victories.cfg"
func _ready() -> void:
	duo.race_controller=self
	_add_shared_track_record()
	target_laps=GameSelection.selected_laps
	process_mode=Node.PROCESS_MODE_PAUSABLE
	var config:=ConfigFile.new()
	if config.load(score_path)==OK: wins=config.get_value("ranking","wins",{})
	for i in range(2):
		var layer:=CanvasLayer.new(); layer.layer=8; duo.split_views[i].add_child(layer)
		var backdrop := PanelContainer.new(); backdrop.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); backdrop.offset_left=-245; backdrop.offset_right=245; backdrop.offset_top=65; layer.add_child(backdrop); result_backdrops.append(backdrop)
		var clear := StyleBoxFlat.new(); clear.bg_color=Color(0,0,0,0); backdrop.add_theme_stylebox_override("panel", clear)
		var box:=VBoxContainer.new(); backdrop.add_child(box)
		var label:=Label.new(); label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size",28); label.add_theme_color_override("font_shadow_color",Color.BLACK)
		label.add_theme_constant_override("shadow_offset_x",2); label.add_theme_constant_override("shadow_offset_y",2)
		box.add_child(label); labels.append(label)
		var rank_panel := PanelContainer.new(); rank_panel.position=Vector2(18, 15); var rank_style := StyleBoxFlat.new(); rank_style.bg_color=Color(0.025, 0.07, 0.13, 0.88); rank_style.set_corner_radius_all(8); rank_style.content_margin_left=10; rank_style.content_margin_right=10; rank_style.content_margin_top=5; rank_style.content_margin_bottom=5; rank_panel.add_theme_stylebox_override("panel",rank_style); layer.add_child(rank_panel)
		var rank := Label.new(); rank.add_theme_font_size_override("font_size",16); rank.add_theme_color_override("font_color",Color.WHITE); rank_panel.add_child(rank); rank_labels.append(rank)
		var intro := Camera3D.new(); intro.far=2000; duo.split_views[i].add_child(intro); intro_cameras.append(intro)
		var actions:=HBoxContainer.new(); actions.alignment=BoxContainer.ALIGNMENT_CENTER; box.add_child(actions); panels.append(actions)
		for text in ["Assistir","Menu"]:
			var button:=Button.new(); button.text=text; actions.add_child(button)
			if text=="Assistir": button.pressed.connect(func(): _watch_other(i))
			else: button.pressed.connect(func(): get_tree().reload_current_scene())
	_build_signal()
	begin()
	if GameSelection.selected_rules == "desleal":
		unfair = preload("res://scripts/unfair_race.gd").new(); unfair.session=duo.session; unfair.controller=self
		unfair.vehicles.append(duo.session.car); unfair.vehicles.append(duo.car); unfair.human_cars.append(duo.session.car); unfair.human_cars.append(duo.car); add_child(unfair)

func _add_shared_track_record() -> void:
	preload("res://scripts/track_record_strip.gd").attach(self, duo.session.track, 9)
func begin() -> void:
	phase="intro"; intro_time=0; countdown=3; race_time=0; winner=-1; finished.clear()
	for i in range(2):
		var rig: RacingCameras = duo.session.cameras if i == 0 else duo.cameras
		rig.car = duo.session.car if i == 0 else duo.car
		rig.process_mode = Node.PROCESS_MODE_DISABLED; intro_cameras[i].make_current()
	duo.session.lap=0; duo.lap=0; duo.session.lap_running=false; duo.running=false
	duo.session.expected_checkpoint=0; duo.expected=0
	duo.session.elapsed=0; duo.elapsed=0
	duo.last_safe_index=0; duo.session.last_safe_index=0
	for i in range(2):
		var car: RacingCar=duo.session.car if i==0 else duo.car
		car.start_rev_enabled = false
		var pose: Transform3D=duo.safe_transform(0,-1 if i==0 else 1)
		pose.origin.y -= 0.24
		car.reset_to(pose); car.global_transform=pose; car.reset_physics_interpolation()
		car.linear_velocity=Vector3.ZERO; car.freeze=true; car.collision_layer=2; car.collision_mask=3
		panels[i].hide()
	update_labels()
func _process(delta: float) -> void:
	if phase == "intro":
		intro_time += delta
		for i in range(2):
			var car: RacingCar = duo.session.car if (int(intro_time / 1.6) + i) % 2 == 0 else duo.car
			var target := car.global_position + Vector3.UP * 0.6
			intro_cameras[i].global_position = target + car.global_basis * Vector3(4.0, 2.2, -5.0 + sin(intro_time) * 0.6)
			intro_cameras[i].look_at(target, Vector3.UP)
		if intro_time >= 4.8:
			phase = "countdown"
			duo.session.car.start_rev_enabled = true; duo.car.start_rev_enabled = true
			for i in range(2):
				var vehicle: RacingCar = duo.session.car if i == 0 else duo.car
				var pose := vehicle.global_transform
				intro_cameras[i].global_position = pose * Vector3(0, 5.0, 15.0)
				intro_cameras[i].look_at(pose * Vector3(0, 5.0, -1.0), Vector3.UP)
				var rig: RacingCameras = duo.session.cameras if i == 0 else duo.cameras
				rig.process_mode = Node.PROCESS_MODE_PAUSABLE; rig.reset_feedback(); rig.set_view(1)
	elif phase == "countdown":
		countdown -= delta
		_update_signal(maxi(1, ceili(countdown)), false)
		if countdown <= 0:
			phase = "racing"
			duo.session.car.start_rev_enabled = false; duo.car.start_rev_enabled = false
			duo.session.car.freeze = false; duo.car.freeze = false
			duo.session.lap_running = true; duo.running = true
			duo.session.expected_checkpoint = 1; duo.expected = 1
			duo.session.elapsed = 0; duo.elapsed = 0; _update_signal(0, true)
	elif phase == "racing":
		race_time += delta
		if duo.session.lap >= target_laps and not finished.has(0): finish(0)
		if duo.lap >= target_laps and not finished.has(1): finish(1)
	update_labels()

func finish(player: int) -> void:
	if finished.has(player): return
	finished.append(player)
	if winner < 0:
		winner = player
		var player_name: String = duo.session.player_names[player]
		wins[player_name] = int(wins.get(player_name, 0)) + 1
		var config := ConfigFile.new(); config.set_value("ranking", "wins", wins); config.save(score_path)
	var car: RacingCar = duo.session.car if player == 0 else duo.car
	var rig: RacingCameras = duo.session.cameras if player == 0 else duo.cameras
	if player == 0: duo.session.lap_running = false
	else: duo.running = false
	var autopilot := PrototypeAI.new(); autopilot.car = car; autopilot.track = duo.session.track; autopilot.other = duo.car if player == 0 else duo.session.car; car.add_child(autopilot)
	rig.car = car; rig.reset_feedback(); rig.set_view(1)
	var result_style := StyleBoxFlat.new(); result_style.bg_color=Color(0.025,0.07,0.13,0.94); result_style.set_corner_radius_all(14); result_style.border_width_top=4; result_style.border_color=Color("ffba36"); result_style.content_margin_left=16; result_style.content_margin_right=16; result_style.content_margin_top=10; result_style.content_margin_bottom=10; result_backdrops[player].add_theme_stylebox_override("panel",result_style)
	panels[player].show()
	if finished.size() == 2: phase = "finished"

func _watch_other(player: int) -> void:
	var rig: RacingCameras = duo.session.cameras if player == 0 else duo.cameras
	rig.car = duo.car if player == 0 else duo.session.car
	rig.reset_feedback(); rig.set_view(1)
	panels[player].hide()
	result_backdrops[player].hide()

func update_labels() -> void:
	var names: Array = duo.session.player_names
	var first := 0
	if not finished.is_empty(): first = finished[0]
	elif duo.lap > duo.session.lap: first = 1
	elif duo.lap == duo.session.lap:
		var start: int = duo.session.track.nearest_index(duo.session.track.spawn_transform().origin)
		var count: int = duo.session.track.points.size()
		var a: int = posmod(_ranking_index(duo.session.car, start) - start, count)
		var b: int = posmod(_ranking_index(duo.car, start) - start, count)
		if duo.session.lap == 0 and duo.session.expected_checkpoint == 0 and a > count / 2: a -= count
		if duo.lap == 0 and duo.expected == 0 and b > count / 2: b -= count
		if b > a: first = 1
	for i in range(labels.size()):
		var title := ""
		if phase == "intro": title = "BRICK RUSH"
		elif phase == "countdown": title = str(maxi(1, ceili(countdown)))
		elif finished.has(i): title = ("VOCÊ É O MAIS DESLEAL!" if GameSelection.selected_rules == "desleal" else "VOCÊ VENCEU!") if winner == i else "VOCÊ TERMINOU EM 2º!"
		elif race_time < 0.8: title = "VAI!"
		if finished.has(i) and is_instance_valid(unfair): title += "\n" + unfair.rivalry_text()
		labels[i].text = title
		labels[i].add_theme_font_size_override("font_size", 17 if finished.has(i) and is_instance_valid(unfair) else 28)
		labels[i].add_theme_color_override("font_color", Color("ff5344") if phase == "countdown" and countdown > 2 else (Color("ffcd40") if phase in ["countdown", "intro"] or finished.has(i) else Color("61ef80")))
		rank_labels[i].text = "CLASSIFICAÇÃO\n1  %s\n2  %s" % [names[first], names[1-first]]

func _ranking_index(vehicle: RacingCar, start: int) -> int:
	var points: PackedVector3Array = duo.session.track.points
	var previous: int = int(ranking_indices.get(vehicle, start))
	var best := INF
	var result := previous
	for offset in range(-12, 13):
		var candidate := posmod(previous + offset, points.size())
		var distance := vehicle.global_position.distance_squared_to(points[candidate])
		if distance < best:
			best = distance
			result = candidate
	ranking_indices[vehicle] = result
	return result

func _build_signal() -> void:
	var root := Node3D.new(); root.name = "LocalStartSignal"; duo.session.add_child(root)
	root.global_transform = duo.session.track.road_transform(12)
	RacingGeometry.box(root, Vector3(6.2, 1.0, 0.7), Vector3(0, 9, 0), Color("17222d"))
	for i in range(3):
		lights.append(RacingGeometry.box(root, Vector3(1, 0.65, 0.15), Vector3((i - 1) * 1.6, 9, 0.43), Color("30343b")))

func _update_signal(number: int, go: bool) -> void:
	for i in lights.size():
		var material := lights[i].material_override as StandardMaterial3D
		var lit := go or i >= number - 1
		material.albedo_color = (Color("35ed69") if go else Color("fa3028")) if lit else Color("30343b")
		material.emission_enabled = lit; material.emission = material.albedo_color
