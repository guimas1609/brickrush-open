extends CanvasLayer

var standings: Array = []

class PodiumArt extends Control:
	var standings: Array = []
	const WHITE := Color("f2f6f5")
	func _draw() -> void:
		var scale_factor := minf(size.x / 1280.0, size.y / 720.0)
		var origin := (size - Vector2(1280, 720) * scale_factor) / 2.0
		draw_set_transform(origin, 0, Vector2.ONE * scale_factor)
		draw_rect(Rect2(0, 0, 1280, 720), Color("07111f"))
		for i in 22:
			var x := float((i * 211 + 83) % 1240)
			var y := float((i * 97 + 47) % 350)
			draw_rect(Rect2(x, y, 6 + (i % 3) * 3, 6 + (i % 3) * 3), Color("f7ba32") if i % 2 == 0 else Color("42bce3"))
		var font := ThemeDB.fallback_font
		draw_string(font, Vector2(0, 77), "CAMPEONATO CONCLUÍDO", HORIZONTAL_ALIGNMENT_CENTER, 1280, 25, Color("84d9f2"))
		draw_string(font, Vector2(0, 127), "PÓDIO DOS CAMPEÕES", HORIZONTAL_ALIGNMENT_CENTER, 1280, 40, Color("ffca48"))
		var xs := [325.0, 532.0, 739.0]
		var ys := [390.0, 325.0, 430.0]
		var order := [1, 0, 2]
		var colors := [Color("8da2b5"), Color("f6b82f"), Color("c87840")]
		for slot in 3:
			var x: float = xs[slot]; var y: float = ys[slot]; var index: int = order[slot]
			draw_rect(Rect2(x, y, 192, 230 - (y - 325)), Color("142c40"))
			draw_rect(Rect2(x, y, 192, 8), colors[slot])
			var rank := int(standings[index].get("rank", index + 1)) if index < standings.size() else index + 1
			draw_string(font, Vector2(x, y + 58), "%dº" % rank, HORIZONTAL_ALIGNMENT_CENTER, 192, 38, colors[slot])
			var name := "—"; var points := ""
			if index < standings.size():
				name = str(standings[index].get("name", "PILOTO"))
				points = "%d PONTOS" % int(standings[index].get("points", 0))
				if int(standings[index].get("rank", index + 1)) == 1 and index > 0: name += " · EMPATE"
			draw_string(font, Vector2(x - 18, y + 92 if index == 0 else y - 22), name, HORIZONTAL_ALIGNMENT_CENTER, 228, 18, WHITE)
			draw_string(font, Vector2(x, y + 122 if index == 0 else y + 95), points, HORIZONTAL_ALIGNMENT_CENTER, 192, 15, WHITE)
		# Pixel-art trophy: hard edges and bright gold facets.
		var p := Vector2(600, 193); var cell := 10.0
		var pattern := ["..yyyyyyyy..", ".yggggggggy.", "yyggggggggyy", "y.yggggggy.y", "yy.ygggggyyy", ".yy.ygggyy..", "..yy.ygyy...", "....yyyy....", ".....yy.....", "....yyyy....", "...yyyyyy...", "..yyyyyyyy.."]
		for row in pattern.size():
			for col in pattern[row].length():
				var pixel: String = pattern[row].substr(col, 1)
				if pixel != ".": draw_rect(Rect2(p + Vector2(col, row) * cell, Vector2(cell, cell)), Color("ffcf45") if pixel == "y" else Color("f18b13"))
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

func _ready() -> void:
	layer = 50
	var art := PodiumArt.new(); art.standings = standings; art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); art.mouse_filter = Control.MOUSE_FILTER_STOP; add_child(art)
	var close := Button.new(); close.text = "CONTINUAR"; close.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); close.offset_left = -110; close.offset_right = 110; close.offset_top = -72; close.offset_bottom = -24
	var style := StyleBoxFlat.new(); style.bg_color = Color("f7ad2c"); style.set_corner_radius_all(10); close.add_theme_stylebox_override("normal", style); close.add_theme_color_override("font_color", Color("172a47")); close.pressed.connect(queue_free); art.add_child(close); close.grab_focus()
	var player := AudioStreamPlayer.new(); player.stream = load("res://assets/audio/championship_cheer.ogg"); player.bus = "Crowd"; player.volume_db = -7.0; add_child(player); player.play()
