extends SceneTree

func _initialize() -> void: call_deferred("run")

func shot(name: String) -> void:
	for i in 12: await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("res://build/egypt_immersion/"+name+".png")==OK)

func run() -> void:
	root.size=Vector2i(1440,900)
	var initial_msaa := root.msaa_3d
	var initial_taa := root.use_taa
	DirAccess.make_dir_recursive_absolute("res://build/egypt_immersion")
	var selection := root.get_node("GameSelection")
	selection.selected_map="egypt"; selection.selected_weather="sunset"
	var menu: Control=load("res://scenes/main_menu.tscn").instantiate(); root.add_child(menu)
	assert(menu.EGYPT_WEATHER.size()==2)
	assert(menu.EGYPT_WEATHER[0].id=="sunset" and menu.EGYPT_WEATHER[1].id=="night")
	assert(menu.RIO_WEATHER.size()==3 and menu.RIO_WEATHER[1].id=="rain")
	await shot("menu_sunset")
	menu.weather_index=1; menu._refresh(); await shot("menu_night")
	menu.queue_free(); await process_frame
	for weather in ["sunset","night"]:
		selection.selected_weather=weather; selection.selected_car=3; selection.launched_from_menu=true
		var session: Node3D=load("res://scenes/egypt_pyramids.tscn").instantiate(); root.add_child(session)
		session.car.driver.automated=true
		for i in 90: await physics_frame
		assert(session.car.grounded_wheels==4,"Car must retain all four wheel contacts.")
		var scenery: Node3D=session.get_node("EgyptScenery")
		assert(scenery.prop_clearance>12.0)
		assert(scenery.get_node("OasisWater")!=null)
		assert(scenery.rock_batch.multimesh.instance_count>10)
		assert(scenery.lights.size()>75 if weather=="night" else scenery.lights.is_empty())
		var horizon: MeshInstance3D=scenery.get_node("LayeredDesertHorizon")
		var arrays := horizon.mesh.surface_get_arrays(0)
		for normal: Vector3 in arrays[Mesh.ARRAY_NORMAL]: assert(normal.y>0.0)
		var oasis_distance := INF
		for p: Vector3 in session.track.points:
			oasis_distance=minf(oasis_distance,Vector2(p.x,p.z).distance_to(EgyptLayout.OASIS_SITE)-23.0-6.5)
		assert(oasis_distance>50,"Oasis must stay well outside the circuit.")
		await shot("%s_start"%weather)
		# Exercise actual physics and the cockpit along an open section.
		session.car.transform=session.track.road_transform(48); session.car.reset_physics_interpolation()
		session.car.linear_velocity=Vector3.ZERO; session.car.angular_velocity=Vector3.ZERO
		for i in 70: await physics_frame
		session.cameras.set_view(0); session.cameras.reset_feedback()
		session.car.linear_velocity=-session.car.basis.z*12.0
		session.car.driver.throttle=.25
		var start: Vector3=session.car.position
		for i in 110: await physics_frame
		assert(session.car.position.distance_to(start)>8,"Motion review must move a physical car.")
		assert(session.car.grounded_wheels>=2)
		await shot("%s_cockpit"%weather)
		session.car.driver.throttle=0; session.car.freeze=true
		# Repeatable full-circuit visual sweep. This profiles rendering, not a
		# driven-lap benchmark: rigid-body integration is frozen for this sweep.
		for view in [1,0]:
			var durations: Array[float]=[]
			session.cameras.set_view(view)
			for step in 310:
				var index: int=int(float(step)/310.0*session.track.points.size())
				session.car.transform=session.track.road_transform(index)
				session.car.reset_physics_interpolation()
				var begin := Time.get_ticks_usec()
				await process_frame
				if step>20: durations.append(float(Time.get_ticks_usec()-begin)/1000.0)
				if step==155 and view==1: await shot("%s_chase"%weather)
			durations.sort()
			var mean := 0.0
			for value in durations: mean+=value
			mean/=durations.size()
			print("IMMERSION_SWEEP weather=",weather," view=",view," mean_ms=",mean," p95_ms=",durations[int(durations.size()*.95)]," samples=",durations.size())
			print("RENDER_COUNTS objects=",Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)," draw_calls=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		print("IMMERSION_CHECK_OK weather=",weather," roadside_clearance=",scenery.prop_clearance," oasis_clearance=",oasis_distance," lights=",scenery.lights.size())
		session.queue_free()
		for i in 4: await process_frame
		assert(root.msaa_3d==initial_msaa and root.use_taa==initial_taa,"Egypt rendering overrides must be restored on exit.")
	print("IMMERSION_ALL_OK")
	quit()
