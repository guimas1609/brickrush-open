extends Node3D

# Scenery is separate from the approved road and its physics. Lights are fixed
# in the world; only nearby sources enter the clustered-light renderer.
var lights: Array[Light3D]=[]
var subject: Node3D
var tick := 0.0
var night := false
var rock_batch: MultiMeshInstance3D
var prop_clearance := INF
var palms: Array[Node3D]=[]
var wind_time := 0.0

func setup(track: RacingTrack, vehicle: Node3D, is_night: bool) -> void:
	name="EgyptScenery"
	process_mode=Node.PROCESS_MODE_PAUSABLE
	subject=vehicle; night=is_night
	for palm: Node3D in track.find_children("Palm_*","Node3D",true,false):
		if not palm.is_queued_for_deletion(): palms.append(palm)
	preload("res://scripts/egypt_atmosphere.gd").distant_landscape(self,night)
	var stone := StandardMaterial3D.new()
	stone.albedo_color=Color("a08465"); stone.roughness=1.0
	var rock := SphereMesh.new()
	rock.radial_segments=7; rock.rings=3; rock.material=stone
	var poses: Array[Transform3D]=[]
	var rng := RandomNumberGenerator.new(); rng.seed=23816
	# Low limestone outcrops by the sphinx, broken columns among the pyramids,
	# and scattered boulders on the outer loop; leave the bridge approaches open.
	var centers := [Vector3(108,0,-118),Vector3(-70,0,-57),Vector3(-328,0,64)]
	for zone in centers.size():
		for i in 18:
			var p: Vector3=centers[zone]+Vector3(rng.randf_range(-23,23),0,rng.randf_range(-20,20))
			var distance := INF
			for road_point: Vector3 in track.points: distance=minf(distance,p.distance_to(road_point))
			if distance<23.0: continue
			var clear := true
			for monument: Dictionary in EgyptLayout.monuments():
				if Vector2(p.x,p.z).distance_to(monument.at)<float(monument.radius)+8: clear=false
			if not clear: continue
			prop_clearance=minf(prop_clearance,distance-6.5-4.0)
			var size := Vector3(rng.randf_range(2,4),rng.randf_range(.8,2.8),rng.randf_range(1.5,3.8))
			p.y=size.y*.30-.1
			poses.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(size),p))
	rock_batch=MultiMeshInstance3D.new(); rock_batch.name="LimestoneOutcrops"
	rock_batch.multimesh=MultiMesh.new(); rock_batch.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	rock_batch.multimesh.mesh=rock; rock_batch.multimesh.instance_count=poses.size()
	for i in poses.size(): rock_batch.multimesh.set_instance_transform(i,poses[i])
	add_child(rock_batch)
	_ruins(stone)
	_shoulder_stones(track)
	_build_brick_section(track)
	# Each district shares the same palette but is placed independently so
	# distant sections can be culled without loading a single giant mesh.
	for fraction: float in [.11, .22, .52, .62, .84, .94]:
		_build_brick_section(track, int(track.points.size() * fraction))
	_oasis()
	if not night: _drifting_sand()
	if not night: return
	var bronze := StandardMaterial3D.new(); bronze.albedo_color=Color("4a3929"); bronze.roughness=.8
	var glow := StandardMaterial3D.new(); glow.albedo_color=Color("ffc477")
	glow.emission_enabled=true; glow.emission=Color("ffb45b"); glow.emission_energy_multiplier=3.0
	var poles: Array[Transform3D]=[]
	var bulbs: Array[Transform3D]=[]
	for i in range(0,track.points.size(),12):
		if absi(i-int(track.points.size()*.72))<10: continue
		var frame: Transform3D=track.road_transform(i)
		var p := frame*Vector3(9.8,0,0)
		p.y=0
		poles.append(Transform3D(Basis.IDENTITY, p+Vector3.UP*3.0))
		bulbs.append(Transform3D(Basis.IDENTITY,p+Vector3.UP*6.1))
		var light := OmniLight3D.new()
		light.name="CircuitLamp_%03d"%i
		light.position=p+Vector3.UP*5.8; light.light_color=Color("ffd19a")
		light.light_energy=5.0; light.omni_range=32.0; light.omni_attenuation=1.25
		light.light_specular=.35; light.shadow_enabled=false
		add_child(light); lights.append(light)
	var pole := CylinderMesh.new(); pole.top_radius=.10; pole.bottom_radius=.16; pole.height=6.0; pole.radial_segments=8; pole.material=bronze
	_batch("CircuitLampPosts",pole,poles)
	var bulb := SphereMesh.new(); bulb.radius=.27; bulb.height=.54; bulb.radial_segments=8; bulb.rings=4; bulb.material=glow
	_batch("CircuitLampLanterns",bulb,bulbs)
	# Architectural wash lights reveal the sandstone faces and the fans.
	for monument in EgyptLayout.monuments():
		var center := Vector3(monument.at.x,0,monument.at.y)
		var radius := float(monument.radius)+8.0
		for angle in [0.0,2.1,4.2]:
			var p := center+Vector3(cos(angle)*radius,2,sin(angle)*radius)
			_spot("MonumentFloodlight",p,center+Vector3.UP*30,Color("ffc08a"),18.0,160.0,48.0)
	var bridge := get_tree().get_first_node_in_group("egypt_stone_bridge") as Node3D
	for side in [-1.0,1.0]:
		_spot("BridgeWash",bridge.to_global(Vector3(side*13,3,8)),bridge.to_global(Vector3(0,7,0)),Color("ffd5a0"),12,40,65)
	for stand: Node3D in track.find_children("DesertGrandstand_*","Node3D",true,false):
		_spot("GrandstandWash",stand.to_global(Vector3(0,9,-6)),stand.to_global(Vector3(0,2,3)),Color("ffe1b5"),7,38,70)
	for crowd: Node3D in track.find_children("PyramidSpectators_*","Node3D",true,false):
		_spot("PyramidCrowdWash",crowd.to_global(Vector3(0,6,-3)),crowd.to_global(Vector3(0,1,0)),Color("ffdaa5"),4,23,65)
	var gate_frame: Transform3D=track.road_transform(16)
	for side in [-1.0,1.0]:
		_spot("StartingGateWash",gate_frame*Vector3(side*11,1,7),gate_frame*Vector3(side*6,7,0),Color("ffd09b"),8,25,58)
	_update_lights()

