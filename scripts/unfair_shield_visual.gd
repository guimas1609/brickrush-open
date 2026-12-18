extends Node3D

var golden := false
var blink_time := 0.0
var blocks: Array[MeshInstance3D] = []
var pixel_ring: Sprite3D

func _ready() -> void:
	var shell := Color("ffbf35") if golden else Color("55d8ff")
	var trim := Color("fff0a3") if golden else Color("c8f8ff")
	var image := Image.create(24, 24, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	var rows := ["........................", "......111111111111......", "....11............11....", "...1................1...", "..1..................1..", ".1....................1.", ".1....................1.", "11....................11", "11....................11", ".1....................1.", ".1....................1.", "..1..................1..", "...1................1...", "....11............11....", "......111111111111......", "........11111111........"]
	var edge := shell
	for y in range(rows.size()):
		for x in range(24):
			if rows[y].substr(x, 1) == "1": image.set_pixel(x, y+4, edge)
	var texture := ImageTexture.create_from_image(image)
	pixel_ring = Sprite3D.new()
	pixel_ring.name = "PixelEnergyArc"
	pixel_ring.texture = texture
	pixel_ring.pixel_size = .145
	pixel_ring.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	pixel_ring.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	pixel_ring.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	pixel_ring.position.y = 1.0
	add_child(pixel_ring)
	# Subtle brighter top and side pips keep the perimeter legible in split view.
	for x in [-.86, .86]:
		var pip := RacingGeometry.box(self, Vector3(.18,.12,.18), Vector3(x,1.12,0), trim)
		pip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func impact() -> void:
	blink_time = .42
	var flash := create_tween().bind_node(self)
	flash.tween_property(pixel_ring, "scale", Vector3(1.18,1.18,1.18), .08)
	flash.tween_property(pixel_ring, "scale", Vector3.ONE, .18)

func _process(delta: float) -> void:
	if blink_time > 0.0:
		blink_time -= delta
		visible = int(blink_time * 18.0) % 2 == 0
	else:
		visible = true
