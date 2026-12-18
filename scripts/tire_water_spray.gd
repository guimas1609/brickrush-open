extends Node3D

const DROP_COUNT := 38
const MIST_COUNT := 22
const SPLASH_COUNT := 54
const MAX_PARTICLES := DROP_COUNT * 4 + MIST_COUNT * 2 + SPLASH_COUNT * 2
var car: RacingCar
var enabled: bool = true
@export_range(0.0, 1.0) var wetness: float = 0.95
@export_range(0.25, 1.0) var quality_scale: float = 1.0
var shared_asphalt_mask := false
var shared_puddle_image: Image
var shared_puddle_bounds := Rect2()
var drops: Array[GPUParticles3D] = []
var mist: Array[GPUParticles3D] = []
var splash: Array[GPUParticles3D] = []
var strength: PackedFloat32Array = PackedFloat32Array([0, 0, 0, 0])
var puddle: PackedFloat32Array = PackedFloat32Array([0, 0, 0, 0])
var moisture := FastNoiseLite.new()
var puddles := FastNoiseLite.new()
var breakup: NoiseTexture2D
var material_drops: ShaderMaterial
var material_mist: ShaderMaterial
var material_splash: ShaderMaterial

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	moisture.seed = 21773
	moisture.frequency = 0.10
	moisture.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	puddles.seed = 46801
	puddles.frequency = 0.055
	puddles.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	breakup = NoiseTexture2D.new()
	var noise := FastNoiseLite.new()
	noise.seed = 8123
	noise.frequency = 0.035
	breakup.noise = noise
	breakup.width = 128
	breakup.height = 128
	breakup.seamless = true
	breakup.generate_mipmaps = true
	material_drops = ShaderMaterial.new()
	material_drops.shader = preload("res://assets/shaders/tire_spray.gdshader")
	material_drops.set_shader_parameter("breakup", breakup)
	material_drops.set_shader_parameter("opacity_scale", .18)
	material_mist = material_drops.duplicate()
	material_mist.set_shader_parameter("mist", true)
	material_mist.set_shader_parameter("opacity_scale", .06)
	material_splash = material_drops.duplicate()
	material_splash.set_shader_parameter("opacity_scale", .15)
	for i: int in range(4):
		drops.append(make_emitter(false, i))
	for i: int in range(2):
		mist.append(make_emitter(true, i + 2))
		splash.append(make_splash(i + 2))
	car.repositioned.connect(clear_trails)

