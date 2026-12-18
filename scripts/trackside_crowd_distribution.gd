extends RefCounted

const STAND_SCENE := preload("res://scenes/crowd_grandstand.tscn")

static func populate(track: RacingTrack, parent: Node3D, spacing_m: float, palette: Array) -> int:
	if track.points.size() < 2 or track.length_m <= 0.0:
		return 0
	var count := maxi(1, int(floor(track.length_m / spacing_m)))
	var arc_lengths := PackedFloat32Array()
	arc_lengths.resize(track.points.size())
	var distance := 0.0
	for index in track.points.size():
		arc_lengths[index] = distance
		distance += track.points[index].distance_to(track.points[(index + 1) % track.points.size()])
	var existing := _existing_crowd_positions(track, parent)
	var added := 0
	for station in count:
		var target := (float(station) + 0.5) * track.length_m / float(count)
		var placed := false
		for station_offset in [0.0, -0.20, 0.20, -0.38, 0.38, -0.48, 0.48]:
			var target_at_offset := fposmod(target + station_offset * spacing_m, track.length_m)
			var index := _index_at_distance(arc_lengths, target_at_offset)
			var frame: Transform3D = track.road_transform(index)
			var preferred_side := -1.0 if station % 2 == 0 else 1.0
			for side: float in [preferred_side, -preferred_side]:
				var outward := frame.basis.x * side
				outward.y = 0.0
				outward = outward.normalized()
				var local_position: Vector3 = frame * Vector3(side * (track.road_width * 0.5 + 7.5), -0.82, 0.0)
				var crowd_basis := Basis.looking_at(-outward, Vector3.UP)
				if not _footprint_is_clear(track, crowd_basis, local_position):
					continue
				if _near_existing(local_position, existing, 18.0):
					continue
				var crowd := STAND_SCENE.instantiate() as Node3D
				crowd.name = "TracksideCrowd_%02d" % station
				crowd.size_preset = "S"
				crowd.width_override = 13.0
				crowd.standing_only = true
				crowd.roof_enabled = false
				crowd.collision_enabled = false
				crowd.uniform_shirts = true
				crowd.animate_crowd = GameSelection.graphics_quality > 0
				crowd.crowd_seed = 4817 + station * 193
				crowd.primary_color = palette[station % palette.size()]
				crowd.secondary_color = palette[(station + 1) % palette.size()]
				crowd.banner_text = ""
				parent.add_child(crowd)
				crowd.global_transform = Transform3D(track.global_basis * crowd_basis, track.to_global(local_position))
				RacingGeometry.box(crowd, Vector3(13.8, 0.20, 2.6), Vector3(0.0, -0.11, 0.35), Color("555b5d"))
				if track.has_meta("trackside_cantilever"):
					_add_cantilever_supports(crowd)
				else:
					_add_ground_supports(track, crowd, local_position)
				existing.append(local_position)
				added += 1
				placed = true
				break
			if placed:
				break
		if placed:
			continue
	return added

static func _index_at_distance(arc_lengths: PackedFloat32Array, target: float) -> int:
	for index in arc_lengths.size():
		if arc_lengths[index] >= target:
			return index
	return arc_lengths.size() - 1

static func _existing_crowd_positions(track: RacingTrack, parent: Node3D) -> Array[Vector3]:
	var positions: Array[Vector3] = []
	var crowd_nodes := track.find_children("*", "Node3D", true, false)
	if parent != track:
		crowd_nodes.append_array(parent.find_children("*", "Node3D", true, false))
	for node in crowd_nodes:
		if node.has_meta("crowd_kit"):
			positions.append(track.to_local((node as Node3D).global_position))
	return positions

static func _near_existing(at: Vector3, positions: Array[Vector3], clearance: float) -> bool:
	for position in positions:
		if Vector2(at.x - position.x, at.z - position.z).length() < clearance:
			return true
	return false

static func _footprint_is_clear(track: RacingTrack, crowd_basis: Basis, center: Vector3) -> bool:
	for width_offset: float in [-6.5, -3.25, 0.0, 3.25, 6.5]:
		for depth_offset: float in [-1.05, -0.1, 1.65]:
			var footprint: Vector3 = center + crowd_basis.x * width_offset + crowd_basis.z * depth_offset
			if _near_track_or_jump(track, footprint):
				return false
	return true

static func _add_cantilever_supports(crowd: Node3D) -> void:
	for side: float in [-1.0, 1.0]:
		var support := RacingGeometry.box(crowd, Vector3(0.48, 0.58, 6.5), Vector3(side * 6.0, -0.47, -4.3), Color("364a58"))
		support.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var brace := RacingGeometry.box(crowd, Vector3(0.30, 0.30, 5.4), Vector3(side * 6.0, -0.22, -4.8), Color("68808a"))
		brace.rotation.x = deg_to_rad(8.0)
		brace.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _add_ground_supports(track: RacingTrack, crowd: Node3D, local_center: Vector3) -> void:
	for x: float in [-6.25, 6.25]:
		for z: float in [-0.72, 1.43]:
			var ground_probe := track.to_local(crowd.to_global(Vector3(x, -0.20, z)))
			var ground_y := _ground_height(track, ground_probe)
			if is_nan(ground_y):
				continue
			var bottom_y := ground_y - local_center.y
			var top_y := -0.15
			var height := top_y - bottom_y
			if height < 0.12 or height > 80.0:
				continue
			if not _support_path_is_clear(track, ground_probe, ground_y, local_center.y + top_y):
				continue
			var post := RacingGeometry.box(crowd, Vector3(0.48, height, 0.48), Vector3(x, bottom_y + height * 0.5, z), Color("565c5d"))
			post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _ground_height(track: RacingTrack, at: Vector3) -> float:
	if track.has_meta("trackside_ground_y"):
		return float(track.get_meta("trackside_ground_y"))
	if track.has_meta("trackside_scenery_profile"):
		var profile: Object = track.get_meta("trackside_scenery_profile")
		if profile.has_method("ground_height"):
			return float(profile.call("ground_height", at.x, at.z))
	if "art" in track:
		var art: Object = track.get("art")
		var scenery: Object = art.get("scenery")
		if scenery.has_method("rendered_height"):
			return float(scenery.call("rendered_height", at.x, at.z))
	return NAN

static func _support_path_is_clear(track: RacingTrack, at: Vector3, bottom_y: float, top_y: float) -> bool:
	for road_point in track.points:
		if road_point.y < bottom_y - 1.0 or road_point.y > top_y + 1.0:
			continue
		if Vector2(at.x - road_point.x, at.z - road_point.z).length() < track.road_width * 0.5 + 0.8:
			return false
	return true

static func _near_track_or_jump(track: RacingTrack, at: Vector3) -> bool:
	for road_point in track.points:
		if absf(at.y - road_point.y) > 4.0:
			continue
		if Vector2(at.x - road_point.x, at.z - road_point.z).length() < track.road_width * 0.5 + 1.8:
			return true
	if track.has_method("_jump_longitudinal") and track.has_method("_jump_lateral"):
		var longitudinal := float(track.call("_jump_longitudinal", at))
		var lateral := float(track.call("_jump_lateral", at))
		var jump: Dictionary = track.get("jump")
		var jump_end := float(jump.ramp_length) + float(jump.gap_length) + float(jump.landing_length) + float(jump.runout_length)
		if longitudinal >= -12.0 and longitudinal <= jump_end + 18.0 and lateral <= track.road_width * 0.5 + 14.0:
			return true
	return false