func _batch(label: String, mesh: Mesh, poses: Array[Transform3D]) -> void:
	var batch := MultiMeshInstance3D.new(); batch.name=label
	batch.multimesh=MultiMesh.new(); batch.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	batch.multimesh.mesh=mesh; batch.multimesh.instance_count=poses.size()
	for i in poses.size(): batch.multimesh.set_instance_transform(i,poses[i])
	add_child(batch)

# A compact, non-colliding scenic district beside the sphinx approach. The
# same meshes are instanced by color; the roadway and physics remain intact.
func _build_brick_section(track: RacingTrack, center_override: int = -1) -> void:
	var section := Node3D.new(); section.name = "BrickSphinxDistrict" if center_override < 0 else "BrickDistrict_%03d" % center_override; add_child(section)
	var colors := [Color("e1a34c"), Color("ffd081"), Color("ed392c"), Color("176bd1"), Color("ffe2a0"), Color("42b949"), Color("b66a30"), Color("287a38"), Color("8cdd48")]
	var batches: Array = []
	for color_index in colors.size():
		var color: Color = colors[color_index]
		var batch := MultiMeshInstance3D.new()
		var material := StandardMaterial3D.new(); material.albedo_color = color
		# Colored blocks are glossy plastic, while sandy structural pieces keep
		# a softer sheen. A low ambient tint keeps the palette legible at night.
		material.roughness = .34 if color_index in [2, 3, 5, 7, 8] else .52
		material.metallic_specular = .65
		if night:
			material.emission_enabled = true; material.emission = color; material.emission_energy_multiplier = .12
		var mesh := BoxMesh.new(); mesh.material = material
		batch.multimesh = MultiMesh.new(); batch.multimesh.transform_format = MultiMesh.TRANSFORM_3D; batch.multimesh.mesh = mesh
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		batch.visibility_range_end = 280.0; batch.visibility_range_end_margin = 35.0; batch.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		section.add_child(batch); batches.append([])
	var site: Dictionary = EgyptLayout.sphinx_site()
	var center: int = track.nearest_index(Vector3(site.faces.x, 0, site.faces.y)) if center_override < 0 else center_override
	var count: int = track.points.size()
	var rng := RandomNumberGenerator.new(); rng.seed = 51208
	var minimum_clearance := INF
	var wall_faces := PackedVector3Array()
	# Stone retaining walls are laid along the actual centerline, not across it.
	# Gaps in the wall frame the monuments and form entrances to the fan area.
	for offset in range(-42, 43):
		var index := posmod(center + offset, count)
		if center_override >= 0 and (mini(absi(index - 16), count - absi(index - 16)) < 18 or absi(index - int(count*.72)) < 25): continue
		var frame: Transform3D = track.road_transform(index)
		var next: Transform3D = track.road_transform(posmod(index + 1, count))
		var segment_length := frame.origin.distance_to(next.origin)
		for side: float in [-1.0, 1.0]:
			if (side > 0 and offset > -12 and offset < 24) or (side < 0 and offset > 5 and offset < 14): continue
			if center_override >= 0 and posmod(int(float(index) / 90.0), 3) == 1 and side > 0: continue
			var origin: Vector3 = frame * Vector3(side * 19.0, -.82, -segment_length*.5)
			if not _brick_site_clear(track, origin, 9.0): continue
			minimum_clearance = minf(minimum_clearance, _brick_road_distance(track, origin) - 1.2 - track.road_width * .5)
			var base := Transform3D(frame.basis, origin)
			_add_wall_faces(wall_faces, base, Vector3(1.0, 2.1, segment_length + .18))
			for row in 3:
				_brick_instance(batches, 0 if (row + offset) % 3 else 1, base, Vector3(0,.38+row*.66,0), Vector3(.9,.63,segment_length+.18))
			_brick_instance(batches, 4, base, Vector3(0,2.08,0), Vector3(1.15,.18,segment_length+.18))
			if posmod(offset, 9) == 0:
				_brick_instance(batches, 1, base, Vector3(0,1.25,0), Vector3(1.5,2.5,1.5))
				_brick_instance(batches, 4, base, Vector3(0,2.62,0), Vector3(1.6,.24,1.6))
				_brick_instance(batches, 2 if side < 0 else 3, base, Vector3(-side*.78,1.55,0), Vector3(.12,1.35,.9))
	# Plant groves as related groups behind the walls; never scatter single bricks.
	for offset in [-40, -32, -24, -15, -5, 2, 15, 22, 30, 38]:
		var tree_index := posmod(center + offset, count)
		if center_override >= 0 and (mini(absi(tree_index - 16), count - absi(tree_index - 16)) < 22 or absi(tree_index - int(count*.72)) < 30): continue
		var frame: Transform3D = track.road_transform(tree_index)
		for side: float in [-1.0, 1.0]:
			for tree in 3:
				var distance := 29.0 + tree * 3.2
				var position: Vector3 = frame * Vector3(side * distance, -.82, (tree-1)*4.5)
				if not _brick_site_clear(track, position, 13.0): continue
				var crowd_close := false
				for stand: Node3D in track.find_children("DesertGrandstand_*", "Node3D", true, false):
					if Vector2(position.x,position.z).distance_to(Vector2(stand.position.x,stand.position.z)) < 18.0: crowd_close = true
				if crowd_close: continue
				var base := Transform3D(frame.basis, position)
				var height := rng.randf_range(5.0, 7.5)
				for row in 6:
					var trunk_width := .90 - row*.07
					_brick_instance(batches, 6, base, Vector3(0,(row+.5)*height/6.0,0), Vector3(trunk_width,height/6.0+.04,trunk_width))
				_brick_instance(batches, 7, base, Vector3(0,height+.25,0), Vector3(1.15,.45,1.15))
				for branch in 8:
					var angle := TAU*branch/8.0 + tree*.21
					for leaf in 4:
						var radial := .65+leaf*.68
						var color_index := 5 if leaf % 2 == 0 else (7 if branch % 2 == 0 else 8)
						_brick_instance(batches, color_index, base, Vector3(cos(angle)*radial,height+.48-leaf*.25,sin(angle)*radial), Vector3(1.15,.27,.68), -angle)
	# A pair of connected temple courtyards supplies a recognisable background
	# behind the groves; each complex has a plinth, doorway and framed towers.
	for spec in [[-27, -1.0], [27, -1.0]]:
		var frame: Transform3D = track.road_transform(posmod(center + int(spec[0]), count))
		var side: float = spec[1]
		var position: Vector3 = frame * Vector3(side * 52.0, -.82, 0)
		if not _brick_site_clear(track, position, 24.0): continue
		var base := Transform3D(frame.basis, position)
		_brick_instance(batches, 0, base, Vector3(0,.4,0), Vector3(9.0,.8,19.0))
		for tower: float in [-7.0, 7.0]:
			for row in 6:
				_brick_instance(batches, 0 if row % 2 == 0 else 1, base, Vector3(0,1.3+row*.9,tower), Vector3(5.0,.86,4.5))
			_brick_instance(batches, 4, base, Vector3(0,6.95,tower), Vector3(5.5,.45,5.0))
			_brick_instance(batches, 3, base, Vector3(-side*2.55,4.0,tower), Vector3(.12,3.0,2.2))
			_brick_instance(batches, 2, base, Vector3(-side*2.63,4.0,tower), Vector3(.12,1.7,.35))
			for stud in 3: _brick_instance(batches, 4, base, Vector3(0,7.25,tower+(stud-1)*1.35), Vector3(1.0,.2,1.0))
		_brick_instance(batches, 1, base, Vector3(0,4.8,0), Vector3(4.6,1.0,10.0))
		_brick_instance(batches, 3, base, Vector3(-side*2.36,4.8,0), Vector3(.15,.35,9.5))
		for support: float in [-3.0, 3.0]:
			_brick_instance(batches, 1, base, Vector3(0,2.3,support), Vector3(1.4,3.6,1.4))
			_brick_instance(batches, 2, base, Vector3(-side*.76,3.0,support), Vector3(.12,1.5,.65))
	# Extend the nearest existing fan stand with two shorter modules. Their
	# orientation and positions derive from the road so they follow the bend.
	var closest_stand: Node3D
	var best := INF
	for stand: Node3D in track.find_children("DesertGrandstand_*", "Node3D", true, false):
		var d := stand.global_position.distance_squared_to(track.points[center])
		if d < best: best = d; closest_stand = stand
	if center_override < 0 and is_instance_valid(closest_stand):
		var stand_index: int = track.nearest_index(closest_stand.global_position)
		var stand_frame: Transform3D = track.road_transform(stand_index)
		var local: Vector3 = stand_frame.affine_inverse() * closest_stand.global_position
		var side := signf(local.x)
		for offset in [-10, 10]:
			var index := posmod(stand_index + offset, count)
			var frame: Transform3D = track.road_transform(index)
			var position: Vector3 = frame * Vector3(side * (track.road_width*.5 + 15.0), -.82, 0)
			if not _brick_site_clear(track, position, 10.0): continue
			var module = preload("res://scenes/crowd_grandstand.tscn").instantiate()
			module.name = "CurvedGrandstand_%d" % offset
			module.position = position
			var outward: Vector3 = frame.basis.x * side
			module.rotation.y = atan2(outward.x, outward.z)
			module.width_override = 18.0; module.size_preset = "M"; module.crowd_seed = 7260 + offset
			module.primary_color = Color("a94731"); module.secondary_color = Color("f0be43")
			module.banner_text = ""; module.collision_enabled = false
			module.animate_crowd = GameSelection.graphics_quality > 0
			section.add_child(module)
	# Two fan-area entrances sit together with the groves and walls. Their
	# lintels and flags make them read as architecture rather than loose props.
	for spec in [[-35, -1.0], [32, 1.0]]:
		var frame: Transform3D = track.road_transform(posmod(center + int(spec[0]), count))
		var side: float = spec[1]
		var position: Vector3 = frame * Vector3(side * 31.0, -.82, 0)
		if not _brick_site_clear(track, position, 15.0): continue
		var base := Transform3D(frame.basis, position)
		for pillar: float in [-3.0, 3.0]:
			for row in 5: _brick_instance(batches, 0 if row % 2 == 0 else 1, base, Vector3(0,.48+row*.88,pillar), Vector3(1.8,.84,1.6))
			_brick_instance(batches, 4, base, Vector3(0,4.95,pillar), Vector3(2.1,.28,1.9))
			_brick_instance(batches, 2 if pillar < 0 else 3, base, Vector3(-side*.95,3.1,pillar), Vector3(.15,2.0,1.05))
		_brick_instance(batches, 1, base, Vector3(0,5.3,0), Vector3(2.0,.65,8.0))
		_brick_instance(batches, 3, base, Vector3(-side*1.02,5.3,0), Vector3(.10,.30,7.8))
	for i in batches.size():
		var batch := section.get_child(i) as MultiMeshInstance3D
		batch.multimesh.instance_count = batches[i].size()
		for j in batches[i].size(): batch.multimesh.set_instance_transform(j, batches[i][j])
	if not wall_faces.is_empty():
		var wall_body := StaticBody3D.new(); wall_body.name = "EgyptBrickWallCollision"; wall_body.collision_layer = 1; wall_body.collision_mask = 2; section.add_child(wall_body)
		var shape := ConcavePolygonShape3D.new(); shape.set_faces(wall_faces); shape.backface_collision = true
		var collider := CollisionShape3D.new(); collider.shape = shape; wall_body.add_child(collider)
	section.set_meta("road_clearance", minimum_clearance)
	section.set_meta("center_index", center)