func make_emitter(haze: bool, wheel: int) -> GPUParticles3D:
	var emitter := GPUParticles3D.new()
	emitter.name = ("Mist" if haze else "Drops") + str(wheel)
	emitter.amount = MIST_COUNT if haze else DROP_COUNT
	emitter.lifetime = 0.34 if haze else (0.34 if shared_asphalt_mask and wheel >= 2 else 0.46)
	emitter.local_coords = false
	emitter.emitting = false
	emitter.fixed_fps = 30
	emitter.interpolate = true
	emitter.draw_order = GPUParticles3D.DRAW_ORDER_VIEW_DEPTH
	emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	emitter.visibility_aabb = AABB(Vector3(-50, -3, -50), Vector3(100, 9, 100))
	emitter.visibility_range_end = 85.0
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(0.10, 0.02, 0.08)
	process.spread = 11.0 if haze else 24.0
	process.gravity = Vector3(0, -1.35 if haze else -5.6, 0)
	process.initial_velocity_min = 0.8
	process.initial_velocity_max = 2.0
	process.scale_min = 0.55 if haze else 0.75
	process.scale_max = 0.95 if haze else (1.55 if shared_asphalt_mask and wheel>=2 else 1.30)
	process.lifetime_randomness = 0.30
	process.anim_offset_max = 1.0
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.06, 0.45, 1.0])
	fade.colors = PackedColorArray([Color(1,1,1,0.15), Color.WHITE, Color(1,1,1,0.65), Color(1,1,1,0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	process.color_ramp = ramp
	if haze:
		var curve := Curve.new()
		curve.add_point(Vector2(0, 0.55))
		curve.add_point(Vector2(0.5, 0.85))
		curve.add_point(Vector2(1, 1.0))
		var scale_curve := CurveTexture.new()
		scale_curve.curve = curve
		process.scale_curve = scale_curve
	emitter.process_material = process
	var quad := QuadMesh.new()
	quad.size = Vector2(0.14, 0.035) if haze else (Vector2(0.012, 0.055) if shared_asphalt_mask and wheel>=2 else Vector2(0.008, 0.030))
	quad.material = material_mist if haze else material_drops
	emitter.draw_pass_1 = quad
	add_child(emitter)
	return emitter

func make_splash(wheel: int) -> GPUParticles3D:
	var emitter := make_emitter(false,wheel)
	emitter.name = "PuddleSplash"+str(wheel)
	emitter.amount = SPLASH_COUNT
	emitter.lifetime = .58
	var process := emitter.process_material as ParticleProcessMaterial
	process.emission_box_extents = Vector3(.16,.025,.11)
	process.spread = 26.0
	process.gravity = Vector3(0,-8.5,0)
	process.scale_min = .44
	process.scale_max = .76
	var quad := QuadMesh.new()
	quad.size = Vector2(.007,.032)
	quad.material = material_splash
	emitter.draw_pass_1 = quad
	return emitter

func contact_strength(contact: Dictionary, speed: float) -> float:
	if not enabled or wetness <= 0.05 or contact.is_empty() or contact.get("loose", false):
		return 0.0
	# Water appears only where the visual road has accumulated water. The broad
	# film remains visible in the material, but does not create a constant cloud.
	var depth := puddle_strength(contact)
	var edge := smoothstep(.055,.24,depth)
	return smoothstep(2.5,25.0,speed)*edge*lerpf(.16,1.0,depth)

func puddle_strength(contact: Dictionary) -> float:
	if not enabled or wetness<=.05 or contact.is_empty() or contact.get("loose",false): return 0.0
	var point: Vector3=contact.get("position",Vector3.ZERO)
	if shared_asphalt_mask:
		if not str(contact.get("surface_path", "")).ends_with("asphalt.tres"): return 0.0
		if not is_instance_valid(shared_puddle_image) or shared_puddle_bounds.size.x<=0.0 or shared_puddle_bounds.size.y<=0.0: return 0.0
		var pooling := _sample_shared_puddle(Vector2(point.x,point.z))
		return smoothstep(.49,.68,pooling)*clampf(wetness,0,1)
	# Broad patches with a second mask break the wet surface into dry lanes,
	# shallow sheets and deeper pools. It remains cosmetic and deterministic.
	var broad := smoothstep(.20,.60,puddles.get_noise_2d(point.x,point.z))
	var breakup_value := smoothstep(-.35,.32,moisture.get_noise_2d(point.x+41.0,point.z-19.0))
	return broad*breakup_value*clampf(wetness,0,1)

func configure_shared_asphalt_mask(image: Image, bounds: Rect2) -> void:
	shared_asphalt_mask=true
	shared_puddle_image=image
	shared_puddle_bounds=bounds
	for i in range(4):
		drops[i].lifetime=.34 if i>=2 else .46
		if i>=2:
			var streak:=drops[i].draw_pass_1 as QuadMesh
			streak.size=Vector2(.012,.055)
			(drops[i].process_material as ParticleProcessMaterial).scale_max=1.55
	for i in range(splash.size()): splash[i].lifetime=.38

func _sample_shared_puddle(point: Vector2) -> float:
	var uv:=Vector2((point.x-shared_puddle_bounds.position.x)/shared_puddle_bounds.size.x,(point.y-shared_puddle_bounds.position.y)/shared_puddle_bounds.size.y)
	uv=uv.clamp(Vector2.ZERO,Vector2.ONE)
	var size:=Vector2(shared_puddle_image.get_width(),shared_puddle_image.get_height())
	var at:=(uv*size-Vector2(.5,.5)).clamp(Vector2.ZERO,size-Vector2.ONE)
	var x0:=clampi(floori(at.x),0,shared_puddle_image.get_width()-1)
	var y0:=clampi(floori(at.y),0,shared_puddle_image.get_height()-1)
	var x1:=mini(x0+1,shared_puddle_image.get_width()-1)
	var y1:=mini(y0+1,shared_puddle_image.get_height()-1)
	var blend:=Vector2(clampf(at.x-floorf(at.x),0,1),clampf(at.y-floorf(at.y),0,1))
	var a:=lerpf(shared_puddle_image.get_pixel(x0,y0).r,shared_puddle_image.get_pixel(x1,y0).r,blend.x)
	var b:=lerpf(shared_puddle_image.get_pixel(x0,y1).r,shared_puddle_image.get_pixel(x1,y1).r,blend.x)
	return lerpf(a,b,blend.y)

func _process(delta: float) -> void:
	var velocity := car.linear_velocity.slide(Vector3.UP)
	var speed := velocity.length()
	var backward := -velocity.normalized() if speed > 0.05 else car.global_basis.z
	for i: int in range(4):
		var contact: Dictionary = car.wheel_contacts[i]
		var target := contact_strength(contact, speed)
		puddle[i] = puddle_strength(contact)
		# Loss of contact/loose surface stops new emission immediately. Existing
		# particles finish their short lifetime rather than teleporting away.
		var wake_boost := 1.0 + puddle[i]*.45*smoothstep(8.0,24.0,speed) if shared_asphalt_mask and i>=2 else 1.0
		strength[i] = lerpf(strength[i], clampf(target*wake_boost,0.0,1.0), 1.0 - exp(-8.0 * delta)) if target > 0 else 0.0
		var position_at_contact: Vector3 = contact.get("position", car.global_position)
		var side := car.global_basis.x * (-1.0 if i % 2 == 0 else 1.0)
		var emitter := drops[i]
		emitter.global_position = position_at_contact + Vector3.UP * 0.035
		var process := emitter.process_material as ParticleProcessMaterial
		process.direction = (backward*.86+Vector3.UP*.34+side*.14).normalized()
		process.initial_velocity_min = 2.0 + speed * 0.075
		process.initial_velocity_max = 4.4 + minf(speed,56.0)*(.19 if shared_asphalt_mask and i>=2 else .145)
		if strength[i] > 0.0:
			process.color = Color(1, 1, 1, strength[i])
			emitter.amount_ratio = maxf(0.05, strength[i] * quality_scale)
		emitter.emitting = strength[i] > 0.025
		if i >= 2:
			var plume := mist[i - 2]
			plume.global_position = position_at_contact + backward*.10+Vector3.UP*.09
			var plume_process := plume.process_material as ParticleProcessMaterial
			plume_process.direction = (backward+side*.12+Vector3.UP*.12).normalized()
			plume_process.initial_velocity_min = 1.0
			plume_process.initial_velocity_max = 1.8+minf(speed,56.0)*.045
			if strength[i] > 0.0:
				plume_process.color = Color(1, 1, 1, strength[i])
				plume.amount_ratio = maxf(0.05, strength[i] * quality_scale)
			plume.emitting = puddle[i]>.52 and strength[i]>.20 and speed>10.0
			var heavy:=splash[i-2]
			heavy.global_position=position_at_contact+backward*.06+Vector3.UP*.045
			var heavy_process:=heavy.process_material as ParticleProcessMaterial
			heavy_process.direction=(backward*.80+Vector3.UP*.48+side*.24).normalized()
			heavy_process.initial_velocity_min=2.2+speed*.060
			heavy_process.initial_velocity_max=4.2+minf(speed,56.0)*(.16 if shared_asphalt_mask else .115)
			if puddle[i]>.01:
				heavy_process.color=Color(1,1,1,puddle[i]*strength[i])
				heavy.amount_ratio=maxf(.04,puddle[i]*strength[i]*quality_scale)
			heavy.emitting=puddle[i]>.38 and strength[i]>.12 and speed>7.0

func set_enabled(value: bool) -> void:
	enabled = value
	if not enabled:
		clear_trails()
	for emitter: GPUParticles3D in drops + mist + splash:
		emitter.visible = enabled

func clear_trails() -> void:
	strength.fill(0.0)
	puddle.fill(0.0)
	for emitter: GPUParticles3D in drops + mist + splash:
		emitter.emitting = false
		emitter.restart()
		emitter.emitting = false
