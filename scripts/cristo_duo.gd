extends Node
var session: Node3D
var second_identity: PrototypeIdentity
var car: RacingCar
var assembly: PrototypeAssembly
var cameras: RacingCameras
var split_views: Array[SubViewport]=[]
var labels: Array[Label]=[]
var pause_label: Label
var display_windows: Array[Window]=[]
var output_controls: Array[Node]=[]
var race_controller: Node
var last_safe_index:=0
var recovery_cooldown:=0.0
var recovery_count:=0
var lap:=0
var elapsed:=0.0
var best:=INF
var expected:=0
var running:=false
var off_track:=0.0
var rain: GPUParticles3D
var spray: Node3D

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	car=preload("res://scenes/f1_car.tscn").instantiate()
	car.name="RioPlayer2"
	car.geometry_length_scale=second_identity.length_scale
	car.build_default_visuals=false
	car.process_mode=Node.PROCESS_MODE_PAUSABLE
	car.transform=safe_transform(0,1)
	session.add_child(car)
	car.driver.action_prefix="p2_"
	car.collision_mask=3
	session.car.collision_mask=3
	session.car.reset_to(safe_transform(0,-1))
	assembly=PrototypeAssembly.new()
	assembly.car=car
	assembly.identity=second_identity
	car.add_child(assembly)
	if assembly.model.has_method("set_surface_wetness"):
		assembly.model.set_surface_wetness(session.weather_profiles[session.weather_index].wetness)
	cameras=RacingCameras.new()
	cameras.car=car
	cameras.camera_action="p2_camera"
	cameras.process_mode=Node.PROCESS_MODE_PAUSABLE
	session.add_child(cameras)
	assembly.configure_camera(cameras)
	cameras.set_view(1)
	for camera: Camera3D in [cameras.cockpit,cameras.chase,cameras.distant]: camera.far=2000
	# The unqualified gate signal also fires for J2; route it by vehicle instead.
	session.track.checkpoint_crossed.disconnect(session._on_checkpoint)
	session.track.checkpoint_crossed_by.connect(_checkpoint)
	session.hud.get_parent().hide()
	_build_split()
	var sound:=preload("res://scripts/engine_sound.gd").new()
	sound.car=car
	sound.process_mode=Node.PROCESS_MODE_PAUSABLE
	session.add_child(sound)
	sound.add_v12_profile()
	sound.set_rain_ambience_enabled(false)
	var weather_controller: Variant=session.get("weather_controller")
	if weather_controller and is_instance_valid(weather_controller.rain):
		weather_controller.rain.amount=600 if session.selected_map >= 2 else 800
		rain=weather_controller.rain.duplicate()
		session.add_child(rain)
		spray=preload("res://scripts/tire_water_spray.gd").new()
		spray.car=car
		spray.wetness=session.weather_profiles[session.weather_index].wetness
		spray.quality_scale=.30 if session.selected_map >= 2 else .5
		session.add_child(spray)
	DisplayServer.window_set_title("Brick Rush — "+session.assembly.identity.prototype_name+" / "+second_identity.prototype_name+" — dois jogadores")

func safe_transform(index: int,side: float) -> Transform3D:
	var pose: Transform3D=session.track.call("road_transform",index)
	pose.origin+=pose.basis.x*side*2.3
	return pose

func _build_split() -> void:
	var canvas:=CanvasLayer.new()
	canvas.layer=3
	add_child(canvas)
	var full:=Control.new()
	full.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	full.mouse_filter=Control.MOUSE_FILTER_IGNORE
	canvas.add_child(full)
	for i in range(2):
		var host: Node=full
		if session.separate_monitors:
			var window: Window=get_window() if i==0 else Window.new()
			if i==1:
				get_window().gui_embed_subwindows=false
				window.title="J2 — "+session.player_names[1]
				add_child(window)
				window.close_requested.connect(func(): get_tree().quit())
			window.current_screen=mini(session.monitor_ids[i],DisplayServer.get_screen_count()-1)
			window.size=Vector2i(1280,720)
			window.position=DisplayServer.screen_get_position(window.current_screen)+Vector2i(30,30)
			window.show(); window.mode=Window.MODE_MAXIMIZED
			display_windows.append(window)
			if i==1: host=window
		output_controls.append(host)
		var container:=SubViewportContainer.new()
		container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		container.anchor_top=0.0 if session.separate_monitors else i*.5
		container.anchor_bottom=1.0 if session.separate_monitors else (i+1)*.5
		container.stretch=true
		container.mouse_filter=Control.MOUSE_FILTER_PASS
		host.add_child(container)
		var viewport:=SubViewport.new()
		viewport.world_3d=session.get_viewport().world_3d
		viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		GameSelection.apply_graphics(viewport, false, session._use_lightweight_rendering())
		container.add_child(viewport)
		split_views.append(viewport)
		var rig: RacingCameras=session.cameras if i==0 else cameras
		rig.use_viewport(viewport)
		var map_layer:=CanvasLayer.new()
		map_layer.layer=2
		viewport.add_child(map_layer)
		var minimap:=preload("res://scripts/track_minimap.gd").new()
		minimap.track=session.track
		minimap.player=session.car if i==0 else car
		var rival_list: Array[RacingCar] = []
		rival_list.append(car if i==0 else session.car)
		minimap.opponents=rival_list
		minimap.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		minimap.offset_left=-162; minimap.offset_right=-12; minimap.offset_top=14; minimap.offset_bottom=142
		minimap.size=Vector2(150,128)
		map_layer.add_child(minimap)
		var label:=Label.new()
		label.anchor_top=0.0 if session.separate_monitors else i*.5
		label.offset_left=18
		label.offset_top=288
		label.add_theme_font_size_override("font_size",17)
		label.add_theme_color_override("font_shadow_color",Color.BLACK)
		label.add_theme_constant_override("shadow_offset_x",2)
		label.add_theme_constant_override("shadow_offset_y",2)
		host.add_child(label)
		labels.append(label)
	var divider:=ColorRect.new()
	divider.anchor_top=.5
	divider.anchor_bottom=.5
	divider.anchor_right=1
	divider.offset_top=-2
	divider.offset_bottom=2
	divider.color=Color("e5c779")
	divider.visible=not session.separate_monitors
	full.add_child(divider)
	pause_label=Label.new()
	pause_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	pause_label.offset_left=-350
	pause_label.offset_right=350
	pause_label.offset_top=-72
	pause_label.offset_bottom=72
	pause_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	pause_label.text=""
	full.add_child(pause_label)