func _brick_road_distance(track: RacingTrack, at: Vector3) -> float:
	var closest := INF
	for point: Vector3 in track.points:
		closest = minf(closest, Vector2(at.x,at.z).distance_to(Vector2(point.x,point.z)))
	return closest

func _brick_site_clear(track: RacingTrack, at: Vector3, road_buffer: float) -> bool:
	if _brick_road_distance(track, at) < track.road_width*.5 + road_buffer: return false
	for monument: Dictionary in EgyptLayout.monuments():
		if Vector2(at.x,at.z).distance_to(monument.at) < float(monument.radius)+7.0: return false
	return true

func _brick_instance(batches: Array, color_index: int, base: Transform3D, at: Vector3, size: Vector3, angle: float = 0.0) -> void:
	var local := Transform3D(Basis(Vector3.UP, angle).scaled_local(size), at)
	batches[color_index].append(base * local)

func _add_wall_faces(faces: PackedVector3Array, base: Transform3D, size: Vector3) -> void:
	var x := size.x * .5; var z := size.z * .5; var h := size.y
	var points := [Vector3(-x,0,-z), Vector3(x,0,-z), Vector3(x,h,-z), Vector3(-x,h,-z), Vector3(-x,0,z), Vector3(x,0,z), Vector3(x,h,z), Vector3(-x,h,z)]
	for index in [0,2,1,0,3,2, 4,5,6,4,6,7, 0,4,7,0,7,3, 1,2,6,1,6,5, 3,7,6,3,6,2]:
		faces.append(base * points[index])

