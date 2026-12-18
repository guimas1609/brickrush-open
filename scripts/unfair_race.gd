extends Node3D

const ITEMS := ["oil", "bricks", "spring", "sticky", "remote", "lock", "shield", "chicken", "toolbox"]
const ITEM_NAMES := {"oil":"ÓLEO", "bricks":"CHUVA DE PEÇAS", "spring":"MOLA SURPRESA", "sticky":"QUEBRA-PEÇAS", "lock":"TRAVA MALUCA", "remote":"CONTROLE MALUCO", "shield":"ESCUDO", "chicken":"GALINHA DE BORRACHA", "toolbox":"CAIXA DE FERRAMENTAS", "gold_shield":"ESCUDO DOURADO", "gold_bricks":"TEMPESTADE DE PEÇAS"}
const ITEM_DIRECTIONS := {"oil":"SOLTAR ATRÁS", "bricks":"SOLTAR ATRÁS", "spring":"SOLTAR ATRÁS", "sticky":"ATACAR À FRENTE", "lock":"ATACAR À FRENTE", "remote":"ATACAR À FRENTE", "shield":"DEFESA", "chicken":"ATACAR À FRENTE", "toolbox":"SOLTAR ATRÁS", "gold_shield":"DEFESA", "gold_bricks":"SOLTAR ATRÁS"}
var session: Node3D
var controller: Node
var vehicles: Array[RacingCar] = []
var human_cars: Array[RacingCar] = []
var boxes: Array[Dictionary] = []
var hazards: Array[Dictionary] = []
var shots: Array[Dictionary] = []
var states: Dictionary = {}
var item_bags: Dictionary = {}
var notices: Dictionary = {}
var huds: Dictionary = {}
var rng := RandomNumberGenerator.new()
var golden_clock := 0.0
var golden_box: Node3D
var ai_clock := 0.0
var race_cleaned := false
var race_started := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	rng.randomize()
	for car in vehicles:
		states[car] = {"item":"", "effect":"", "time":0.0, "effect_node":null, "shield":0, "shield_node":null, "hits":0, "hit_by":0, "blocks":0, "slips":0, "attackers":{}}
		car.set_meta("unfair_effect", "")
	_place_boxes()
	for i in human_cars.size(): _make_hud(human_cars[i], i)

func _place_boxes() -> void:
	var count: int = session.track.points.size()
	var start: int = session.track.nearest_index(session.track.spawn_transform().origin)
	for row in range(1, 9):
		var index := posmod(start + int(float(count) * row / 9.0), count)
		var pose: Transform3D = session.track.road_transform(index)
		for lane in [-1, 0, 1]:
			var crate := _crate(false); add_child(crate); crate.global_transform = pose; crate.position += pose.basis.x * (float(lane) * 3.0) + Vector3.UP * 1.0
			boxes.append({"node":crate, "cooldown":0.0, "gold":false})
	var pose: Transform3D = session.track.road_transform(posmod(start + int(count * 0.55), count))
	golden_box = _crate(true); add_child(golden_box); golden_box.global_transform = pose; golden_box.position += Vector3.UP * 1.0; golden_box.hide()
	boxes.append({"node":golden_box, "cooldown":45.0, "gold":true})

func _crate(golden: bool) -> Node3D:
	var root := Node3D.new(); root.name = "GoldenMysteryBox" if golden else "MysteryBox"
	var art := Sprite3D.new(); art.name = "CratePixelArt"; art.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	art.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST; art.pixel_size = .066; art.position.y = .78
	root.add_child(art)
	var frames: Array[Texture2D] = []
	for frame in range(3): frames.append(_crate_texture(golden, frame))
	art.texture = frames[0]
	call_deferred("_animate_crate", art, frames)
	return root

func _animate_crate(art: Sprite3D, frames: Array[Texture2D]) -> void:
	if not is_instance_valid(art) or not art.is_inside_tree(): return
	var flicker := create_tween().bind_node(art).set_loops()
	flicker.tween_property(art, "texture", frames[1], .22); flicker.tween_property(art, "texture", frames[2], .22); flicker.tween_property(art, "texture", frames[0], .22)

