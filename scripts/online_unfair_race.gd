extends "res://scripts/unfair_race.gd"

# The race host runs the same power simulation used offline. Other peers send
# inputs and render its snapshots while retaining control of their own cars.
var send_clock := 0.0
var replicas: Dictionary = {}

func _ready() -> void:
	super()
	controller.lobby.power_message.connect(_on_power_message)

func _physics_process(delta: float) -> void:
	if controller.is_host:
		if controller.phase != "racing":
			if controller.phase == "finished" and not race_cleaned: _cleanup_race()
			return
		super(delta)
		send_clock += delta
		if send_clock >= 0.1:
			send_clock = fmod(send_clock, 0.1)
			_send_snapshot()
		return
	if controller.phase == "finished":
		if not race_cleaned: _cleanup_race()
		for node in replicas.values(): node.queue_free()
		replicas.clear()
		_update_huds(delta)
		return
	if controller.phase != "racing": return
	if not controller.finished:
		if Input.is_action_just_pressed("discard_item"): _send_input("discard")
		elif Input.is_action_just_pressed("use_item"): _send_input("use")
	for box in boxes:
		if box.node.visible: box.node.rotate_y(delta * 1.2)
	_update_huds(delta)

func _send_input(action: String) -> void:
	controller.lobby.send_power({"type": "power_input", "action": action})

func _is_ai(car: RacingCar) -> bool:
	return controller.bots.has(car)

func _hit(attacker: RacingCar, target: RacingCar, effect: String, duration: float) -> void:
	var previous_hits: int = states[target].hit_by
	super(attacker, target, effect, duration)
	if states[target].hit_by != previous_hits:
		states[target]["last_hit"] = effect

func _send_snapshot() -> void:
	var cars: Array = []
	for id in controller.power_cars:
		var state: Dictionary = states[controller.power_cars[id]]
		cars.append([id, state.item, state.shield, state.effect, state.time, state.hit_by, state.get("last_hit", "")])
	var visible_boxes: Array = []
	for box in boxes: visible_boxes.append(box.node.visible)
	var props: Array = []
	for hazard in hazards: props.append(_prop(hazard.node, "hazard", hazard.item))
	for shot in shots: props.append(_prop(shot.node, "shot", shot.effect))
	controller.lobby.send_power({"type": "power_state", "cars": cars, "boxes": visible_boxes, "props": props})

func _prop(node: Node3D, kind: String, item: String) -> Array:
	var position := node.global_position
	return [str(node.get_instance_id()), kind, item, position.x, position.y, position.z]

func _on_power_message(message: Dictionary) -> void:
	if controller.phase != "racing": return
	if controller.is_host and message.type == "power_input":
		var car: RacingCar = controller.power_cars.get(message.get("id"))
		if not is_instance_valid(car) or _finished(car): return
		if message.action == "use": _use(car)
		else: states[car].item = ""
	elif not controller.is_host and message.type == "power_state":
		for row in message.cars:
			if row is Array and row.size() == 7: _apply_car(row)
		for i in mini(boxes.size(), message.boxes.size()):
			boxes[i].node.visible = message.boxes[i] == true
		_apply_props(message.props)

func _apply_car(row: Array) -> void:
	var car: RacingCar = controller.power_cars.get(str(row[0]))
	if not is_instance_valid(car): return
	var state: Dictionary = states[car]
	var item := str(row[1])
	var effect := str(row[3])
	if effect not in ["", "slow", "lock", "chicken", "reverse", "oil", "toolbox"]: return
	var shield := clampi(int(row[2]), 0, 2)
	if shield != state.shield:
		if is_instance_valid(state.shield_node): state.shield_node.queue_free()
		state.shield = shield
		if shield > 0: _add_shield(car, state)
	if state.effect != effect:
		_clear_effect_visual(state)
		if not effect.is_empty(): _add_effect_visual(car, state, effect)
		car.set_meta("unfair_effect", "slow" if effect == "toolbox" else effect)
	if car == session.car and not controller.authoritative and int(row[5]) > int(state.hit_by):
		match str(row[6]):
			"spring":
				car.apply_central_impulse(Vector3.UP * car.mass * 6.5)
				_spring_contact_visual(car)
			"lock": car.linear_velocity *= 0.22
			"oil": car.apply_torque_impulse(Vector3.UP * car.mass * 0.25)
	state.item = item if ITEM_NAMES.has(item) else ""
	state.effect = effect
	state.time = clampf(float(row[4]), 0.0, 5.0)
	state.hit_by = int(row[5])

func _apply_props(props: Array) -> void:
	var visible: Dictionary = {}
	for row in props:
		if not row is Array or row.size() != 6: continue
		var key := str(row[0])
		var kind := str(row[1])
		var item := str(row[2])
		var position := Vector3(float(row[3]), float(row[4]), float(row[5]))
		if not position.is_finite(): continue
		if not replicas.has(key):
			if kind == "hazard" and item in ["oil", "bricks", "gold_bricks", "spring", "toolbox"]:
				replicas[key] = _hazard_visual(item)
			elif kind == "shot" and item in ["slow", "lock", "reverse", "chicken"]:
				replicas[key] = _shot_visual(item)
			else: continue
		replicas[key].global_position = position
		visible[key] = true
	for key in replicas.keys():
		if visible.has(key): continue
		replicas[key].queue_free()
		replicas.erase(key)
