extends Control

var car: RacingCar

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(0,0,512,340), Color("05090d"))
	var white := Color("eaf1ef")
	var green := Color("5ae3ac")
	var lap := int(car.get_parent().get("lap"))
	draw_string(font, Vector2(22, 34), "L%02d  /  FREE PRACTICE" % lap, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("839b9d"))
	draw_string(font, Vector2(24, 90), "%03d" % int(car.linear_velocity.length()*3.6), HORIZONTAL_ALIGNMENT_LEFT, -1, 44, white)
	draw_string(font, Vector2(27, 116), "KM/H", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("81999c"))
	var gear := "R" if car.reversing else str(car.gear)
	draw_string(font, Vector2(207, 179), gear, HORIZONTAL_ALIGNMENT_LEFT, -1, 144, white)
	draw_string(font, Vector2(350, 84), "ENGINE", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("81999c"))
	draw_string(font, Vector2(346, 116), "%05d" % int(3500+car.engine_revs()*10000), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, white)
	draw_string(font, Vector2(349, 139), "RPM", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("81999c"))
	for i: int in range(12):
		var lit := car.engine_revs() > 0.18 + float(i)*0.065
		var color := green if i < 4 else (Color("f5c54f") if i < 7 else Color("f25050"))
		draw_rect(Rect2(23+i*39, 210, 30, 11), color if lit else Color("1c242a"))
	draw_string(font, Vector2(24, 258), "THR", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("8b9e9c"))
	draw_rect(Rect2(85,242,394,15), Color("142927"))
	draw_rect(Rect2(85,242,394*car.driver.throttle,15), green)
	draw_string(font, Vector2(24, 292), "BRK", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("8b9e9c"))
	draw_rect(Rect2(85,276,394,15), Color("2a1a1a"))
	draw_rect(Rect2(85,276,394*car.driver.brake,15), Color("ed6e55"))
	draw_string(font, Vector2(24, 326), "BRICK RUSH  /  F01", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("7b9594"))