func _crate_texture(golden: bool, frame: int) -> Texture2D:
	var image := Image.create(24, 24, false, Image.FORMAT_RGBA8); image.fill(Color.TRANSPARENT)
	var side := Color("a84b28") if golden else Color("07518c")
	var face := Color("d66b32") if golden else Color("087fc0")
	var top := Color("ffe36c") if golden else Color("38d9f3")
	var shade := Color("74321f") if golden else Color("06375f")
	_pixel_poly(image, [Vector2i(4,8),Vector2i(12,4),Vector2i(20,8),Vector2i(12,12)], shade)
	_pixel_poly(image, [Vector2i(4,8),Vector2i(12,12),Vector2i(12,21),Vector2i(4,17)], side)
	_pixel_poly(image, [Vector2i(12,12),Vector2i(20,8),Vector2i(20,17),Vector2i(12,21)], face)
	_pixel_poly(image, [Vector2i(5,7),Vector2i(12,3),Vector2i(19,7),Vector2i(12,11)], top)
	# Lid studs, plus a subtle three-frame glint on the lid.
	_pixel_rect(image, Rect2i(9,6,2,2), Color("fff7c5") if frame == 1 else top)
	_pixel_rect(image, Rect2i(14,6,2,2), Color("fff7c5") if frame == 2 else top)
	_pixel_rect(image, Rect2i(9,8,2,1), Color("b9faff") if not golden else Color("fff0ad"))
	_pixel_rect(image, Rect2i(14,8,2,1), Color("b9faff") if not golden else Color("fff0ad"))
	# Chunky question mark with a dark pixel shadow.
	var q := ["01110","11011","00011","00110","00100","00000","00100"]
	for y in q.size():
		for x in q[y].length():
			if q[y][x] == "1":
				_pixel_rect(image, Rect2i(10+x,11+y,1,1), shade)
				_pixel_rect(image, Rect2i(10+x,11+y,1,1), Color("ffffff"))
	if golden:
		_pixel_rect(image, Rect2i(11,17,4,2), Color("ffcf48"))
		if frame == 1: _pixel_poly(image, [Vector2i(3,4),Vector2i(4,2),Vector2i(5,4),Vector2i(4,5)], Color("fff6a6"))
		if frame == 2: _pixel_poly(image, [Vector2i(19,4),Vector2i(20,2),Vector2i(21,4),Vector2i(20,5)], Color("fff6a6"))
	return ImageTexture.create_from_image(image)

func _pixel_rect(image: Image, rect: Rect2i, color: Color) -> void:
	image.fill_rect(rect, color)

func _pixel_poly(image: Image, points: Array, color: Color) -> void:
	var min_y := 24; var max_y := 0
	for p in points: min_y = mini(min_y, p.y); max_y = maxi(max_y, p.y)
	for y in range(min_y, max_y + 1):
		var xs: Array[float] = []
		for i in points.size():
			var a: Vector2i = points[i]; var b: Vector2i = points[(i + 1) % points.size()]
			if (a.y <= y and b.y > y) or (b.y <= y and a.y > y): xs.append(float(a.x) + float(y-a.y) * float(b.x-a.x) / float(b.y-a.y))
		xs.sort()
		for i in range(0, xs.size()-1, 2): image.fill_rect(Rect2i(int(ceil(xs[i])), y, maxi(1, int(floor(xs[i+1]))-int(ceil(xs[i]))+1), 1), color)

