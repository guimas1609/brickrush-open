extends SceneTree

var failures := 0
var checks := 0
var visual := false
const OUTPUT := "res://build/camera_color/"

func _initialize() -> void:
	call_deferred("run")

func frames(count: int) -> void:
	for i: int in range(count):
		await process_frame

func check(ok: bool, label: String) -> void:
	checks += 1
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok:
		failures += 1

func axis(value: float, device: int = 90) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = JOY_AXIS_RIGHT_X
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func mouse_button(rig: RacingCameras, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = pressed
	rig._input(event)

func mouse_move(rig: RacingCameras, amount: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = amount
	rig._input(event)

func capture(label: String) -> void:
	await frames(5)
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(OUTPUT + label + ".png") == OK, "print " + label)

func run() -> void:
	visual = "--visual" in OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	if visual:
		root.size = Vector2i(1600,900)
	for split: bool in [false,true]:
		var session: Node3D = load("res://scenes/modern_duel.tscn").instantiate()
		root.add_child(session)
		session.start_session("P16.2",split)
		session.car.driver.automated = true
		session.opponent.driver.automated = true
		if session.ai:
			session.ai.set_physics_process(false)
		for i: int in range(90):
			await physics_frame
		session.car.freeze = true
		session.opponent.freeze = true
		session.set_lens(false)
		var rig: RacingCameras = session.cameras
		rig.set_process(false)
		if split:
			session.opponent_cameras.set_process(false)
		DriverInput.bind_gamepad(90)
		axis(0.10)
		rig.update_look(1)
		check(rig.look_angles.length()<0.001,"zona morta do olhar")
		axis(1.0)
		rig.update_look(1)
		check(rig.look_angles.x < -1.8,"analógico direito olha para a direita")
		check(Input.get_action_strength("right")==0 and Input.get_action_strength("accelerate")==0,"olhar não acelera nem dirige")
		var center := InputEventJoypadButton.new()
		center.device = 90
		center.button_index = JOY_BUTTON_RIGHT_STICK
		center.pressed = true
		Input.parse_input_event(center)
		Input.flush_buffered_events()
		rig.update_look(1)
		check(rig.look_angles.length()<0.001,"clique do analógico centraliza")
		var center_release := center.duplicate() as InputEventJoypadButton
		center_release.pressed = false
		Input.parse_input_event(center_release)
		Input.flush_buffered_events()
		await frames(2)
		if split:
			session.opponent_cameras.update_look(1)
			check(session.opponent_cameras.look_angles.length()==0,"controle não muda olhar de J2")
		axis(0)
		rig.update_look(1)
		check(rig.look_angles.length()<0.001,"soltar analógico recentraliza")
		axis(-1.0,91)
		rig.update_look(1)
		check(rig.look_angles.length()<0.001,"ignora controle não selecionado")
		for view: int in range(3):
			rig.set_view(view)
			mouse_button(rig,true)
			mouse_move(rig,Vector2(210,-75))
			for i: int in range(30):
				rig._process(1.0/60.0)
			check(rig.mouse_looking and rig.look_angles.x < -0.6 and rig.look_angles.y > 0.2,"mouse olha ao redor na vista %d" % view)
			if split:
				mouse_button(session.opponent_cameras,true)
				check(not session.opponent_cameras.mouse_looking,"mouse permanece exclusivo de J1")
			if visual:
				await capture(("split" if split else "single")+"_look%d" % view)
			mouse_move(rig,Vector2(50000,50000))
			rig._process(1)
			check(absf(rig.look_angles.x)<=1.921 and absf(rig.look_angles.y)<=0.651,"limites do olhar")
			check(rig.chase.position.y >= session.car.position.y+0.34 and rig.distant.position.y >= session.car.position.y+0.34,"órbita externa não desce sob o asfalto plano")
			mouse_button(rig,false)
			rig.update_look(1)
			check(not rig.mouse_looking and rig.look_angles.length()<0.001 and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED,"soltar mouse libera cursor e centraliza")
		mouse_button(rig,true)
		paused = true
		check(not rig.mouse_looking and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED,"pausa libera mouse")
		paused = false
		mouse_button(rig,true)
		rig._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		check(not rig.mouse_looking,"perder foco libera mouse")
		mouse_button(rig,true)
		rig.reset_feedback()
		check(not rig.mouse_looking and rig.look_angles==Vector2.ZERO,"restauração centraliza olhar")
		mouse_button(rig,true)
		rig.set_view(1)
		check(not rig.mouse_looking,"troca de câmera libera mouse")
		axis(1)
		DriverInput.bind_gamepad(-1)
		rig.update_look(1)
		check(rig.look_angles.length()<0.001,"desconectar controle libera olhar")
		var wall := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(6,4,0.2)
		shape.shape = box
		wall.add_child(shape)
		session.add_child(wall)
		wall.global_position = session.car.global_transform * Vector3(0,1,2.5)
		await physics_frame
		await physics_frame
		rig.set_view(1)
		rig.reset_feedback()
		rig._process(1)
		var camera_local: Vector3 = session.car.global_transform.affine_inverse() * rig.chase.global_position
		check(camera_local.z < 2.5,"obstáculo limita a distância da câmera")
		wall.queue_free()
		await frames(3)
		var env: Environment = session.warm_grade.environment
		var brightness := env.adjustment_brightness
		var contrast := env.adjustment_contrast
		var probe_count: int = session.lighting_pass.probes.size()
		session.set_warm(false)
		check(env.adjustment_color_correction==session.warm_grade.original_texture,"F6 restaura curva original")
		if visual:
			for view: int in range(3):
				rig.set_view(view)
				if split:
					session.opponent_cameras.set_view(view)
					session.opponent_cameras._process(1)
				for i: int in range(60):
					rig._process(1.0/60.0)
				for warm: bool in [false,true]:
					session.set_warm(warm)
					await capture(("split" if split else "single")+("_warm" if warm else "_neutral")+str(view))
		session.set_warm(true)
		check(env.adjustment_color_correction==session.warm_grade.texture,"curva quente ativa")
		check(env.adjustment_saturation > session.warm_grade.original_saturation,"saturação moderadamente maior")
		check(env.adjustment_brightness==brightness and env.adjustment_contrast==contrast and session.lighting_pass.probes.size()==probe_count,"cor não altera exposição, contraste ou orçamento de reflexos")
		session.set_review(false)
		check(env.adjustment_color_correction==session.warm_grade.texture,"comparação de luz preserva filtro")
		session.queue_free()
		await frames(5)
	print("CAMERA_COLOR_RESULT checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
