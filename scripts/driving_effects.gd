extends Node3D

var car: RacingCar
var cameras: RacingCameras
var wetness: float = 0.95
var water: Array[CPUParticles3D] = []
var dust: Array[CPUParticles3D] = []
var smoke: Array[CPUParticles3D] = []
var speed_overlay: ColorRect
var flow_time: float = 0.0
var was_airborne := false
var landing_smoke := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	car.repositioned.connect(clear_trails)
	if DisplayServer.get_name()=="headless":
		return
	for i: int in range(4):
		water.append(_emitter(false))
		dust.append(_emitter(true))
		smoke.append(_smoke_emitter())
	var canvas := CanvasLayer.new()
	add_child(canvas)
	speed_overlay = ColorRect.new()
	speed_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	speed_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/shaders/speed_air.gdshader")
	speed_overlay.material = material
	canvas.add_child(speed_overlay)

func _emitter(loose: bool) -> CPUParticles3D:
	var emitter := CPUParticles3D.new()
	emitter.amount = 48 if loose else 70
	emitter.lifetime = 0.85 if loose else 0.65
	emitter.local_coords = false
	emitter.emitting = false
	emitter.explosiveness = 0.0
	emitter.spread = 28.0
	emitter.gravity = Vector3(0,-3.5,0)
	emitter.scale_amount_min = 0.035 if loose else 0.018
	emitter.scale_amount_max = 0.15 if loose else 0.11
	var fade := Gradient.new()
	fade.set_color(0,Color(1,1,1,0.40))
	fade.set_color(1,Color(1,1,1,0))
	emitter.color_ramp = fade
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.billboard_keep_scale = true
	material.vertex_color_use_as_albedo = true
	material.albedo_color = Color("a89372") if loose else Color("aebbc3")
	var radial := GradientTexture2D.new()
	radial.width = 32
	radial.height = 32
	radial.fill = GradientTexture2D.FILL_RADIAL
	radial.fill_from = Vector2(0.5,0.5)
	radial.fill_to = Vector2(1,0.5)
	radial.gradient = fade
	material.albedo_texture = radial
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = material
	emitter.mesh = quad
	emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(emitter)
	return emitter

func _smoke_emitter() -> CPUParticles3D:
	var emitter := CPUParticles3D.new()
	emitter.name = "TireSmoke"
	emitter.amount = 22
	emitter.lifetime = 0.65
	emitter.local_coords = false
	emitter.emitting = false
	emitter.explosiveness = 0.0
	emitter.spread = 34.0
	emitter.gravity = Vector3(0, 0.40, 0)
	emitter.scale_amount_min = 0.22
	emitter.scale_amount_max = 0.55
	var fade := Gradient.new()
	fade.set_color(0, Color(.84,.88,.90,.55))
	fade.set_color(1, Color(.90,.93,.95,0))
	emitter.color_ramp = fade
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.billboard_keep_scale = true
	material.vertex_color_use_as_albedo = true
	material.albedo_color = Color(.84,.88,.90,.65)
	var radial := GradientTexture2D.new()
	radial.width = 48
	radial.height = 48
	radial.fill = GradientTexture2D.FILL_RADIAL
	radial.fill_from = Vector2(.5,.5)
	radial.fill_to = Vector2(1,.5)
	radial.gradient = fade
	material.albedo_texture = radial
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = material
	emitter.mesh = quad
	emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(emitter)
	return emitter

func clear_trails() -> void:
	for emitter: CPUParticles3D in water+dust+smoke:
		emitter.emitting = false
		emitter.restart()
		emitter.emitting = false

func _process(delta: float) -> void:
	if water.is_empty():
		return
	var speed := car.linear_velocity.length()
	if car.grounded_wheels == 0 and speed > 4.0: was_airborne = true
	if was_airborne and car.grounded_wheels > 0:
		landing_smoke = 0.35
		was_airborne = false
	landing_smoke = maxf(0.0, landing_smoke - delta)
	flow_time += delta
	var strength := clampf((speed-2.0)/35.0,0,1)
	for i: int in range(4):
		var contact: Dictionary = car.wheel_contacts[i]
		var loose: bool = contact.get("loose",false)
		var skid: float = contact.get("skid",0.0)
		for emitter: CPUParticles3D in [water[i],dust[i],smoke[i]]:
			emitter.global_position = contact.get("position",car.global_position)+Vector3.UP*0.035
			emitter.direction = (-car.linear_velocity.normalized()+Vector3.UP*0.25).normalized()
			emitter.initial_velocity_min = 1.0+speed*0.05
			emitter.initial_velocity_max = 2.0+speed*0.16
			emitter.color = Color(1,1,1,strength)
		# Slight night-time sheen is not rain. Otherwise every tire emits a
		# continuous pale water cloud on the dry night profile (wetness .12).
		water[i].emitting = not contact.is_empty() and not loose and wetness>.18 and speed>2.0
		dust[i].emitting = not contact.is_empty() and loose and speed>2.0
		# Dry asphalt only: tire smoke is driven by real lateral/braking scrub.
		# Rain keeps its own water spray readable and never becomes grey smoke.
		# A brief accent for an actual hard drift, not a continuous cloud during
		# ordinary acceleration or braking.
		var smoke_strength := maxf(smoothstep(.22,.75,skid) * smoothstep(4.0,12.0,speed), 0.8 if landing_smoke > 0.0 else 0.0)
		smoke[i].initial_velocity_min = 0.7+speed*.035
		smoke[i].initial_velocity_max = 1.5+speed*.085
		smoke[i].color = Color(1,1,1,smoke_strength)
		# Only rear tires can make this short last-resort drift trace.
		smoke[i].emitting = not contact.is_empty() and not loose and wetness<.18 and smoke_strength>.08
	var material := speed_overlay.material as ShaderMaterial
	material.set_shader_parameter("strength",clampf((speed-12.0)/(55.5556-12.0),0,1))
	material.set_shader_parameter("motion_enabled",cameras.motion_enabled)
	material.set_shader_parameter("flow_time",flow_time)
