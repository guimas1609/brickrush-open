extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func brute(track: Node3D, at: Vector3, rio: bool) -> bool:
	for i in track.points.size():
		var a: Vector3 = track.points[i]
		var b: Vector3 = track.points[(i + 1) % track.points.size()]
		if rio:
			var closest := Geometry3D.get_closest_point_to_segment(at, a, b)
			if absf(at.y - closest.y) < 4 and Vector2(at.x - closest.x, at.z - closest.z).length() < track.road_width * 0.5 + 0.8: return true
		else:
			var pos := Vector2(at.x, at.z)
			if Geometry2D.get_closest_point_to_segment(pos, Vector2(a.x,a.z), Vector2(b.x,b.z)).distance_to(pos) <= track.road_width * 0.5 + 0.8: return true
	return false

func run() -> void:
	seed(5789)
	for filename in ["track", "cristo_track", "rio_oval_track", "egypt_track", "saturn_track", "interlagos_track"]:
		var track: Node3D = load("res://scripts/" + filename + ".gd").new()
		track._build_points()
		track._build_segment_grid()
		var samples: Array[Vector3] = []
		for i in 1800:
			var p: Vector3 = track.points[randi() % track.points.size()]
			samples.append(p + Vector3(randf_range(-35,35), randf_range(-8,8), randf_range(-35,35)))
		var rio: bool = filename in ["cristo_track", "rio_oval_track"]
		var expected: Array[bool] = []
		var start := Time.get_ticks_usec()
		for p in samples: expected.append(brute(track, p, rio))
		var old_time := Time.get_ticks_usec() - start
		start = Time.get_ticks_usec()
		for i in samples.size():
			if track.is_on_circuit(samples[i]) != expected[i]:
				push_error("Segment mismatch " + filename + " " + str(samples[i]))
				quit(1); return
		var new_time := Time.get_ticks_usec() - start
		print("TRACK_GRID_OK ", filename, " old_ms=", old_time / 1000.0, " new_ms=", new_time / 1000.0)
		track.free()
	quit()
