extends SceneTree

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var controls: Array = []
	var address := OS.get_environment("BRICK_ROOM_URL")
	if address.is_empty(): address="http://127.0.0.1:18765"
	for i in 6:
		var lobby=load("res://scripts/online_lobby.gd").new(); root.add_child(lobby); controls.append(lobby)
		lobby.address.text=address; lobby.nickname.text="Piloto %d" % (i+1)
	controls[0]._create_room()
	var deadline := Time.get_ticks_msec()+15000
	while controls[0].peer_id.is_empty() and Time.get_ticks_msec()<deadline: await process_frame
	if controls[0].peer_id.is_empty(): print("ONLINE_CONNECT_DEBUG ", controls[0].message.text, " code=",controls[0].room_code)
	assert(not controls[0].peer_id.is_empty(),"Anfitrião deve criar a sala")
	for i in range(1,6):
		controls[i].code_entry.text=controls[0].room_code; controls[i]._join_room()
	while Time.get_ticks_msec()<deadline:
		var all_joined := true
		for lobby in controls:
			if not lobby.player_list.text.contains("6 / 15"): all_joined=false
		if all_joined: break
		await process_frame
	for lobby in controls: assert(lobby.player_list.text.contains("6 / 15"),"Seis clientes devem ver a mesma sala")
	for lobby in controls: lobby._toggle_ready()
	while Time.get_ticks_msec()<deadline:
		var all_ready := true
		for lobby in controls:
			if lobby.player_list.text.count("✓") != 6: all_ready=false
		if all_ready: break
		await process_frame
	for lobby in controls: assert(lobby.player_list.text.count("✓") == 6,"Todos devem ver os seis jogadores prontos")
	if OS.get_environment("BRICK_RACE_TEST") == "1":
		var received := [0,0,0,0,0,0]
		for i in controls.size():
			var player_index := i
			controls[i].remote_pose_received.connect(func(_data: Dictionary): received[player_index] += 1)
		controls[0].socket.send_text(JSON.stringify({"type":"start"}))
		while Time.get_ticks_msec()<deadline:
			var started := true
			for lobby in controls:
				if lobby.race_id.is_empty(): started=false
			if started: break
			await process_frame
		for lobby in controls: assert(not lobby.race_id.is_empty(),"Todos devem receber a largada")
		for i in controls.size(): controls[i].send_pose(Vector3(i*5,0,10),Quaternion.IDENTITY,Vector3(0,0,-12))
		while Time.get_ticks_msec()<deadline:
			var done := true
			for n in received:
				if n<5: done=false
			if done: break
			await process_frame
		for n in received: assert(n==5,"Cada jogador deve receber a posição dos outros cinco")
		print("ONLINE_RACE_RELAY_OK")
	controls[0]._disconnect()
	while Time.get_ticks_msec()<deadline and not controls[1].player_list.text.contains("5 / 15"): await process_frame
	assert(controls[1].player_list.text.contains("5 / 15") and controls[1].player_list.text.contains("ANFITRIÃO"))
	print("ONLINE_SIX_CLIENTS_OK")
	quit()