func _make_hud(car: RacingCar, player_index: int) -> void:
	var layer := CanvasLayer.new(); layer.layer = 7
	if human_cars.size() > 1: controller.duo.split_views[player_index].add_child(layer)
	else: add_child(layer)
	var box := PanelContainer.new()
	if human_cars.size() > 1: box.position = Vector2(18, 110)
	else:
		box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT); box.offset_left=-280; box.offset_right=-20; box.offset_top=-120; box.offset_bottom=-20
	var style := StyleBoxFlat.new(); style.bg_color = Color(0.025,0.07,0.13,0.92); style.set_corner_radius_all(10); style.border_width_top=3; style.border_color=Color("ffba35"); style.content_margin_left=12; style.content_margin_right=12; style.content_margin_top=6; style.content_margin_bottom=6; box.add_theme_stylebox_override("panel", style); layer.add_child(box)
	var label := Label.new(); label.add_theme_font_size_override("font_size", 16); label.custom_minimum_size.x = 220; box.add_child(label); huds[car] = label
	var alert := Label.new(); alert.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); alert.offset_left=-260; alert.offset_right=260; alert.offset_top=32 if human_cars.size()==1 else 20; alert.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; alert.add_theme_font_size_override("font_size", 22 if human_cars.size()==1 else 17); alert.add_theme_color_override("font_color",Color.WHITE); alert.add_theme_color_override("font_outline_color", Color("173c75")); alert.add_theme_constant_override("outline_size", 5); alert.add_theme_color_override("font_shadow_color",Color.BLACK); alert.add_theme_constant_override("shadow_offset_x",2); alert.add_theme_constant_override("shadow_offset_y",2); layer.add_child(alert); notices[car] = {"label":alert, "time":0.0}

func _physics_process(delta: float) -> void:
	if controller.phase == "intro" and race_started:
		_cleanup_race(); race_started = false
		for car in vehicles:
			if states.has(car): states[car].item = ""; states[car].hits = 0; states[car].hit_by = 0; states[car].blocks = 0; states[car].slips = 0
		race_cleaned = false
	if controller.phase == "racing": race_started = true
	if controller.phase == "finished":
		if not race_cleaned: _cleanup_race()
		return
	if controller.phase != "racing": return
	golden_clock += delta; ai_clock += delta
	for data in boxes:
		var box: Node3D = data.node
		if float(data.cooldown) > 0:
			data.cooldown = maxf(0.0, float(data.cooldown) - delta)
			if data.cooldown <= 0:
				box.show()
				if data.gold:
					for car in human_cars: _notice(car, "CAIXA DOURADA NA PISTA!", 2.5)
		if not box.visible: continue
		box.rotate_y(delta * 1.2)
		for car in vehicles:
			if _finished(car) or states[car].item != "": continue
			if _near(car.global_position, box.global_position, 2.2):
				_sound("pickup", box.global_position)
				states[car].item = (["gold_shield", "gold_bricks"][rng.randi_range(0,1)] if data.gold else _draw_item(car))
				_scatter_at(box.global_position, Color("ffd45a") if data.gold else Color("51baff"))
				box.hide(); data.cooldown = 75.0 if data.gold else 12.0
				_notice(car, "%s!  %s" % [ITEM_NAMES[states[car].item], ITEM_DIRECTIONS[states[car].item]], 2.5)
				break
	for car in vehicles:
		var state: Dictionary = states[car]
		if float(state.time) > 0:
			state.time = maxf(0.0, float(state.time)-delta)
			if state.time <= 0:
				state.effect = ""; car.set_meta("unfair_effect", ""); _clear_effect_visual(state); _notice(car, "CONTROLE RESTAURADO!", 1.2)
		if _finished(car): continue
		if car == human_cars[0] and Input.is_action_just_pressed("discard_item"):
			if state.item != "": state.item = ""; _notice(car, "PODER DESCARTADO!", 1.2)
		elif human_cars.size() > 1 and car == human_cars[1] and Input.is_action_just_pressed("p2_discard_item"):
			if state.item != "": state.item = ""; _notice(car, "PODER DESCARTADO!", 1.2)
		elif car == human_cars[0] and Input.is_action_just_pressed("use_item"): _use(car)
		elif human_cars.size() > 1 and car == human_cars[1] and Input.is_action_just_pressed("p2_use_item"): _use(car)
	if ai_clock >= 1.2:
		ai_clock = 0.0
		for car in vehicles:
			if _is_ai(car) and not _finished(car) and states[car].item != "" and rng.randf() < 0.55: _use(car)
	_update_hazards(delta)
	_update_shots(delta)
	_update_huds(delta)

