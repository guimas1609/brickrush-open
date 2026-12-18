extends Node3D

var material: ShaderMaterial
var wetness := 0.0
var night := false
var zones: Array[Vector2i] = []

func setup(track: RacingTrack) -> void:
	name = "IpanemaPromenade"
	material = ShaderMaterial.new()
	material.shader = preload("res://assets/shaders/ipanema_mosaic.gdshader")
	# Two scenic overlooks: descent to Guanabara Bay and the return bridge.
	var bay: int = track.index_at_distance(track.distances[track.spiral_exit] + 170.0)
	var return_view: int = track.index_at_distance(track.length_m - 150.0)
	zones = [Vector2i(bay - 20, bay + 22), Vector2i(return_view - 18, return_view + 18)]
	for zone in zones:
		_build_zone(track, zone.x, zone.y)

func _build_zone(track: RacingTrack, from: int, to: int) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var span := maxf(float(to - from), 1.0)
	for i in range(from, to):
		var a_index := posmod(i, track.points.size())
		var b_index := posmod(i + 1, track.points.size())
		for side: float in [-1.0, 1.0]:
			var inner_a: Vector3 = track.points[a_index] + track.road_sides[a_index] * side * 8.78 + Vector3.UP * .035
			var inner_b: Vector3 = track.points[b_index] + track.road_sides[b_index] * side * 8.78 + Vector3.UP * .035
			var outer_a: Vector3 = track.points[a_index] + track.road_sides[a_index] * side * 10.35 + Vector3.UP * .035
			var outer_b: Vector3 = track.points[b_index] + track.road_sides[b_index] * side * 10.35 + Vector3.UP * .035
			var u0 := float(i - from) / span
			var u1 := float(i + 1 - from) / span
			for item: Array in [[inner_a, Vector2(0, u0)], [inner_b, Vector2(0, u1)], [outer_b, Vector2(1, u1)], [inner_a, Vector2(0, u0)], [outer_b, Vector2(1, u1)], [outer_a, Vector2(1, u0)]]:
				tool.set_uv(item[1])
				tool.add_vertex(item[0])
	var visual := MeshInstance3D.new()
	visual.name = "IpanemaMosaic"
	visual.mesh = tool.commit()
	visual.material_override = material
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visual)

func set_conditions(value_wetness: float, is_night: bool) -> void:
	wetness = value_wetness
	night = is_night
	material.set_shader_parameter("wetness", wetness)
	material.set_shader_parameter("night", night)
