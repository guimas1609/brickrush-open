extends Control

var icon_kind := 0
var ink := Color.WHITE

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var c := ink
	match icon_kind:
		0:
			draw_line(Vector2(8, 8), Vector2(8, 39), c, 3.0, true)
			for row in 3:
				for col in 4:
					if (row + col) % 2 == 0: draw_rect(Rect2(10 + col * 5, 9 + row * 5, 5, 5), c)
		1:
			draw_rect(Rect2(5, 14, 34, 20), c, true)
			draw_line(Vector2(11, 24), Vector2(20, 24), Color("161b23"), 3)
			draw_line(Vector2(15.5, 20), Vector2(15.5, 28), Color("161b23"), 3)
			draw_circle(Vector2(30, 22), 2, Color("161b23"))
			draw_circle(Vector2(34, 27), 2, Color("161b23"))
		2:
			draw_arc(Vector2(22, 18), 10, 0, PI, 18, c, 4, true)
			draw_line(Vector2(12, 18), Vector2(12, 11), c, 4)
			draw_line(Vector2(32, 18), Vector2(32, 11), c, 4)
			draw_line(Vector2(22, 28), Vector2(22, 36), c, 4)
			draw_line(Vector2(14, 37), Vector2(30, 37), c, 4)
		3:
			draw_circle(Vector2(22, 23), 15, c)
			draw_rect(Rect2(11, 22, 22, 6), Color("161b23"))
		4:
			for a in 8:
				var angle := float(a) * TAU / 8.0
				draw_line(Vector2(22, 23) + Vector2.from_angle(angle) * 11, Vector2(22, 23) + Vector2.from_angle(angle) * 17, c, 5)
			draw_arc(Vector2(22, 23), 10, 0, TAU, 24, c, 5, true)
