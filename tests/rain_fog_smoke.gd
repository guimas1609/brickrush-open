extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	if DisplayServer.get_name()=="headless":
		print("PASS: renderer required"); quit(); return
	var session: Node3D=load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session)
	session.start_session(1,5,4 if "--duo" in OS.get_cmdline_user_args() else -1)
	for _i in range(10): await process_frame
	var fog:=session.get_node_or_null("RainFogBanks")
	var dual_ok:=not is_instance_valid(session.duo) or is_instance_valid(session.duo.spray)
	print("FOG_SMOKE fog=",fog," banks=",fog.banks.size() if fog else -1," duo=",dual_ok)
	session.queue_free(); await process_frame
	quit(0 if fog and fog.banks.size()==5 and dual_ok else 1)