func _finished(car: RacingCar) -> bool:
	if controller.has_method("power_car_finished"): return controller.power_car_finished(car)
	if "finish_order" in controller: return controller.finish_order.has(car)
	if "finished" in controller:
		return controller.finished.has(0 if car == human_cars[0] else 1)
	return false

func _is_ai(car: RacingCar) -> bool:
	return not human_cars.has(car)

func _draw_item(car: RacingCar) -> String:
	# Each driver receives every ordinary power once per shuffled cycle.
	# This prevents long streaks of shields without changing golden boxes.
	if not item_bags.has(car) or item_bags[car].is_empty():
		var bag := ITEMS.duplicate()
		for i in range(bag.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var temp = bag[i]; bag[i] = bag[j]; bag[j] = temp
		item_bags[car] = bag
	return item_bags[car].pop_back()

func _near(a: Vector3, b: Vector3, radius: float) -> bool:
	return absf(a.y-b.y) < 3.0 and Vector2(a.x-b.x, a.z-b.z).length() < radius

func _use(car: RacingCar) -> void:
	var state: Dictionary = states[car]
	var item: String = state.item
	if item == "": return
	if item in ["shield", "gold_shield"]:
		if state.shield > 0:
			_notice(car, "ESCUDO JÁ ATIVO!", 1.2); return
		state.shield = 2 if item == "gold_shield" else 1; state.item = ""
		_add_shield(car, state); _sound("shield", car.global_position); _notice(car, "ESCUDO ATIVADO!", 2.0); return
	if item in ["sticky", "remote", "lock", "chicken"]:
		var target := _target_ahead(car)
		if target == null:
			if human_cars.has(car): _notice(car, "NENHUM CARRO À FRENTE!", 1.5)
			return
		_launch(car, target, "slow" if item == "sticky" else ("lock" if item == "lock" else ("chicken" if item == "chicken" else "reverse")))
	else:
		_drop(car, item)
	_sound("chicken" if item == "chicken" else ("toolbox" if item == "toolbox" else "use"), car.global_position)
	state.item = ""

func _target_ahead(car: RacingCar) -> RacingCar:
	var best: RacingCar
	var closest := 65.0
	for other in vehicles:
		if other == car or _finished(other): continue
		var local: Vector3 = car.global_basis.inverse() * (other.global_position-car.global_position)
		var forward := -local.z
		if forward > 1.0 and forward < closest and absf(local.x) < 12.0:
			closest = forward; best = other
	return best

func _drop(car: RacingCar, item: String) -> void:
	var node := _hazard_visual(item)
	node.global_position = car.global_position + car.global_basis.z * 3.3 - Vector3.UP * 0.50
	hazards.append({"node":node,"owner":car,"item":item,"life":18.0})
	_notice(car, "ARMADILHA NA PISTA!", 1.4)

func _hazard_visual(item: String) -> Node3D:
	var node := Node3D.new(); session.add_child(node)
	if item in ["oil", "bricks", "gold_bricks"]:
		_add_pixel_art(node, item, false, 2.4 if item == "gold_bricks" else 2.0)
	elif item == "spring":
		_add_pixel_art(node, item, true, 1.65)
		var pulse := create_tween().bind_node(node).set_loops(); pulse.tween_property(node, "scale:y", .55, .35); pulse.tween_property(node, "scale:y", 1.0, .35)
	elif item == "toolbox":
		_add_pixel_art(node, item, true, 1.45)
	_add_beacon(node, Color("a575ff") if item == "oil" else (Color("ffdc42") if item == "spring" else Color("ff633b")), 1.6, .08)
	return node

func _make_spring_visual(node: Node3D) -> void:
	_add_pixel_art(node, "spring", true, 1.2)

const PIXEL_ART := {
	"oil": ["............","............","....111.....","..1111111...",".111111111..","11111111111.","111111111111","11111111111.",".111111111..","..111111....","....111.....","............"],
	"bricks": ["............","..122...3...","..122...3...","..122...3...","..4445556...","..4445556...","..4445556...","..777...8...","..777...8...","..777...8...","............","............"],
	"gold_bricks": ["............","..111...1...",".1111...111.",".1111...111.",".1111...111.","111111111111","111111111111","..111...111.","..111...111.","..111...111.","............","............"],
	"spring": ["...111111...","..12....21..","..12....21..","...111111...",".....12.....",".....12.....","...111111...","..12....21..","..12....21..","...111111...",".....12.....",".....12....."],
	"toolbox": ["....1111....","...1....1...","...1....1...","111111111111","122222222221","133333333331","133141133331","133141133331","144444444441",".4444444444.","..1......1..","............"],
	"sticky": ["............","....1.......","...111......","..11111.....",".1111111....","111111111...",".1111111....","..11111.....","...111......","....1.......","............","............"],
	"lock": ["....1111....","...1....1...","..1......1..","..1......1..","..1......1..","..11111111..",".1222222221.",".1223333221.",".1223333221.",".1222222221.","..11111111..","............"],
	"remote": ["............","..11111111..",".1222222221.",".1233333321.",".1233333321.",".1222222221.","..11111111..","...1..1.....","..11..11....",".11....11...","............","............"],
	"shield": ["............","...111111...","..1......1..",".1........1.",".1........1.",".1........1.","..1......1..","...1....1...","....1..1....",".....11.....","............","............"],
	"gold_shield": ["............","...111111...","..1......1..",".1........1.",".1..2222..1.",".1..2222..1.","..1......1..","...1....1...","....1..1....",".....11.....","............","............"],
	"chicken": ["............",".....2......","....222.....","....222......","...1111.444..","..1111114444.","..11111111...","...111111....","....1111.....","....1..1.....","...11..11....","............"]
}

const OIL_HIGHLIGHTS := [Vector2i(5, 3), Vector2i(6, 3), Vector2i(7, 3), Vector2i(8, 4), Vector2i(9, 4), Vector2i(8, 8), Vector2i(9, 8)]

func _pixel_texture(item: String) -> ImageTexture:
	var image := Image.create(24, 24, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	var colors := [Color.TRANSPARENT, Color("202735"), Color("ffffff"), Color("43d9ee"), Color("ffcb38"), Color("ff4b51"), Color("7def65"), Color("55bfff"), Color("ffc52e")]
	if item == "gold_bricks" or item == "gold_shield": colors = [Color.TRANSPARENT, Color("493112"), Color("fff2a1"), Color("ffd044"), Color("fff2a1"), Color("ffd044"), Color("fff2a1"), Color("ffd044"), Color("fff2a1")]
	if item in ["spring", "chicken"]: colors[1] = Color("a93420"); colors[2] = Color("fff176"); colors[3] = Color("ff9629")
	if item in ["toolbox", "lock"]: colors[1] = Color("542a27"); colors[2] = Color("eff5fa"); colors[3] = Color("f0503c")
	if item == "sticky": colors[1] = Color("4c2418"); colors[2] = Color("ff933b")
	if item == "remote": colors[1] = Color("382448"); colors[2] = Color("ce79ff"); colors[3] = Color("ffdc49")
	if item == "shield": colors[1] = Color("193951"); colors[2] = Color("effbff"); colors[3] = Color("54bfff")
	var rows: Array = PIXEL_ART.get(item, PIXEL_ART["bricks"])
	for y in range(12):
		var row: String = rows[y]
		for x in range(12):
			var index := int(row.substr(x, 1))
			if index == 0: continue
			for py in range(2):
				for px in range(2): image.set_pixel(x*2+px, y*2+py, colors[index])
	if item == "oil":
		for point in OIL_HIGHLIGHTS:
			for py in range(2):
				for px in range(2): image.set_pixel(point.x*2+px, point.y*2+py, Color("d8efff") if point.x < 7 else Color("77c9ff"))
	image.generate_mipmaps()
	var texture := ImageTexture.create_from_image(image)
	return texture

func _add_pixel_art(parent: Node3D, item: String, billboard: bool, art_scale: float = 1.0) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.name = "PixelArt_%s" % item
	sprite.texture = _pixel_texture(item)
	sprite.pixel_size = .045
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED if billboard else BaseMaterial3D.BILLBOARD_DISABLED
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	if not billboard: sprite.rotation.x = -PI * .5; sprite.position.y = .045
	else: sprite.position.y = .55 * art_scale
	sprite.scale = Vector3.ONE * art_scale
	parent.add_child(sprite)
	return sprite

func _make_toolbox_visual(node: Node3D) -> void:
	_add_pixel_art(node, "toolbox", true, .9)

func _make_chicken_visual(node: Node3D, scale_factor: float = 1.0) -> void:
	_add_pixel_art(node, "chicken", true, scale_factor * 1.25)

func _spring_contact_visual(car: RacingCar) -> void:
	var visual := Node3D.new(); visual.name = "SpringImpactVisual"; car.add_child(visual); visual.position = Vector3(0,.35,0)
	_make_spring_visual(visual); visual.scale = Vector3.ONE * .5
	var squash := create_tween().bind_node(visual)
	squash.tween_property(visual, "scale", Vector3(.5,.24,.5), .12)
	squash.tween_property(visual, "scale", Vector3(.5,.78,.5), .22)
	squash.tween_property(visual, "scale", Vector3.ZERO, .16)
	squash.tween_callback(visual.queue_free)

func _update_hazards(delta: float) -> void:
	for i in range(hazards.size()-1, -1, -1):
		var hazard: Dictionary = hazards[i]; hazard.life -= delta
		var hit := false
		for car in vehicles:
			if car == hazard.owner or _finished(car): continue
			if _near(car.global_position, hazard.node.global_position, 2.4):
				_hit(hazard.owner, car, "oil" if hazard.item == "oil" else ("spring" if hazard.item == "spring" else ("toolbox" if hazard.item == "toolbox" else "slow")), 4.0 if hazard.item == "gold_bricks" else 3.2)
				hit = true; break
		if hit or hazard.life <= 0:
			if hit and hazard.item == "gold_bricks": _scatter_at(hazard.node.global_position + Vector3.UP, Color("ffd34e"))
			hazard.node.queue_free(); hazards.remove_at(i)

func _launch(owner: RacingCar, target: RacingCar, effect: String) -> void:
	var shot := _shot_visual(effect)
	shot.global_position = owner.global_position - owner.global_basis.z * 2.8 + Vector3.UP * 0.4
	shots.append({"node":shot,"owner":owner,"target":target,"effect":effect,"life":2.5})
	_notice(owner, "LANÇADO!", 1.0)

func _shot_visual(effect: String) -> Node3D:
	var shot := Node3D.new(); session.add_child(shot)
	_add_pixel_art(shot, "chicken" if effect == "chicken" else ("lock" if effect == "lock" else ("remote" if effect == "reverse" else "bricks")), true, .9)
	shot.scale = Vector3.ONE * 1.7
	_add_beacon(shot, _effect_color(effect), .65, -.25)
	return shot

func _update_shots(delta: float) -> void:
	for i in range(shots.size()-1,-1,-1):
		var shot: Dictionary = shots[i]; shot.life -= delta
		var node: Node3D = shot.node; var target: RacingCar = shot.target
		var hit := false
		if is_instance_valid(target) and not _finished(target):
			var aim := target.global_position + Vector3.UP * .4
			node.global_position = node.global_position.move_toward(aim, 85.0 * delta)
			if node.global_position.distance_to(aim) < 2.4:
				_hit(shot.owner,target,shot.effect,1.5 if shot.effect == "lock" else (2.5 if shot.effect == "chicken" else 3.4)); hit = true
		if hit or shot.life <= 0 or not is_instance_valid(target): node.queue_free(); shots.remove_at(i)

func _hit(attacker: RacingCar, target: RacingCar, effect: String, duration: float) -> void:
	var state: Dictionary = states[target]
	if int(state.shield) > 0:
		_sound("block", target.global_position)
		state.shield -= 1; state.blocks += 1
		if is_instance_valid(state.shield_node):
			state.shield_node.impact()
			if state.shield == 0: state.shield_node.get_tree().create_timer(.35).timeout.connect(state.shield_node.queue_free)
		_notice(target,"BLOQUEADO!",1.8); _notice(attacker,"ESCUDO BLOQUEOU!",1.5); _scatter(target, Color("ffd45a")); return
	if state.effect != "": return
	_sound(effect if effect in ["spring", "oil", "chicken", "toolbox", "lock", "slow", "reverse"] else "slow", target.global_position)
	states[attacker].hits += 1; state.hit_by += 1
	state.attackers[attacker] = int(state.attackers.get(attacker,0)) + 1
	if effect == "spring":
		target.apply_central_impulse(Vector3.UP * target.mass * 6.5); _spring_contact_visual(target); _notice(target,"BOING!",1.5)
	else:
		state.effect = effect; state.time = duration; target.set_meta("unfair_effect", "slow" if effect == "toolbox" else effect)
		_add_effect_visual(target, state, effect)
		if effect == "lock": target.linear_velocity *= 0.22
		if effect == "oil": state.slips += 1; target.apply_torque_impulse(Vector3.UP * target.mass * 0.25)
		_notice(target, "DERRAPOU!" if effect == "oil" else ("GALINHA NA DIREÇÃO!" if effect == "chicken" else ("FERRAMENTAS NA PISTA!" if effect == "toolbox" else ("DIREÇÃO INVERTIDA!" if effect == "reverse" else ("CARRO TRAVADO!" if effect == "lock" else "CARRO AVARIADO!")))), duration)
	if int(state.attackers[attacker]) == 2: _notice(target, "%s TE ACERTOU DUAS VEZES!" % _name(attacker),2.5)
	_notice(attacker, "ACERTOU %s!" % _name(target),1.8)
	_scatter(target, Color("e84331"))

func _add_shield(car: RacingCar, state: Dictionary) -> void:
	var shield := preload("res://scripts/unfair_shield_visual.gd").new()
	shield.name = "EnergyShield"; shield.golden = int(state.shield) > 1
	car.add_child(shield); state.shield_node = shield

func _clear_effect_visual(state: Dictionary) -> void:
	if is_instance_valid(state.effect_node): state.effect_node.queue_free()
	state.effect_node = null

func _add_effect_visual(car: RacingCar, state: Dictionary, effect: String) -> void:
	var visual := Node3D.new(); visual.name = "UnfairEffectVisual"; car.add_child(visual); state.effect_node = visual
	var art_key := "chicken" if effect == "chicken" else ("toolbox" if effect == "toolbox" else ("lock" if effect == "lock" else ("remote" if effect == "reverse" else ("oil" if effect == "oil" else ("spring" if effect == "spring" else "sticky")))))
	visual.position = Vector3(0, 1.25, 0)
	_add_pixel_art(visual, art_key, true, .95)
	if effect == "chicken":
		var wobble := create_tween().bind_node(visual).set_loops(); wobble.tween_property(visual,"rotation:z",.3,.15); wobble.tween_property(visual,"rotation:z",-.3,.15)
	elif effect == "reverse":
		var blink := create_tween().bind_node(visual).set_loops(); blink.tween_property(visual,"visible",false,.28); blink.tween_property(visual,"visible",true,.28)

func _scatter(car: RacingCar, color: Color) -> void:
	_scatter_at(car.global_position + Vector3.UP * .7, color)

func _scatter_at(origin: Vector3, color: Color) -> void:
	for i in range(5 if GameSelection.graphics_quality == 0 else 9):
		var piece := RacingGeometry.box(session, Vector3(.27,.18,.35), Vector3.ZERO, color); piece.global_position = origin
		var material := piece.material_override as StandardMaterial3D; material.emission_enabled = true; material.emission = color; material.emission_energy_multiplier = 1.6
		var end := piece.global_position + Vector3(rng.randf_range(-2,2),rng.randf_range(.5,2.0),rng.randf_range(-2,2))
		var tween := create_tween(); tween.set_parallel(true); tween.tween_property(piece,"global_position",end,.7); tween.tween_property(piece,"scale",Vector3.ZERO,.7); tween.chain().tween_callback(piece.queue_free)

func _effect_color(effect: String) -> Color:
	match effect:
		"chicken", "spring": return Color("ffe33f")
		"reverse", "oil": return Color("b573ff")
		"lock", "toolbox": return Color("ff533d")
		_: return Color("ffbd32")

func _add_beacon(parent: Node3D, color: Color, radius: float, height: float) -> void:
	var marker := Node3D.new(); marker.name = "PixelPowerMarker"; marker.position.y = height; parent.add_child(marker)
	for i in range(8):
		var angle := TAU * float(i) / 8.0
		var tile := RacingGeometry.box(marker, Vector3(.25,.12,.25), Vector3(cos(angle)*radius,0,sin(angle)*radius), color)
		tile.rotation.y = -angle
	var pulse := create_tween().bind_node(marker).set_loops(); pulse.tween_property(marker, "scale", Vector3.ONE * 1.12, .55); pulse.tween_property(marker, "scale", Vector3.ONE, .55)

func _sound(kind: String, at: Vector3) -> void:
	var audio := get_tree().get_first_node_in_group("brick_effect_audio")
	if audio: audio.play_effect(kind, at)

func _notice(car: RacingCar, message: String, seconds: float) -> void:
	if not notices.has(car): return
	notices[car].label.text = message; notices[car].time = seconds

func _update_huds(delta: float) -> void:
	for car in human_cars:
		var state: Dictionary = states[car]
		var item: String = state.item
		var item_line := "SEM PODER · PEGUE UMA CAIXA" if item == "" else "%s\n%s · %s" % [ITEM_NAMES[item], ITEM_DIRECTIONS[item], _key_hint("use_item" if car == human_cars[0] else "p2_use_item")]
		if state.shield > 0: item_line += "\nESCUDO: %d" % state.shield
		if state.time > 0: item_line += "\nEFEITO: %.1f s" % state.time
		huds[car].text = item_line
		notices[car].time = maxf(0.0,float(notices[car].time)-delta)
		if notices[car].time <= 0: notices[car].label.text = ""

func _key_hint(action: String) -> String:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey: return OS.get_keycode_string(event.physical_keycode).to_upper()
	return "BOTÃO"

func _cleanup_race() -> void:
	race_cleaned = true
	for hazard in hazards:
		if is_instance_valid(hazard.node): hazard.node.queue_free()
	hazards.clear()
	for shot in shots:
		if is_instance_valid(shot.node): shot.node.queue_free()
	shots.clear()
	for car in vehicles:
		if not is_instance_valid(car) or not states.has(car): continue
		var state: Dictionary = states[car]
		car.set_meta("unfair_effect", ""); state.effect = ""; state.time = 0.0
		_clear_effect_visual(state)
		if is_instance_valid(state.shield_node): state.shield_node.queue_free()
		state.shield_node = null; state.shield = 0

func _name(car: RacingCar) -> String:
	if human_cars.has(car):
		if human_cars.size() > 1: return session.player_names[human_cars.find(car)]
		return "VOCÊ"
	if "team_names" in controller: return controller.team_names[controller.cars.find(car)]
	return "PILOTO"

func rivalry_text() -> String:
	var titles := []
	for spec in [["hits", "MAIS DESLEAL"], ["hit_by", "MAIS ATINGIDO"], ["blocks", "MELHOR DEFESA"], ["slips", "REI DA DERRAPAGEM"]]:
		var best := 0; var winner: RacingCar
		for car in vehicles:
			var count: int = states[car][spec[0]]
			if count > best: best = count; winner = car
		if winner != null: titles.append("%s: %s (%d)" % [spec[1], _name(winner), best])
	return "\n".join(titles) if not titles.is_empty() else "NENHUM ATAQUE NESTA CORRIDA"
