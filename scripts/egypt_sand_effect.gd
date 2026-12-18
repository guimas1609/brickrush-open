extends Node3D

# Keeps the visual sand trail alive after returning to asphalt.  It deliberately
# changes no physics values; the Egypt surface has the same grip as asphalt.
var car: RacingCar
var timers := [0.0,0.0,0.0,0.0]
var emitters: Array[CPUParticles3D] = []
var tire_dust: Array[StandardMaterial3D] = []

func _dust_mesh(size: float) -> QuadMesh:
	# Preserve particle scale in billboard mode; without this, every mote fills
	# an entire quad regardless of scale_amount_min/max.
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.billboard_keep_scale = true
	material.vertex_color_use_as_albedo = true
	material.albedo_color = Color("cda46f")
	var radial := GradientTexture2D.new()
	radial.width = 64
	radial.height = 64
	radial.fill = GradientTexture2D.FILL_RADIAL
	radial.fill_from = Vector2(.5, .5)
	radial.fill_to = Vector2(1, .5)
	var mask := Gradient.new()
	mask.offsets = PackedFloat32Array([0.0, .25, .65, 1.0])
	mask.colors = PackedColorArray([Color(1,1,1,.7), Color(1,1,1,.5), Color(1,1,1,.13), Color(1,1,1,0)])
	radial.gradient = mask
	material.albedo_texture = radial
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	quad.material = material
	return quad

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_PAUSABLE
	car.repositioned.connect(_clear_trails)
	for i in 4:
		emitters.append(_make_emitter())
		_make_tire_dirt(i)

func _make_emitter() -> CPUParticles3D:
	var e:=CPUParticles3D.new(); e.amount=112; e.lifetime=1.25; e.local_coords=false; e.emitting=false; e.spread=30; e.gravity=Vector3(0,-.38,0)
	e.scale_amount_min=.42; e.scale_amount_max=1.0
	var growth := Curve.new()
	growth.add_point(Vector2(0,.35)); growth.add_point(Vector2(.35,.8)); growth.add_point(Vector2(1,1.3))
	e.scale_amount_curve = growth
	var fade:=Gradient.new(); fade.set_color(0,Color(1,1,1,.72)); fade.set_color(1,Color(1,1,1,0)); e.color_ramp=fade
	e.mesh=_dust_mesh(1.0)
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(e); return e

func _make_tire_dirt(index: int) -> void:
	if not is_instance_valid(car) or index >= car.wheel_rotors.size():
		return
	var overlay := MeshInstance3D.new()
	overlay.name = "EgyptSandOnTire_%d" % index
	var ring := TorusMesh.new()
	ring.inner_radius = car.config.wheel_radius * .74
	ring.outer_radius = car.config.wheel_radius * 1.015
	ring.rings = 48
	ring.ring_segments = 16
	overlay.mesh = ring
	overlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	overlay.rotation.z = PI * .5
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color("c98a3d", 0.0)
	material.roughness = 1.0
	material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	overlay.material_override = material
	car.wheel_rotors[index].add_child(overlay)
	tire_dust.append(material)

func _clear_trails() -> void:
	timers.fill(0.0)
	for emitter: CPUParticles3D in emitters:
		emitter.emitting = false
		emitter.restart()
		emitter.emitting = false

func _process(delta: float) -> void:
	if not is_instance_valid(car): return
	var speed:=car.linear_velocity.length()
	for i in 4:
		var contact: Dictionary=car.wheel_contacts[i]
		if contact.get("loose",false): timers[i]=2.2
		else: timers[i]=maxf(0.0,timers[i]-delta)
		var e:=emitters[i]; e.global_position=contact.get("position",car.global_position)+Vector3.UP*.05
		e.direction=(-car.linear_velocity.normalized()+Vector3.UP*.28).normalized(); e.initial_velocity_min=1.5+speed*.04; e.initial_velocity_max=2.5+speed*.12
		e.color=Color(1,1,1,clampf(timers[i]/2.2,0,1) * smoothstep(2.0,12.0,speed))
		e.emitting=not contact.is_empty() and speed>2.0 and timers[i]>.03
		if i < tire_dust.size():
			var dust_amount := clampf(timers[i] / 2.2, 0.0, 1.0)
			tire_dust[i].albedo_color = Color("c98a3d", dust_amount * .30)
