extends SceneTree
var failures := 0
func _initialize(): call_deferred("run")
func frames(n: int):
	for i in range(n): await process_frame
func run():
	root.size=Vector2i(1440,900)
	for selection in ["P16.4","C19.4"]:
		var session=load("res://scenes/technic_f1_track.tscn").instantiate()
		root.add_child(session)
		session.weather_index=1
		session.start_session(selection,false)
		session.car.driver.automated=true
		session.ai.set_physics_process(false)
		session.opponent.driver.throttle=0
		await frames(160)
		if not is_equal_approx(session.car.geometry_length_scale,1.12) or not is_equal_approx(session.opponent.geometry_length_scale,1.12): failures+=1
		print("TRACK ",selection," player_wheelbase=",session.car.wheel_positions[2].z-session.car.wheel_positions[0].z," opponent=",session.opponent_assembly.identity.prototype_name)
		session.car.freeze=true
		session.opponent.freeze=true
		if DisplayServer.get_name()!="headless":
			session.assembly.cockpit_visible=false
			var camera:=Camera3D.new()
			session.add_child(camera)
			camera.fov=48
			camera.position=session.car.to_global(Vector3(3.0,1.45,-4.8))
			camera.look_at(session.car.to_global(Vector3(0,.05,-.2)))
			camera.make_current()
			await frames(60)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://build/technic4/%s_track.png" % selection.replace(".","_"))
			session.cameras.set_view(0)
			session.assembly.cockpit_visible=true
			await frames(40)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://build/technic4/%s_cockpit.png" % selection.replace(".","_"))
		session.queue_free()
		await frames(3)
	print("TECHNIC4_TRACK failures=",failures)
	quit(1 if failures else 0)
