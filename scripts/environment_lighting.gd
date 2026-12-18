extends Node3D

const SCENERY_LAYER: int = 1 << 9
var car: RacingCar
var track: RacingTrack
var look: EnvironmentLook
var lamps: Array[SpotLight3D] = []
var desired: Array[SpotLight3D] = []
var elapsed: float = 1.0
var vehicles: Array[RacingCar] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	if vehicles.is_empty():
		vehicles.append(car)
	_build_lamps()
	_build_horizon()
	_mark_scenery(track)
	_mark_scenery(self)
	for child: Node in get_parent().get_children():
		if child is Node3D and child != car and not child is RacingCameras:
			_mark_scenery(child)
	_build_probes()
	car.repositioned.connect(_reset_shadows)

func _build_lamps() -> void:
	var emissive := StandardMaterial3D.new()
	emissive.albedo_color = Color("fff0d7")
	emissive.emission_enabled = true
	emissive.emission = Color("ffd49a")
	emissive.emission_energy_multiplier = 3.2
	for i: int in range(0,track.points.size(),10):
		var tangent := (track.points[(i+1)%track.points.size()]-track.points[i]).normalized()
		for side: float in [-1.0,1.0]:
			var at := track.points[i]+tangent.cross(Vector3.UP)*13*side
			RacingGeometry.box(self,Vector3(0.10,6.2,0.10),at+Vector3.UP*3.1,Color("414a50"))
			var target := track.points[i]+tangent*4.0
			var fixture := RacingGeometry.box(self,Vector3(0.64,0.10,0.32),at+Vector3.UP*6.0,Color.WHITE)
			fixture.material_override = emissive
			var light := SpotLight3D.new()
			light.position = at+Vector3.UP*5.9
			add_child(light)
			light.look_at(target)
			light.light_color = Color("ffce91")
			light.light_energy = look.lamp_energy
			light.spot_range = look.lamp_range
			light.spot_angle = 58.0
			light.spot_attenuation = 1.3
			light.spot_angle_attenuation = 0.7
			light.light_size = 0.24
			light.shadow_bias = 0.025
			light.shadow_normal_bias = 0.28
			light.shadow_opacity = 0.0
			lamps.append(light)

func _build_horizon() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in range(128):
		var a := float(i)/128.0
		var b := float(i+1)/128.0
		for corner: Vector2 in [Vector2(a,1),Vector2(b,1),Vector2(b,0),Vector2(a,1),Vector2(b,0),Vector2(a,0)]:
			var angle := corner.x*TAU
			tool.set_uv(corner)
			tool.set_normal(Vector3(-sin(angle),0,-cos(angle)))
			tool.add_vertex(Vector3(sin(angle)*look.panorama_radius,(1.0-corner.y)*look.panorama_height-12.0,cos(angle)*look.panorama_radius))
	var horizon := MeshInstance3D.new()
	horizon.name = "ForestHorizon"
	horizon.mesh = tool.commit()
	horizon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/shaders/forest_horizon.gdshader")
	material.set_shader_parameter("panorama",preload("res://assets/textures/forest_panorama.png"))
	var image: Texture2D = preload("res://assets/textures/forest_panorama.png")
	var aspect := float(image.get_width())/float(image.get_height())
	material.set_shader_parameter("repeats",roundf(TAU*look.panorama_radius/look.panorama_height/aspect))
	horizon.material_override = material
	add_child(horizon)

func _mark_scenery(node: Node) -> void:
	if node is VisualInstance3D:
		node.layers |= SCENERY_LAYER
	for child: Node in node.get_children():
		_mark_scenery(child)

func _build_probes() -> void:
	# Only scenery layer is captured: the car and the cockpit cannot bake ghosts.
	for i: int in range(6):
		var index := int(float(i)*track.points.size()/6.0)
		var probe := ReflectionProbe.new()
		probe.name = "TrackReflection%d" % i
		probe.position = track.points[index]+Vector3.UP*3.0
		probe.size = Vector3(110,24,110)
		probe.origin_offset = Vector3(0,1,0)
		probe.box_projection = true
		probe.max_distance = 145
		probe.cull_mask = SCENERY_LAYER
		probe.update_mode = ReflectionProbe.UPDATE_ONCE
		add_child(probe)

func _reset_shadows() -> void:
	if vehicles.size()>1:
		elapsed = 1.0
		return
	for light: SpotLight3D in lamps:
		light.shadow_enabled = false
		light.shadow_opacity = 0
	desired.clear()
	elapsed = 1.0

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed>=0.25:
		elapsed = 0
		var sorted: Array[SpotLight3D] = lamps.duplicate()
		sorted.sort_custom(func(a: SpotLight3D,b: SpotLight3D) -> bool: return _shadow_score(a)<_shadow_score(b))
		var previous_desired: Array[SpotLight3D] = desired.duplicate()
		desired.clear()
		for light: SpotLight3D in sorted:
			var limit := look.shadow_distance+(4.0 if light in previous_desired else 0.0)
			if desired.size()<look.shadow_lamps and _nearest_distance(light)<limit:
				desired.append(light)
	var active := 0
	for light: SpotLight3D in lamps:
		if light.shadow_enabled:
			if light not in desired:
				light.shadow_opacity = move_toward(light.shadow_opacity,0,delta/0.35)
				if light.shadow_opacity<=0:
					light.shadow_enabled = false
			else:
				light.shadow_opacity = move_toward(light.shadow_opacity,1,delta/0.35)
			if light.shadow_enabled:
				active += 1
	for light: SpotLight3D in desired:
		if not light.shadow_enabled and active<look.shadow_lamps:
			light.shadow_enabled = true
			light.shadow_opacity = 0.0
			active += 1

func _nearest_distance(light: SpotLight3D) -> float:
	var distance := INF
	for vehicle: RacingCar in vehicles:
		if is_instance_valid(vehicle):
			distance = minf(distance,light.global_position.distance_to(vehicle.global_position))
	return distance

func _shadow_score(light: SpotLight3D) -> float:
	var score := light.global_position.distance_to(car.global_position)*0.8
	for vehicle: RacingCar in vehicles:
		if is_instance_valid(vehicle) and vehicle!=car:
			score = minf(score,light.global_position.distance_to(vehicle.global_position)*1.15)
	return score-(5.0 if light in desired else 0.0)
