extends "res://scripts/cristo_track.gd"
func _build_points() -> void:
	segment_grid_ready = false
	var oval:=RacingTrack.new()
	oval._build_points()
	points=oval.points.duplicate(); length_m=oval.length_m
	oval.free()
	for i in range(points.size()): points[i].y=42.0
	road_width=16.0
	_build_road_frames()
	road_banks.fill(0)
	spiral_entry=0; spiral_exit=0
func sector_name(_index: int) -> String: return "RIO · CIRCUITO OVAL"
func sector_color(_index: int) -> Color: return Color("ef871e")
