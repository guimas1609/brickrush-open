extends Node
var car: RacingCar
var rig: RacingCameras
var model: Node3D
var target_viewport: Viewport
var preset:=0 # 0 intense, 1 gentle, 2 off
var blur_taps:=13
var wet_blur_boost:=1.0
var edge_blend_only:=false
var strength:=0.0
var flow_time:=0.0
var rect: ColorRect
var material: ShaderMaterial
var effect_layer: CanvasLayer
var previous_view:=-1
var chase_fov_limit:=12.0
var cockpit_fov_limit:=8.0
var distant_fov_limit:=10.0
func configure_weather_blur(taps: int, boost: float) -> void:
	blur_taps=maxi(1,taps)
	wet_blur_boost=maxf(1.0,boost)
	edge_blend_only=true
	if material:
		material.set_shader_parameter("tap_count",blur_taps)
		material.set_shader_parameter("edge_blend_only",edge_blend_only)
		chase_fov_limit=6.0
		cockpit_fov_limit=3.0
		distant_fov_limit=4.0
func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	rig.arcade_speed_enabled=true
	car.repositioned.connect(reset)
	if DisplayServer.get_name()!="headless":
		effect_layer=CanvasLayer.new()
		effect_layer.layer=0
		target_viewport.add_child(effect_layer)
		rect=ColorRect.new()
		rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
		material=ShaderMaterial.new()
		material.shader=preload("res://assets/shaders/rio_speed_blur.gdshader")
		material.set_shader_parameter("tap_count",blur_taps)
		rect.material=material
		effect_layer.add_child(rect)
	reset()

func _exit_tree() -> void:
	if is_instance_valid(effect_layer): effect_layer.queue_free()
	if is_instance_valid(rig):
		rig.arcade_speed_enabled=false
		rig.arcade_chase_fov_delta=0.0
		rig.arcade_cockpit_fov_delta=0.0
		rig.arcade_distant_fov_delta=0.0
func reset() -> void:
	strength=0
	flow_time=0
	rig.arcade_chase_fov_delta=0
	rig.arcade_cockpit_fov_delta=0
	rig.arcade_distant_fov_delta=0
	if material: material.set_shader_parameter("strength",0)
	if rect: rect.hide()
func mirror_rect(glass: MeshInstance3D,camera: Camera3D) -> Vector4:
	var pose:=glass.get_global_transform_interpolated()
	if camera.is_position_behind(pose.origin): return Vector4(-2,-2,-2,-2)
	var low:=Vector2(INF,INF)
	var high:=Vector2(-INF,-INF)
	var viewport_size:=Vector2(target_viewport.get_visible_rect().size)
	for x: float in [-.125,.125]:
		for y: float in [-.065,.065]:
			var point:=camera.unproject_position(pose*Vector3(x,y,0))
			low=low.min(point-Vector2(4,4))
			high=high.max(point+Vector2(4,4))
	return Vector4(low.x/viewport_size.x,low.y/viewport_size.y,high.x/viewport_size.x,high.y/viewport_size.y)
func _process(delta: float) -> void:
	if get_tree().paused or preset==2 or not rig.motion_enabled:
		reset()
		return
	if previous_view!=rig.view_index:
		reset()
		previous_view=rig.view_index
	var kmh:=car.linear_velocity.length()*3.6
	var speed_target:=smoothstep(32,122,kmh)
	# A short extra response when the engine loads makes acceleration feel
	# immediate, while sustained top speed remains bounded and comfortable.
	var engine_push:=smoothstep(1.5,13.0,maxf(-car.local_acceleration.z,0.0))
	var target:=clampf(speed_target+engine_push*.16,0.0,1.0)*(1.0 if preset==0 else .38)
	strength=lerpf(strength,target,1-exp(-7*delta))
	flow_time=fmod(flow_time+delta,1000)
	rig.arcade_chase_fov_delta=strength*chase_fov_limit
	rig.arcade_cockpit_fov_delta=strength*cockpit_fov_limit
	rig.arcade_distant_fov_delta=strength*distant_fov_limit
	if material:
		material.set_shader_parameter("strength",strength*wet_blur_boost)
		material.set_shader_parameter("edge_blend_only",edge_blend_only)
		material.set_shader_parameter("flow_time",flow_time)
		material.set_shader_parameter("mirror_left",Vector4(-2,-2,-2,-2))
		material.set_shader_parameter("mirror_right",Vector4(-2,-2,-2,-2))
		if rig.cockpit_active and is_instance_valid(model) and model.has_node("FunctionalMirrors"):
			var mirrors=model.get_node("FunctionalMirrors")
			material.set_shader_parameter("mirror_left",mirror_rect(mirrors.glasses[0],rig.cockpit))
			material.set_shader_parameter("mirror_right",mirror_rect(mirrors.glasses[1],rig.cockpit))
		rect.visible=strength>.002
