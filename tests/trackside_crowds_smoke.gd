extends Node3D

const TRACK_SCRIPTS := {
	"rio": "res://scripts/cristo_track.gd",
	"egypt": "res://scripts/egypt_track.gd",
	"saturn": "res://scripts/saturn_track.gd",
	"volcano": "res://scripts/volcano_track.gd",
	"interlagos": "res://scripts/interlagos_track.gd",
}

func _ready() -> void:
	call_deferred("verify")

func verify() -> void:
	var failed := false
	for map_id in TRACK_SCRIPTS:
		var track := load(TRACK_SCRIPTS[map_id]).new() as RacingTrack
		track.name = map_id.capitalize() + "TrackReview"
		add_child(track)
		var crowd_roots: Array[Node] = [track]
		if map_id == "rio":
			var rio_crowd: Node = load("res://scripts/rio_crowd.gd").new()
			rio_crowd.name = "RioCrowdReview"
			add_child(rio_crowd)
			rio_crowd.setup(track, false)
			crowd_roots.append(rio_crowd)
		await get_tree().process_frame
		var original_positions: Array[Vector3] = []
		for crowd_root in crowd_roots:
			for node in crowd_root.find_children("*", "Node3D", true, false):
				if node.has_meta("crowd_kit"):
					original_positions.append((node as Node3D).global_position)
		track.enable_reverse()
		var positions_match := true
		var position_index := 0
		for crowd_root in crowd_roots:
			for node in crowd_root.find_children("*", "Node3D", true, false):
				if not node.has_meta("crowd_kit"):
					continue
				if position_index >= original_positions.size() or not (node as Node3D).global_position.is_equal_approx(original_positions[position_index]):
					positions_match = false
				position_index += 1
		var crowd_count := 0
		var occupied_sectors: Array[bool] = [false, false, false, false]
		var sector_indices: Array[int] = []
		var minimum_lane_clearance := INF
		for crowd_root in crowd_roots:
			for node in crowd_root.find_children("*", "Node3D", true, false):
				if not node.has_meta("crowd_kit"):
					continue
				crowd_count += 1
				var position := track.to_local((node as Node3D).global_position)
				var index := track.nearest_index(position)
				var walked := 0.0
				for point_index in index:
					walked += track.points[point_index].distance_to(track.points[(point_index + 1) % track.points.size()])
				var sector := mini(3, int(floor(walked / track.length_m * 4.0)))
				occupied_sectors[sector] = true
				sector_indices.append(sector)
				for road_point in track.points:
					if absf(position.y - road_point.y) > 4.0:
						continue
					minimum_lane_clearance = minf(minimum_lane_clearance, Vector2(position.x - road_point.x, position.z - road_point.z).length())
		if crowd_count == 0 or occupied_sectors.has(false) or not positions_match:
			failed = true
			push_error("%s falhou cobertura/reverso: count=%d sectors=%s positions_match=%s" % [map_id, crowd_count, sector_indices, positions_match])
		if minimum_lane_clearance < track.road_width * 0.5 + 1.8:
			failed = true
			push_error("%s tem um grupo a %.1f m do centro da pista" % [map_id, minimum_lane_clearance])
		print("CROWD_MAP_OK map=%s stands=%d four_arc_sections=%s reverse_positions_same=%s nearest_road_m=%.1f track_points=%d length_m=%.1f" % [map_id, crowd_count, occupied_sectors, positions_match, minimum_lane_clearance, track.points.size(), track.length_m])
		track.queue_free()
		if map_id == "rio": get_node("RioCrowdReview").queue_free()
		await get_tree().process_frame
	get_tree().quit(1 if failed else 0)
