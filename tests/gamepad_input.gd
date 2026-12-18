extends SceneTree

var failures := 0
const DEVICE := 90 # Synthetic device: never sends input to physical hardware.

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok:
		failures += 1

func axis(index: int, value: float, device: int = DEVICE) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = index
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func button(index: int, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = DEVICE
	event.button_index = index
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func run() -> void:
	DriverInput.configure()
	print("PHYSICAL_CONTROLLERS ", Input.get_connected_joypads())
	for device: int in Input.get_connected_joypads():
		print("PAD ", device, " ", Input.get_joy_name(device), " mapped=", Input.is_joy_known(device))
	DriverInput.bind_gamepad(DEVICE)
	var p1 := DriverInput.new()
	var p2 := DriverInput.new()
	p2.action_prefix = "p2_"
	root.add_child(p1)
	root.add_child(p2)
	p1.set_physics_process(false)
	p2.set_physics_process(false)
	axis(JOY_AXIS_LEFT_X, 0.10)
	p1._physics_process(1.0)
	check(is_zero_approx(p1.steering), "zona morta evita direção involuntária")
	axis(JOY_AXIS_LEFT_X, -0.5)
	p1._physics_process(1.0)
	check(p1.steering > 0.1 and p1.steering < 0.8, "analógico à esquerda tem direção progressiva correta")
	axis(JOY_AXIS_LEFT_X, 1.0)
	p1._physics_process(1.0)
	check(is_equal_approx(p1.steering, -1), "analógico à direita não inverte o volante")
	axis(JOY_AXIS_LEFT_X, 0)
	axis(JOY_AXIS_TRIGGER_RIGHT, 0.5)
	p1._physics_process(1.0)
	check(p1.throttle > 0.3 and p1.throttle < 0.65, "RT oferece aceleração analógica")
	axis(JOY_AXIS_TRIGGER_LEFT, 0.7)
	p1._physics_process(1.0)
	check(p1.brake > 0.5 and p1.brake < 0.9, "LT oferece freio analógico")
	p2._physics_process(1.0)
	check(p2.throttle == 0 and p2.brake == 0 and p2.steering == 0, "controle não comanda jogador 2")
	axis(JOY_AXIS_TRIGGER_RIGHT, 0)
	axis(JOY_AXIS_TRIGGER_LEFT, 0)
	axis(JOY_AXIS_LEFT_X, -1, DEVICE + 1)
	p1._physics_process(1.0)
	check(p1.steering == 0, "controle não selecionado é ignorado")
	for binding: Array in [[JOY_BUTTON_A, "camera"], [JOY_BUTTON_Y, "reset_car"], [JOY_BUTTON_START, "pause"], [JOY_BUTTON_X, "wipe_lens"]]:
		button(binding[0], true)
		check(Input.is_action_pressed(binding[1]), "botão mapeado: " + binding[1])
		button(binding[0], false)
		check(not Input.is_action_pressed(binding[1]), "soltar botão: " + binding[1])
	var count_before := InputMap.action_get_events("accelerate").size()
	DriverInput.bind_gamepad(DEVICE)
	check(InputMap.action_get_events("accelerate").size() == count_before, "configuração repetida não duplica entradas")
	axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	DriverInput.bind_gamepad(-1)
	p1._physics_process(1.0)
	check(p1.throttle == 0 and not Input.is_action_pressed("accelerate"), "desconectar libera acelerador")
	var has_keyboard := false
	for event: InputEvent in InputMap.action_get_events("accelerate"):
		has_keyboard = has_keyboard or event is InputEventKey
	check(has_keyboard, "teclado preservado após desconectar")
	Input.action_press("p2_accelerate")
	p2._physics_process(1.0)
	check(p2.throttle == 1 and p1.throttle == 0, "setas continuam independentes")
	Input.action_release("p2_accelerate")
	# Let just-pressed flags from the isolated button tests expire before a
	# real session starts consuming pause/camera actions.
	for tick: int in range(3):
		await process_frame
	var session: Node3D = load("res://scenes/lens_lab.tscn").instantiate()
	root.add_child(session)
	session.start_session("P16.1", true)
	DriverInput.bind_gamepad(DEVICE)
	for tick: int in range(60):
		await physics_frame
	axis(JOY_AXIS_TRIGGER_RIGHT, 0.5)
	for tick: int in range(30):
		await physics_frame
	check(session.car.driver.throttle > 0.3 and session.opponent.driver.throttle == 0, "RT pilota somente J1 na cena completa")
	axis(JOY_AXIS_TRIGGER_RIGHT, 0)
	var before_camera: int = session.cameras.view_index
	var second_camera: int = session.opponent_cameras.view_index
	button(JOY_BUTTON_A, true)
	await process_frame
	await process_frame
	button(JOY_BUTTON_A, false)
	check(session.cameras.view_index == (before_camera + 1) % 3 and session.opponent_cameras.view_index == second_camera, "A alterna somente câmera J1")
	for lens: CanvasLayer in session.lenses:
		lens.spawn_drop()
	button(JOY_BUTTON_X, true)
	await process_frame
	await process_frame
	button(JOY_BUTTON_X, false)
	check(session.lenses[0].drops[0].life == 0 and session.lenses[1].drops[0].life > 0, "X limpa somente lente J1")
	button(JOY_BUTTON_START, true)
	await process_frame
	await process_frame
	button(JOY_BUTTON_START, false)
	check(paused, "Start pausa a sessão")
	await process_frame
	button(JOY_BUTTON_START, true)
	await process_frame
	await process_frame
	button(JOY_BUTTON_START, false)
	check(not paused, "Start também retoma a sessão")
	session.queue_free()
	await process_frame
	DriverInput.refresh_gamepad()
	print("GAMEPAD_RESULT failures=", failures)
	quit(0 if failures == 0 else 1)
