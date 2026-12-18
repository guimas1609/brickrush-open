extends Node3D
var car: RacingCar
var smoke: Array[CPUParticles3D]=[]
var sparks: Array[CPUParticles3D]=[]
var last_throttle:=0.0
var burst:=0.0
var smoke_tail:=0.0
var pulse_count:=0
var idle_preview:=false
func _ready() -> void:
	var ancestor:=get_parent()
	while ancestor:
		if ancestor is RacingCar:
			car=ancestor
			car.gear_changed.connect(_gear_changed)
			car.repositioned.connect(reset_effects)
			break
		ancestor=ancestor.get_parent()
	for side: float in [-1.0,1.0]:
		smoke.append(_emitter(false,side))
		sparks.append(_emitter(true,side))
func _emitter(spark: bool,side: float) -> CPUParticles3D:
	var emitter:=CPUParticles3D.new()
	emitter.name=("Sparks" if spark else "Smoke")+("Left" if side<0 else "Right")
	emitter.position=Vector3(side*.29,.40,2.80)
	emitter.amount=14 if spark else 20
	emitter.lifetime=.23 if spark else .65
	emitter.emitting=false
	emitter.local_coords=false
	emitter.direction=Vector3(0,.10,1)
	emitter.spread=14 if spark else 21
	emitter.gravity=Vector3(0,-3,0) if spark else Vector3(0,.30,0)
	emitter.initial_velocity_min=2.2 if spark else .6
	emitter.initial_velocity_max=4.0 if spark else 1.4
	emitter.scale_amount_min=.65
	emitter.scale_amount_max=1.2
	var material:=StandardMaterial3D.new()
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	material.no_depth_test=false
	var quad:=QuadMesh.new()
	quad.size=Vector2(.012,.055) if spark else Vector2(.16,.16)
	if spark:
		material.albedo_color=Color(1,.53,.08)
		material.emission_enabled=true
		material.emission=Color(1,.28,.025)
		material.emission_energy_multiplier=2.2
	else:
		var gradient:=Gradient.new()
		gradient.colors=PackedColorArray([Color(.30,.32,.34,.28),Color(.30,.32,.34,0)])
		var texture:=GradientTexture2D.new()
		texture.gradient=gradient
		texture.fill=GradientTexture2D.FILL_RADIAL
		texture.fill_from=Vector2(.5,.5)
		texture.fill_to=Vector2(1,.5)
		material.albedo_texture=texture
	quad.material=material
	emitter.mesh=quad
	emitter.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(emitter)
	return emitter
func _gear_changed(previous: int,current: int) -> void:
	if previous>current and current>0: trigger_burst()
func trigger_burst() -> void:
	burst=.14
	smoke_tail=.5
	pulse_count+=1
func reset_effects() -> void:
	burst=0
	smoke_tail=0
	last_throttle=0
	for emitter in smoke+sparks: emitter.emitting=false
func _physics_process(delta: float) -> void:
	var throttle:=0.0
	var accelerating:=false
	if is_instance_valid(car):
		throttle=car.driver.throttle
		accelerating=car.delivered_throttle>.25 and car.local_acceleration.z<-.25
		if throttle-last_throttle>.18 and not car.reversing: trigger_burst()
	elif idle_preview:
		throttle=.7
		accelerating=true
	last_throttle=throttle
	burst=maxf(0,burst-delta)
	smoke_tail=maxf(0,smoke_tail-delta)
	for emitter in smoke: emitter.emitting=accelerating or smoke_tail>0
	for emitter in sparks: emitter.emitting=burst>0