func _shoulder_stones(track: RacingTrack) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed=87132
	var poses: Array[Transform3D]=[]
	for i in range(0,track.points.size(),4):
		var frame: Transform3D=track.road_transform(i)
		for side in [-1.0,1.0]:
			for j in 3:
				var p := frame*Vector3(side*rng.randf_range(8.2,15.0),0,rng.randf_range(-1.5,1.5))
				var size := rng.randf_range(.035,.13)
				p.y=-.105+size*.35
				poses.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(size*1.7,size*.8,size)),p))
	var material := StandardMaterial3D.new(); material.albedo_color=Color("9d8b73"); material.roughness=.96
	var rock := SphereMesh.new(); rock.radial_segments=5; rock.rings=2; rock.material=material
	_batch("ScatteredShoulderPebbles",rock,poses)
	var batch: MultiMeshInstance3D=get_node("ScatteredShoulderPebbles")
	batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	batch.visibility_range_end=80; batch.visibility_range_end_margin=20
	batch.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF

func _spot(label: String, at: Vector3, target: Vector3, color: Color, energy: float, reach: float, angle: float) -> void:
	var lamp := SpotLight3D.new(); lamp.name=label; lamp.position=at
	lamp.light_color=color; lamp.light_energy=energy; lamp.spot_range=reach; lamp.spot_angle=angle
	lamp.light_specular=.25; lamp.spot_attenuation=.8; lamp.shadow_enabled=false
	add_child(lamp); lamp.look_at(target); lights.append(lamp)

