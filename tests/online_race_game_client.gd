extends SceneTree

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var host := "host" in OS.get_cmdline_user_args()
	var total := int(OS.get_environment("BRICK_TEST_PLAYERS"))
	var bot_count := int(OS.get_environment("BRICK_TEST_BOTS"))
	if total < 2: total=2
	var label := "Anfitriao" if host else OS.get_cmdline_user_args()[0]
	var lobby=load("res://scripts/online_lobby.gd").new(); root.add_child(lobby)
	var start_info: Array = []
	lobby.race_started.connect(func(info): start_info.append(info))
	var test_url:=OS.get_environment("BRICK_TEST_URL")
	lobby.address.text=test_url if not test_url.is_empty() else "http://127.0.0.1:18765"; lobby.nickname.text=label
	var deadline:=Time.get_ticks_msec()+60000
	var file_path := OS.get_environment("BRICK_TEST_ROOM_FILE")
	if file_path.is_empty(): file_path = "res://build/online_test_room_code.txt"
	if host:
		lobby._create_room()
		while lobby.room_code.is_empty() and Time.get_ticks_msec()<deadline: await process_frame
		assert(not lobby.room_code.is_empty(),"Host precisa criar sala")
		while lobby.room_state.get("owner", "") != lobby.peer_id and Time.get_ticks_msec()<deadline: await process_frame
		assert(lobby.room_state.get("owner", "") == lobby.peer_id, "O anfitrião deve ser confirmado antes de publicar o código")
		var file:=FileAccess.open(file_path,FileAccess.WRITE); file.store_string(lobby.room_code); file.close()
	else:
		while not FileAccess.file_exists(file_path) and Time.get_ticks_msec()<deadline: await process_frame
		var file:=FileAccess.open(file_path,FileAccess.READ); assert(file!=null); lobby.code_entry.text=file.get_as_text().strip_edges(); file.close(); lobby._join_room()
	while not lobby.player_list.text.contains("%d / 15" % total) and Time.get_ticks_msec()<deadline: await process_frame
	assert(lobby.player_list.text.contains("%d / 15" % total),"Todos devem entrar na sala")
	var unfair := OS.get_environment("BRICK_TEST_UNFAIR") == "1"
	var contacts := OS.get_environment("BRICK_TEST_CONTACTS") == "1"
	var host_physics := OS.get_environment("BRICK_TEST_HOST_PHYSICS") == "1"
	if contacts or host_physics:
		if host: lobby.socket.send_text(JSON.stringify({"type": "ghost", "enabled": false}))
		var rules_deadline := Time.get_ticks_msec() + 3000
		while lobby.room_state.get("ghost", true) and Time.get_ticks_msec() < rules_deadline: await process_frame
		assert(not lobby.room_state.get("ghost", true), lobby.message.text)
	if unfair:
		if host: lobby.unfair_toggle.button_pressed = true
		while not lobby.room_state.get("unfair", false) and Time.get_ticks_msec() < deadline: await process_frame
		assert(lobby.room_state.get("unfair", false), "A regra Desleal deve chegar aos dois clientes")
	if bot_count > 0:
		if host:
			var selection_for_icon := root.get_node("GameSelection")
			selection_for_icon.selected_car = selection_for_icon.index_for("p16lego")
			selection_for_icon.garage_saved = true
			selection_for_icon.garage_icon_path = ProjectSettings.globalize_path("res://assets/ui/previews/cars/p16lego.png")
			selection_for_icon.garage_roof_accessory = 1
			selection_for_icon.garage_fire = true
			lobby.bot_picker.select(bot_count)
			lobby.weather_picker.select(1)
			lobby._send_options()
		while (int(lobby.room_state.get("bots", 0)) != bot_count or lobby.room_state.get("weather", "sun") != "rain") and Time.get_ticks_msec()<deadline: await process_frame
		assert(int(lobby.room_state.get("bots", 0)) == bot_count and lobby.room_state.get("weather", "sun") == "rain", "Todos devem receber bots e clima")
	lobby._toggle_ready()
	while lobby.player_list.text.count("✓")<total and Time.get_ticks_msec()<deadline: await process_frame
	assert(lobby.player_list.text.count("✓")==total,"Todos devem estar prontos")
	if lobby.room_state.get("owner", "") == lobby.peer_id: lobby._start_race()
	while start_info.is_empty() and Time.get_ticks_msec()<deadline: await process_frame
	assert(not start_info.is_empty(),"Ambos devem receber a largada")
	lobby.hide()
	var selection=root.get_node("GameSelection")
	selection.online_lobby=lobby; selection.online_race_info=start_info[0]; selection.selected_mode="online"; selection.selected_map="rio"; selection.selected_weather=str(start_info[0].get("weather", "sun")); selection.selected_car=selection.index_for("p16lego"); selection.launched_from_menu=true
	var session=load("res://scenes/cristo_technic.tscn").instantiate(); root.add_child(session)
	while not session.started and Time.get_ticks_msec()<deadline: await process_frame
	var manager=session.get_node_or_null("OnlineRaceTest")
	assert(manager!=null and manager.remote_cars.size()==total-1+(0 if host else bot_count),"Cada cliente deve montar todos os carros remotos")
	if host_physics and not host and OS.get_environment("BRICK_TEST_POSE_DELAY") == "1":
		var physics = manager.host_physics
		lobby.host_physics_message.disconnect(physics._receive)
		lobby.host_physics_message.connect(func(snapshot: Dictionary):
			if snapshot.type == "race_state" and int(snapshot.seq) % 3 == 0: return
			await create_timer(0.07).timeout
			if is_instance_valid(physics): physics._receive(snapshot))
	assert(manager.bots.size()==(bot_count if host else 0), "Somente o anfitrião simula bots")
	if bot_count > 0 and not host:
		var host_id := str(start_info[0].get("owner", ""))
		var remote: Node = manager.remote_cars.get(host_id)
		var has_fire_only := false
		for child in remote.vehicle.get_children():
			if child.get_script() == load("res://scripts/garage_cosmetics.gd"):
				has_fire_only = not child.has_node("GarageIcon") and not child.has_node("RoofAccessory") and child.flames.size() == 8
		assert(has_fire_only, "O convidado deve ver apenas o fogo do anfitrião")
	while not manager.started and Time.get_ticks_msec()<deadline: await process_frame
	assert(manager.started,"Contagem deve liberar carro")
	session.car.driver.automated=true; session.car.driver.throttle=.6
	while Time.get_ticks_msec()<deadline:
		var all_received := true
		if host_physics and host:
			all_received = not manager.host_physics.commands.is_empty()
		else:
			for remote in manager.remote_cars.values():
				if remote.last_sequence<=2: all_received=false
		if all_received: break
		await process_frame
	if not (host_physics and host):
		for remote in manager.remote_cars.values(): assert(remote.last_sequence>2,"Carros remotos devem receber posições reais")
	if host_physics and host and OS.get_environment("BRICK_TEST_LOAD") == "1":
		var frame_times: Array[float] = []
		var previous_tick := Time.get_ticks_usec()
		for frame in 360:
			await physics_frame
			var tick := Time.get_ticks_usec()
			frame_times.append((tick - previous_tick) / 1000.0)
			previous_tick = tick
		frame_times.sort()
		print("ONLINE_JOLT_LOAD cars=", manager.host_physics.cars.size(), " p95_ms=", frame_times[341], " median_ms=", frame_times[180], " snapshots=", manager.host_physics.sequence)
		quit()
		return
	if host_physics and OS.get_environment("BRICK_TEST_STEERING") == "1":
		# Run both matching cars from synchronized, separated lanes so contacts do
		# not affect the steering latency comparison.
		var metrics_path := OS.get_environment("BRICK_TEST_STEERING_FILE")
		if metrics_path.is_empty(): metrics_path = ProjectSettings.globalize_path("res://build/online_steering_metrics.json")
		var host_metrics_path := metrics_path + ".host"
		var guest_metrics_path := metrics_path + ".guest"
		if host:
			if FileAccess.file_exists(host_metrics_path): DirAccess.remove_absolute(host_metrics_path)
			if FileAccess.file_exists(guest_metrics_path): DirAccess.remove_absolute(guest_metrics_path)
		var car = session.car
		var pose: Transform3D = manager._grid_pose(0)
		var lane := 2.8 if host else -2.8
		pose.origin += pose.basis.x * lane
		var server_clock := func(): return Time.get_unix_time_from_system() * 1000.0 + float(lobby.pose_clock_offset_ms)
		var launch: float = float(manager.info.start_at) + 4000.0
		var setup_at := launch - 500.0
		while float(server_clock.call()) < setup_at and Time.get_ticks_msec() < deadline: await process_frame
		assert(Time.get_ticks_msec() < deadline, "O posicionamento sincronizado deve ocorrer")
		car.driver.automated = true
		car.driver.throttle = 0.0
		car.driver.brake = 0.0
		car.driver.handbrake = 0.0
		car.driver.steering = 0.0
		car.freeze = true
		car.reset_to(pose)
		car.global_transform = pose
		car.reset_requested = false
		car.freeze = true
		if host:
			var guest_id: String = start_info[0].players[1].id
			var guest_car = manager.host_physics.cars[guest_id]
			var guest_pose: Transform3D = pose
			guest_pose.origin += pose.basis.x * -5.6
			guest_car.reset_to(guest_pose)
			guest_car.global_transform = guest_pose
			guest_car.reset_requested = false
		# Both processes release their local car on the same server clock tick.
		while float(server_clock.call()) < launch and Time.get_ticks_msec() < deadline: await process_frame
		assert(Time.get_ticks_msec() < deadline, "A largada sincronizada de direção deve ocorrer")
		car.freeze = false
		car.driver.throttle = 0.6
		car.linear_velocity = -pose.basis.z * 12.0
		if host:
			var guest_id: String = start_info[0].players[1].id
			var guest_car = manager.host_physics.cars[guest_id]
			guest_car.freeze = false
			guest_car.driver.throttle = 0.6
			guest_car.linear_velocity = -guest_car.global_basis.z * 12.0
		var starting_speed: float = car.linear_velocity.length()
		for _i in 12: await physics_frame
		var yaw_start: float = car.global_basis.get_euler().y
		car.driver.steering = 1.0
		var first_ticks := 0
		var first_response := -1
		var first_yaw := 0.0
		var first_sign := signf(car.driver.steering)
		var previous_yaw := yaw_start
		var signed_yaw_streak := 0
		var longest_signed_yaw_streak := 0
		for _i in 36:
			await physics_frame
			first_ticks += 1
			var current_yaw: float = car.global_basis.get_euler().y
			var yaw_step := wrapf(current_yaw - previous_yaw, -PI, PI)
			var yaw_first := wrapf(current_yaw - yaw_start, -PI, PI)
			if first_response < 0 and absf(car.angular_velocity.y) > 0.025: first_response = first_ticks
			if first_sign != 0.0 and yaw_step * first_sign > 0.00001:
				signed_yaw_streak += 1
				longest_signed_yaw_streak = maxi(longest_signed_yaw_streak, signed_yaw_streak)
			else: signed_yaw_streak = 0
			previous_yaw = current_yaw
			first_yaw = yaw_first
		car.driver.steering = -1.0
		var reverse_ticks := 0
		var reverse_response := -1
		var reverse_yaw := 0.0
		var reverse_deadline := Time.get_ticks_msec() + 5000
		while reverse_ticks < 48 and Time.get_ticks_msec() < reverse_deadline:
			await physics_frame
			reverse_ticks += 1
			var yaw_reverse := wrapf(car.global_basis.get_euler().y - yaw_start, -PI, PI)
			if reverse_response < 0 and car.angular_velocity.y * (1.0 if first_yaw >= 0.0 else -1.0) < -0.025:
				reverse_response = reverse_ticks
			reverse_yaw = yaw_reverse
		var role_metrics := {"onset_ticks": first_response, "reversal_ticks": reverse_response,
			"sustained_yaw": first_yaw, "reversal_yaw": reverse_yaw,
			"starting_speed": starting_speed, "signed_yaw_streak": longest_signed_yaw_streak}
		print("ONLINE_STEERING_DIAGNOSTIC role=", label, " onset_ticks=", first_response,
			" reversal_ticks=", reverse_response, " sustained_yaw=", first_yaw,
			" reversal_yaw=", reverse_yaw, " signed_streak=", longest_signed_yaw_streak,
			" starting_speed=", starting_speed, " speed=", car.linear_velocity.length())
		assert(first_response > 0, "A direção sustentada deve produzir resposta de guinada")
		assert(reverse_response > 0, "A inversão da direção deve inverter a guinada")
		assert(longest_signed_yaw_streak >= 8, "A curva deve manter pelo menos oito ticks consecutivos de guinada no sentido comandado")
		var metric_file := FileAccess.open(host_metrics_path if host else guest_metrics_path, FileAccess.WRITE)
		assert(metric_file != null, "Criar arquivo de métricas de direção")
		metric_file.store_string(JSON.stringify(role_metrics)); metric_file.close()
		if host:
			while not FileAccess.file_exists(guest_metrics_path) and Time.get_ticks_msec() < deadline: await process_frame
			assert(FileAccess.file_exists(guest_metrics_path), "O convidado deve publicar as métricas de direção")
			var guest_file := FileAccess.open(guest_metrics_path, FileAccess.READ)
			var guest_metrics: Dictionary = JSON.parse_string(guest_file.get_as_text()); guest_file.close()
			assert(int(guest_metrics.onset_ticks) <= int(first_response) + 2,
				"Início da direção do convidado deve ficar até dois ticks do anfitrião: %s vs %s" % [guest_metrics.onset_ticks, first_response])
			assert(int(guest_metrics.reversal_ticks) <= int(reverse_response) + 2,
				"Inversão da direção do convidado deve ficar até dois ticks do anfitrião: %s vs %s" % [guest_metrics.reversal_ticks, reverse_response])
			assert(absf(float(guest_metrics.starting_speed) - starting_speed) <= 0.5,
				"As velocidades iniciais devem ser comparáveis: %s vs %s" % [guest_metrics.starting_speed, starting_speed])
		print("ONLINE_STEERING_OK role=", label, " onset_ticks=", first_response,
			" reversal_ticks=", reverse_response, " sustained_yaw=", first_yaw,
			" reversal_yaw=", reverse_yaw, " signed_streak=", longest_signed_yaw_streak,
			" starting_speed=", starting_speed, " speed=", car.linear_velocity.length())
		if not host and OS.get_environment("BRICK_CAPTURE") == "1":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://build/online_steering_%s.png" % ("host" if host else "guest"))
		quit()
		return
	if host_physics:
		assert(manager.authoritative and manager.contacts == null)
		var physics = manager.host_physics
		var scenario := OS.get_environment("BRICK_TEST_IMPACT")
		var grid: Transform3D = manager._grid_pose(0)
		grid.origin += grid.basis.x * 2.5 + Vector3.UP * 0.35
		session.car.driver.throttle = 0.0
		if host:
			var guest_id: String = start_info[0].players[1].id
			var other = physics.cars[guest_id]
			var left := grid
			var right := grid
			var axis := -grid.basis.z if scenario == "rear" else grid.basis.x
			var spacing := 5.0 if scenario == "rear" else 3.0
			if scenario == "sustained": spacing = 1.3
			left.origin -= axis * spacing
			right.origin += axis * spacing
			session.car.reset_to(left)
			other.reset_to(right)
			await physics_frame
			await physics_frame
			session.car.linear_velocity = axis * (38.0 if scenario == "fast" else (24.0 if scenario == "rear" else (2.0 if scenario == "sustained" else 12.0)))
			other.linear_velocity = axis * (4.0 if scenario == "rear" else (-38.0 if scenario == "fast" else (0.0 if scenario == "sustained" else -12.0)))
		var hit := func(): return physics.impacts[lobby.peer_id].seq if host else physics.last_impact
		if scenario == "sustained":
			var peak_y := 0.0
			for frame in 90:
				await physics_frame
				peak_y = maxf(peak_y, session.car.linear_velocity.y)
			assert(peak_y < 1.5 and int(hit.call()) <= 1, "Contato prolongado não deve provocar um salto nem batidas repetidas")
			print("ONLINE_JOLT_SUSTAINED role=", label, " peak_y=", peak_y, " impacts=", hit.call())
			await create_timer(1.0).timeout
			quit()
			return
		while int(hit.call()) == 0 and Time.get_ticks_msec() < deadline: await process_frame
		assert(int(hit.call()) > 0, "O impacto do Jolt deve aparecer no anfitrião e no convidado")
		print("ONLINE_JOLT_OK role=", label, " scenario=", scenario, " impact=", hit.call(), " position=", session.car.global_position, " velocity=", session.car.linear_velocity, " angular=", session.car.angular_velocity, " health=", session.car.durability)
		if OS.get_environment("BRICK_CAPTURE") == "1":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://build/online_jolt_%s.png" % ("host" if host else "guest"))
		if not host:
			var reset_epoch: int = physics.last_reset
			physics.request_reset()
			while physics.last_reset <= reset_epoch and Time.get_ticks_msec() < deadline: await process_frame
			assert(physics.last_reset > reset_epoch, "O anfitrião deve confirmar a reposição")
			print("ONLINE_JOLT_RESET_OK")
	if contacts:
		assert(manager.synchronized_contacts and manager.contacts != null)
		_assert_contact_geometry(manager.contacts.get_script())
		if host and OS.get_environment("BRICK_TEST_POSE_DELAY") == "1":
			lobby.remote_pose_received.disconnect(manager._on_pose)
			lobby.remote_pose_received.connect(func(pose: Dictionary):
				if int(pose.seq) % 3 == 0: return
				await create_timer(0.07).timeout
				if is_instance_valid(manager): manager._on_pose(pose))
		var server_clock := func(): return Time.get_unix_time_from_system() * 1000.0 + float(lobby.pose_clock_offset_ms)
		var launch: float = float(manager.info.start_at) + 3500.0
		var grid: Transform3D = manager._grid_pose(0)
		grid.origin += grid.basis.x * 2.5
		grid.origin += Vector3.UP * 0.35
		var direction := grid.basis.x * (1.0 if host else -1.0)
		session.car.driver.throttle = 0.0
		session.car.freeze = true
		var approach_start := grid
		approach_start.origin -= direction * 3.0
		session.car.reset_to(approach_start)
		session.car.global_transform = approach_start
		session.car.reset_requested = false
		while float(server_clock.call()) < launch and Time.get_ticks_msec() < deadline: await process_frame
		var applied: Array = []
		var fast_crossing := OS.get_environment("BRICK_TEST_CROSSING") == "1"
		var impact_boundaries: Dictionary = {}
		lobby.collision_received.connect(func(event):
			for response in event.cars:
				if response.id == lobby.peer_id: impact_boundaries[int(event.seq)] = response.get("boundary", []))
		manager.contacts.contact_applied.connect(func(sequence, car, delta_velocity):
			if car == session.car: applied.append([sequence, delta_velocity, car.global_position]))
		while float(server_clock.call()) < launch + 125.0:
			var approach := clampf((float(server_clock.call()) - launch) * 0.02, 0.0, 2.5)
			session.car.global_position = grid.origin + direction * (approach - 3.0)
			await physics_frame
		session.car.global_position = grid.origin + direction * (1.5 if fast_crossing else -0.5)
		session.car.freeze = false
		session.car.linear_velocity = direction * 5.0
		var contact_deadline := Time.get_ticks_msec() + 2500
		while applied.is_empty() and Time.get_ticks_msec() < contact_deadline: await process_frame
		if applied.is_empty(): print("CONTACT_DIAGNOSTIC ", manager.contacts.last_received, " pos=", session.car.global_position, " samples=", manager.contacts.samples.keys(), " error=", lobby.message.text)
		assert(not applied.is_empty(), "O próprio carro deve aplicar a reação à colisão")
		assert((applied[0][1] as Vector3).dot(direction) < -1.0, "A reação deve se opor à aproximação")
		if fast_crossing:
			var boundary: Array = impact_boundaries.get(applied[0][0], [])
			assert(boundary.size() == 3)
			var position: Vector3 = applied[0][2]
			var outward: Vector3 = (applied[0][1] as Vector3).normalized()
			assert((position - Vector3(boundary[0], boundary[1], boundary[2])).dot(outward) >= -0.02, "O carro deve ficar fora do limite de contato calculado pelo anfitrião")
		await physics_frame
		await physics_frame
		if fast_crossing:
			assert(session.car.linear_velocity.dot(direction) <= 0.0, "A reação deve interromper o avanço pelo outro carro")
		print("ONLINE_CONTACT_OK role=", label, " collision=", applied[0][0], " delta=", applied[0][1], " velocity=", session.car.linear_velocity)
		if OS.get_environment("BRICK_CAPTURE") == "1":
			await RenderingServer.frame_post_draw
			var role := "host" if host else "guest"
			root.get_texture().get_image().save_png("res://build/online_contact_%s.png" % role)
	if unfair:
		var powers = manager.get_node("OnlinePowers")
		var guest_id: String = start_info[0].players[1].id
		var guest_car = manager.power_cars[guest_id]
		if host:
			powers.item_bags[guest_car] = ["shield"]
			if host_physics:
				var reset_deadline := Time.get_ticks_msec() + 5000
				while not manager.host_physics.commands.get(guest_id, {}).has("ack") and Time.get_ticks_msec() < reset_deadline: await process_frame
				await create_timer(0.5).timeout
				var pickup_pose: Transform3D = guest_car.global_transform
				pickup_pose.origin = powers.boxes[0].node.global_position
				guest_car.reset_to(pickup_pose)
		elif not host_physics:
			session.car.driver.throttle = 0.0
			session.car.freeze = true
			session.car.global_position = powers.boxes[0].node.global_position
		while powers.states[guest_car].item != "shield" and Time.get_ticks_msec() < deadline: await process_frame
		assert(powers.states[guest_car].item == "shield", "A caixa coletada pelo convidado deve conceder um único escudo")
		if not host: powers._send_input("use")
		while powers.states[guest_car].shield != 1 and Time.get_ticks_msec() < deadline: await process_frame
		assert(powers.states[guest_car].shield == 1 and powers.states[guest_car].item.is_empty(), "O escudo usado pelo convidado deve aparecer nos dois clientes")
		print("ONLINE_UNFAIR_OK role=",label)
		if not host and OS.get_environment("BRICK_CAPTURE") == "1":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://build/online_unfair_guest_current.png")
	if bot_count > 0:
		if host: lobby.finish_bot(0)
		while lobby.room_state.get("results", []).is_empty() and Time.get_ticks_msec()<deadline: await process_frame
		assert(lobby.room_state.get("results", []).size() == 1 and lobby.room_state.results[0].name == "BOT 1", "Chegada simulada do bot deve chegar aos dois clientes")
	if OS.get_environment("BRICK_TEST_FINISH") == "1":
		if host_physics:
			if host:
				var guest_id: String = start_info[0].players[1].id
				while int(manager.host_physics.progress[guest_id].reset_at) < 0 and Time.get_ticks_msec() < deadline: await process_frame
				assert(int(manager.host_physics.progress[guest_id].reset_at) >= 0, "Confirmar a reposição antes de encerrar a corrida")
				await create_timer(0.4).timeout
				for player in start_info[0].players:
					var car = manager.host_physics.cars[player.id]
					manager.host_physics.checkpoint(car, 0, false)
					manager.host_physics.checkpoint(car, 0, true)
					for lap_number in 3:
						for index in [1, 2, 3, 4, 0]: manager.host_physics.checkpoint(car, index, true)
		else: manager._on_lap_completed(3, 30.0)
		while lobby.room_state.get("results", []).size()<total and Time.get_ticks_msec()<deadline: await process_frame
		assert(lobby.room_state.get("results", []).size()==total,"Todos os resultados devem chegar")
		assert(manager.results_panel.visible,"Resultado deve aparecer ao terminar")
		if lobby.room_state.get("owner", "") == lobby.peer_id: lobby.return_to_lobby()
		while lobby.room_state.get("phase", "")!="lobby" and Time.get_ticks_msec()<deadline: await process_frame
		assert(lobby.room_state.get("phase", "")=="lobby","Grupo deve retornar à sala")
		while (not is_instance_valid(lobby.get_parent()) or lobby.get_parent() == root) and Time.get_ticks_msec()<deadline: await process_frame
		assert(is_instance_valid(lobby.get_parent()) and lobby.get_parent() != root and lobby.visible,"A mesma sala deve ser exibida no menu")
		print("ONLINE_FINISH_RETURN_OK role=",label)
	if host and OS.get_environment("BRICK_CAPTURE") == "1":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/online_race_real_local.png")
	print("ONLINE_GAME_CLIENT_OK role=",label," remotes=",manager.remote_cars.size())
	var grace:=Time.get_ticks_msec()+(15000 if OS.get_environment("BRICK_CAPTURE") == "1" else 3000)
	while Time.get_ticks_msec()<grace: await process_frame
	quit()

func _assert_contact_geometry(detector: GDScript) -> void:
	var a := {"position": Vector3.ZERO, "basis": Basis.IDENTITY, "half": Vector3(1.14, 0.29, 2.025)}
	var b := a.duplicate()
	a.position = Vector3(-2.0, 0.0, 0.0)
	var lateral: Dictionary = detector.swept_contact(Vector3(-4.0, 0.0, 0.0), a, b)
	assert(lateral.overlap and lateral.normal == Vector3.LEFT)
	a.position = Vector3(0.0, 0.0, -3.8)
	var rear: Dictionary = detector.swept_contact(Vector3(0.0, 0.0, -6.0), a, b)
	assert(rear.overlap and rear.normal == Vector3.FORWARD)
	var sustained: Dictionary = detector.swept_contact(a.position, a, b)
	assert(sustained.overlap)
	a.position = Vector3(12.0, 0.0, 0.0)
	var crossing: Dictionary = detector.swept_contact(Vector3(-12.0, 0.0, 0.0), a, b)
	assert(not crossing.overlap and crossing.normal == Vector3.LEFT)
	a.position.y = 3.0
	assert(detector.swept_contact(Vector3(-12.0, 3.0, 0.0), a, b).is_empty())
