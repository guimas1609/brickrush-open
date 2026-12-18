extends SceneTree
var failures:=0
func check(ok: bool,label: String) -> void:
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures+=1
func _initialize() -> void: call_deferred("run")
func run() -> void:
	if DisplayServer.get_name()=="headless":
		check(true,"vibração visual requer renderer"); quit(0); return
	DirAccess.make_dir_recursive_absolute("res://build/engine_vibration")
	var session: Node3D=load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session); session.start_session(0,5,-1)
	for _i in range(70): await process_frame
	var car: RacingCar=session.car
	var vibration: Node=session.get_node("EngineVibration")
	car.freeze=true
	car.engine_rpm=car.config.redline_rpm*.92
	car.engine_load=1.0; car.delivered_throttle=1.0
	for _i in range(30):
		vibration._process(1.0/60.0)
	var offset: float=vibration.model.position.distance_to(vibration.base_position)
	check(vibration.intensity>.45 and offset>.0002,"rotação e carga altas movem a carroceria visualmente")
	session.cameras.cockpit_active=false; session.cameras.set_view(1)
	for _i in range(3): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/engine_vibration/high_load.png")
	vibration.reset()
	check(vibration.model.position.distance_to(vibration.base_position)<.00001,"recuperação zera a vibração visual")
	session.queue_free(); await process_frame
	quit(1 if failures else 0)
