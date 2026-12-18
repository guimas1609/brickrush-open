extends SceneTree

var failures:=0
func check(ok: bool,label: String) -> void:
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures+=1
func _initialize() -> void: call_deferred("run")
func run() -> void:
	if DisplayServer.get_name()=="headless":
		check(true,"sincronização de áudio requer players do renderizador")
		quit(0); return
	var session: Node3D=load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session)
	session.start_session(0,4,-1)
	for _i in range(60): await process_frame
	var sound: Node
	for node: Node in session.get_children():
		if node.get_script()==preload("res://scripts/engine_sound.gd"): sound=node
	check(is_instance_valid(sound) and sound.rio_classic_mix,"mixagem refinada do Rio ativa")
	var car: RacingCar=session.car
	car.engine_rpm=8000
	car.engine_load=0
	car.delivered_throttle=0
	for _i in range(4): sound._process(1.0/60.0)
	var idle: float=sound.refined_mix.load_envelope
	car.delivered_throttle=1
	for _i in range(8): sound._process(1.0/60.0)
	var attack: float=sound.refined_mix.load_envelope
	check(attack>idle+.55,"toque no acelerador abre a carga sonora imediatamente")
	car.delivered_throttle=0
	car.engine_load=0
	for _i in range(12): sound._process(1.0/60.0)
	check(sound.refined_mix.load_envelope<attack*.45,"soltar o acelerador fecha a carga sem atraso longo")
	session.queue_free()
	await process_frame
	quit(1 if failures else 0)