func _update_lights() -> void:
	var camera := get_viewport().get_camera_3d()
	var position_to_check := camera.global_position if camera else subject.global_position
	for lamp in lights:
		if lamp.name.begins_with("MonumentFloodlight") or lamp.name.begins_with("BridgeWash"):
			lamp.visible=true
			continue
		var reach := 220.0 if lamp is SpotLight3D else 125.0
		lamp.visible=lamp.global_position.distance_squared_to(position_to_check)<reach*reach

func _process(delta: float) -> void:
	wind_time+=delta
	tick+=delta
	if tick<.10: return
	tick=0
	for i in palms.size():
		if is_instance_valid(palms[i]) and palms[i].global_position.distance_squared_to(subject.global_position)<62500:
			palms[i].rotation.z=sin(wind_time*.7+i*1.37)*.004
	if night: _update_lights()

func _oasis() -> void:
	var at := Vector3(EgyptLayout.OASIS_SITE.x,0,EgyptLayout.OASIS_SITE.y)
	var bank_material := StandardMaterial3D.new()
	bank_material.albedo_color=Color("89805a"); bank_material.roughness=.95
	var water_material := ShaderMaterial.new()
	water_material.shader=preload("res://assets/shaders/egypt_oasis.gdshader")
	for bank in [true,false]:
		var disc := CylinderMesh.new(); disc.top_radius=1; disc.bottom_radius=1
		disc.height=.04; disc.radial_segments=64; disc.material=bank_material if bank else water_material
		var mesh := MeshInstance3D.new(); mesh.mesh=disc; mesh.name="OasisShore" if bank else "OasisWater"
		mesh.scale=Vector3(19,1,13) if bank else Vector3(16,1,10)
		mesh.position=at+Vector3.UP*(.01 if bank else .04)
		add_child(mesh)
	for i in 7:
		var angle := TAU*i/7.0
		var palm: Node3D=preload("res://palmeira_palha_lp.glb").instantiate()
		palm.position=at+Vector3(cos(angle)*21,0,sin(angle)*15)
		palm.scale=Vector3.ONE*.014; palm.rotation.y=angle
		add_child(palm); palms.append(palm)
		var body := StaticBody3D.new(); body.name="OasisPalmCollision"
		body.position=palm.position; body.collision_layer=1; body.collision_mask=2
		var collider := CollisionShape3D.new(); var trunk := CylinderShape3D.new()
		trunk.radius=.42; trunk.height=6; collider.shape=trunk; collider.position.y=3
		body.add_child(collider); add_child(body)

