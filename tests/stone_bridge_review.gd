extends SceneTree

func _initialize() -> void: call_deferred("run")
func frames(n: int) -> void:
	for i in n: await process_frame
func capture(label: String,stage: String) -> void:
	await frames(25)
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("res://build/stone_bridge/"+stage+"_"+label+".png")==OK)
	print("STONE_BRIDGE_CAPTURE ",stage,"_",label)
func run() -> void:
	var args := OS.get_cmdline_user_args()
	var stage: String=args[0] if not args.is_empty() else "before"
	DirAccess.make_dir_recursive_absolute("res://build/stone_bridge")
	root.size=Vector2i(1440,900)
	var selection := root.get_node("GameSelection")
	selection.selected_car=selection.index_for("p16lego"); selection.launched_from_menu=true
	var session: Node3D=load("res://scenes/egypt_pyramids.tscn").instantiate(); root.add_child(session)
	session.car.driver.automated=true
	for i in 80: await physics_frame
	session.car.freeze=true
	var index: int=int(session.track.points.size()*.72)
	var frame: Transform3D=session.track.road_transform(index); frame.origin.y-=.82
	for canvas: CanvasLayer in session.find_children("*","CanvasLayer",true,false): canvas.hide()
	var camera := Camera3D.new(); camera.fov=58; camera.far=1800; session.add_child(camera)
	camera.global_position=frame*Vector3(9,6.5,34)
	camera.look_at(frame*Vector3(0,6,0)); camera.make_current()
	await capture("front",stage)
	camera.global_position=frame*Vector3(17,14,17)
	camera.look_at(frame*Vector3(0,9,0))
	await capture("top",stage)
	if stage=="after":
		var bridge: Node3D=session.track.get_node("Generated/Sector3StoneBridge")
		assert(bridge.spectator_count>=50,"Bridge needs a cheering audience on its deck.")
		assert(get_nodes_in_group("egypt_dune_tunnel").is_empty(),"The sand arch must be gone.")
		assert(session.find_child("DunePassageDust",true,false)==null,"Stone bridge must not generate artificial sand clouds.")
		var space := session.get_world_3d().direct_space_state
		var minimum_clearance := INF
		for x: float in [-7.45,-6.5,0,6.5,7.45]:
			var ray := PhysicsRayQueryParameters3D.create(frame*Vector3(x,12,0),frame*Vector3(x,.1,0),1)
			var hit := space.intersect_ray(ray)
			assert(not hit.is_empty(),"Bridge deck is physically solid.")
			# Horizontal rays at vehicle height must pass through the whole arch.
			var corridor := PhysicsRayQueryParameters3D.create(frame*Vector3(x,2.5,8),frame*Vector3(x,2.5,-8),1)
			assert(space.intersect_ray(corridor).is_empty(),"Asphalt and both curbs stay clear under the arch.")
			minimum_clearance=minf(minimum_clearance,bridge.arch_height_at(x))
		assert(minimum_clearance>5,"Arch must provide generous overhead clearance across the road and curbs.")
		print("STONE_BRIDGE_GEOMETRY_OK spectators=",bridge.spectator_count," minimum_curb_clearance_m=",minimum_clearance)
		# Drive through with real wheel contacts and the normal collision body.
		var pose: Transform3D=session.track.road_transform(index-9)
		session.car.freeze=false; session.car.reset_to(pose)
		for i in 45: await physics_frame
		session.car.linear_velocity= -pose.basis.z*24.0
		session.car.driver.throttle=.35
		var crossing_frames := 0
		var min_grounded := 4
		for i in 140:
			await physics_frame
			var local: Vector3=bridge.to_local(session.car.position)
			if absf(local.z)<3.1:
				crossing_frames+=1
				min_grounded=mini(min_grounded,session.car.grounded_wheels)
		print("STONE_BRIDGE_DRIVE_SAMPLE position=",bridge.to_local(session.car.position)," grounded=",session.car.grounded_wheels," crossing_frames=",crossing_frames," min_grounded=",min_grounded)
		assert(not session.car.get_node("LegoCrash").active,"Driving under the bridge cannot trigger a collision.")
		assert(bridge.to_local(session.car.position).z< -5.0,"Car must physically pass the far end of the arch.")
		assert(crossing_frames>5 and min_grounded>=2,"Car remains grounded while passing under the bridge.")
		print("STONE_BRIDGE_DRIVE_OK wheels=",session.car.grounded_wheels)
		for canvas: CanvasLayer in session.find_children("*","CanvasLayer",true,false): canvas.show()
		session.car.driver.throttle=0.0
		session.car.reset_to(session.track.road_transform(index-12))
		for i in 80: await physics_frame
		session.car.freeze=true
		session.car.linear_velocity=Vector3.ZERO
		session.cameras.set_view(1); session.cameras.reset_feedback()
		await capture("gameplay",stage)
	quit()