func _process(delta: float) -> void:
	assembly.cockpit_visible=cameras.cockpit_active
	pause_label.visible=get_tree().paused
	labels[0].text="J1 · %s · %03d km/h · Volta %d · %.1f s" % [session.assembly.identity.prototype_name,int(session.car.linear_velocity.length()*3.6),session.lap,session.elapsed] + " · CARRO %d/%d" % [session.car.durability, session.car.MAX_DURABILITY]
	labels[1].text="J2 · %s · %03d km/h · Volta %d · %.1f s" % [second_identity.prototype_name,int(car.linear_velocity.length()*3.6),lap,elapsed] + " · CARRO %d/%d" % [car.durability, car.MAX_DURABILITY]
	
	if is_instance_valid(rain): rain.position=car.position+Vector3(0,7,0)
	if get_tree().paused: return
	recovery_cooldown=maxf(0,recovery_cooldown-delta)
	if running: elapsed+=delta
	if Input.is_action_just_pressed("p2_reset") or car.position.y<session.track.points[last_safe_index].y-8:
		reset_second()
	var index: int=session.track.nearest_index(car.position)
	var scenic := false
	if session.selected_map < 2:
		var approach: int=session.track.index_at_distance(session.track.distances[session.track.spiral_entry]-220)
		scenic=index>=approach and index<=session.track.spiral_exit+60
	cameras.chase_offset=cameras.chase_offset.lerp(Vector3(0,2.1,6.1) if scenic else Vector3(0,1.65,5.8),1-exp(-2*delta))
	cameras.chase_target=cameras.chase_target.lerp(Vector3(0,1.15,-1.2) if scenic else Vector3(0,-.05,-.40),1-exp(-2*delta))

func _physics_process(delta: float) -> void:
	if get_tree().paused: return
	var index: int=session.track.nearest_index(car.position)
	var frame: Transform3D=session.track.road_transform(index)
	var road_side: Vector3 = frame.basis.x if session.selected_map >= 2 else session.track.road_sides[index]
	var lateral: float=absf((car.position-session.track.points[index]).dot(road_side))
	if recovery_cooldown<=0 and car.grounded_wheels>=2 and lateral<6 and car.global_basis.y.dot(frame.basis.y)>.75 and session.track.is_on_circuit(car.position): last_safe_index=index
	if running:
		off_track=0 if session.track.is_on_circuit(car.position) else off_track+delta
		if off_track>.25:
			running=false
			expected=0

func reset_second() -> void:
	if recovery_cooldown>0: return
	var index: int=session.track.index_at_distance(session.track.distances[last_safe_index]-6) if last_safe_index>6 else 0
	car.reset_to(safe_transform(index,1))
	cameras.reset_feedback()
	last_safe_index=index
	recovery_cooldown=1
	recovery_count+=1
	running=false
	expected=0
	elapsed=0
	off_track=0

func _checkpoint(vehicle: RacingCar,index: int,forward: bool) -> void:
	if is_instance_valid(race_controller):
		if race_controller.phase!="racing": return
		if race_controller.finished.has(0 if vehicle == session.car else 1): return
		var next_gate: int=session.expected_checkpoint if vehicle==session.car else expected
		if index==0 and next_gate==1 and race_controller.race_time<2: return
	if vehicle==session.car:
		session._on_checkpoint(index,forward)
		return
	if vehicle!=car: return
	if not forward or index!=expected:
		running=false
		expected=0
		if not forward or index!=0: return
	if index==0:
		if running:
			lap+=1
			best=minf(best,elapsed)
		running=true
		elapsed=0
	expected=(index+1)%5


