class_name TrackMinimap
extends Control

# Lightweight vector map shared by every circuit. It draws the authored center
# line instead of rendering a second 3D camera, so it remains inexpensive for
# split-screen and full AI grids.
var track: RacingTrack
var player: RacingCar
var opponents: Array[RacingCar] = []
var accent := Color("f7c95a")
var redraw_timer := 0.0
var cached_size := Vector2.ZERO
var cached_bounds := Rect2()
var cached_course := PackedVector2Array()
var panel_style: StyleBoxFlat

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_style = _panel_style()
	queue_redraw()

func _process(delta: float) -> void:
	redraw_timer -= delta
	if redraw_timer <= 0.0:
		redraw_timer = 0.1
		queue_redraw()

func _draw() -> void:
	if not is_instance_valid(track) or track.points.size() < 2:
		return
	var panel := Rect2(Vector2.ZERO, size)
	draw_style_box(panel_style, panel)
	var label_font := ThemeDB.fallback_font
	draw_string(label_font, Vector2(14, 24), "MAPA DA PISTA", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("d5e7ef"))
	if cached_course.is_empty() or cached_size != size:
		cached_size = size
		cached_bounds = _bounds()
		cached_course.clear()
		for point: Vector3 in track.points:
			cached_course.append(_project(point, cached_bounds))
		cached_course.append(cached_course[0])
	var bounds := cached_bounds
	draw_polyline(cached_course, Color("203744"), 8.0, true)
	draw_polyline(cached_course, Color("c6d5d8"), 2.5, true)
	var start := _project(track.points[0], bounds)
	draw_circle(start, 4.5, Color.WHITE)
	draw_circle(start, 2.0, Color("1b2530"))
	for opponent: RacingCar in opponents:
		if is_instance_valid(opponent):
			draw_circle(_project(opponent.global_position, bounds), 3.4, Color("ec765f"))
	if is_instance_valid(player):
		var marker := _project(player.global_position, bounds)
		draw_circle(marker, 5.5, accent)
		draw_circle(marker, 2.2, Color("101a22"))

func _bounds() -> Rect2:
	var minimum := Vector2(INF, INF)
	var maximum := Vector2(-INF, -INF)
	for point: Vector3 in track.points:
		minimum = minimum.min(Vector2(point.x, point.z))
		maximum = maximum.max(Vector2(point.x, point.z))
	var extent := maximum - minimum
	if extent.x < 1.0: extent.x = 1.0
	if extent.y < 1.0: extent.y = 1.0
	return Rect2(minimum, extent)

func _project(point: Vector3, bounds: Rect2) -> Vector2:
	var area := Rect2(14, 38, size.x - 28, size.y - 52)
	var scale := minf(area.size.x / bounds.size.x, area.size.y / bounds.size.y)
	var fitted := bounds.size * scale
	var origin := area.position + (area.size - fitted) * 0.5
	return origin + Vector2(point.x - bounds.position.x, point.z - bounds.position.y) * scale

func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.06, 0.09, 0.88)
	style.border_color = Color("315169")
	style.set_border_width_all(1)
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_left = 12
	style.corner_radius_bottom_right = 12
	return style