func _ruins(stone: Material) -> void:
	var poses: Array[Transform3D]=[]
	for i in 7:
		var p := Vector3(-65.0+i*5.0,1.1,-55.0+sin(i*2.1)*3)
		var basis := Basis(Vector3.UP,i*.7).scaled(Vector3(1.1,1.0+sin(i*2)*.4,1.1))
		poses.append(Transform3D(basis,p))
	var column := CylinderMesh.new(); column.top_radius=1.0; column.bottom_radius=1.15
	column.height=2.2; column.radial_segments=10; column.material=stone
	_batch("WeatheredColumnRemains",column,poses)

func _drifting_sand() -> void:
	var gradient := Gradient.new()
	gradient.set_color(0,Color(1,1,1,.035)); gradient.set_color(1,Color(1,1,1,0))
	var texture := GradientTexture2D.new(); texture.gradient=gradient
	texture.width=64; texture.height=64; texture.fill=GradientTexture2D.FILL_RADIAL
	texture.fill_from=Vector2(.5,.5); texture.fill_to=Vector2(1,.5)
	var material := StandardMaterial3D.new()
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_color=Color("dbb082"); material.albedo_texture=texture
	material.vertex_color_use_as_albedo=true
	var quad := QuadMesh.new(); quad.size=Vector2(7,1.3); quad.material=material
	for at: Vector3 in [Vector3(365,3,140),Vector3(-405,4,-175)]:
		var particles := CPUParticles3D.new(); particles.name="DistantWindSand"
		particles.position=at; particles.amount=24; particles.lifetime=9; particles.preprocess=9
		particles.mesh=quad; particles.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
		particles.emission_box_extents=Vector3(65,.2,12); particles.gravity=Vector3.ZERO
		particles.direction=Vector3(1,.01,.2); particles.spread=8
		particles.initial_velocity_min=1.0; particles.initial_velocity_max=1.8
		particles.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(particles)
