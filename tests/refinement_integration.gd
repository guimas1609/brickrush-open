extends SceneTree

var failures := 0
var session: Node3D

func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures+=1
func frames(n: int) -> void:
	for i in n: await process_frame

func run() -> void:
	root.size=Vector2i(1280,720)
	var selection := root.get_node("GameSelection")
	var identities: Array[PrototypeIdentity]=selection.identities()
	check(identities.map(func(id: PrototypeIdentity): return id.prototype_name)==["P16.3","P16.4","C19.4","P16LEGO","C19LEGO","P16.3LEGO"],"Garage contains exactly the six retained/new cars")
	var menu: Control=load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	check(menu.CARS.size()==identities.size(),"Main menu and Rio share the same car order")
	for i in identities.size():
		menu.car_index=i; menu._refresh()
		check(menu.car_image.texture!=null,"Car thumbnail loads: "+identities[i].prototype_name)
	menu.free()
	for i in identities.size():
		selection.selected_car=i; selection.launched_from_menu=true
		session=load("res://scenes/egypt_pyramids.tscn").instantiate(); root.add_child(session)
		session.car.driver.automated=true
		for tick in 90: await physics_frame
		check(session.assembly.identity==identities[i] and session.car.grounded_wheels==4,"Egypt launches grounded: "+identities[i].prototype_name)
		if identities[i].prototype_name.ends_with("LEGO"):
			var model: Node3D=session.assembly.model
			var height: float=model.exterior.get_node("RaisedHalo").get_meta("halo_height")
			check(is_equal_approx(height,1.20 if i==5 else 1.23),"Halo clearance matches LEGO variant")
			check(model.lego_cockpit.leds.size()==12 and model.lego_cockpit.input_bars.size()==2,"Live cockpit shift lights and input telemetry exist")
			session.cameras.set_view(0)
			await frames(5)
			check(session.cameras.cockpit_active,"Cockpit camera works for "+identities[i].prototype_name)
		if i==5:
			var heritage: Node3D=session.track.get_node("Generated/EgyptHeritage")
			check(heritage.glyph_count>=50,"Egypt has at least fifty geometric symbols: %d" % heritage.glyph_count)
			check(heritage.fan_count>=180,"Pyramid bend has a large new audience: %d" % heritage.fan_count)
			check(heritage.protected_indices.size()>=70,"Both edges are protected over the full audience sector")
			var clearance := INF
			for crowd: Node3D in heritage.find_children("PyramidSpectators_*","Node3D",false,false):
				for x: float in [-6.5,0,6.5]:
					for z: float in [-.8,2.0]:
						var point := crowd.to_global(Vector3(x,0,z))
						for index in session.track.points.size():
							var road_point: Vector3=session.track.points[index]
							clearance=minf(clearance,Vector2(point.x-road_point.x,point.z-road_point.z).length()-session.track.road_width*.5)
			check(clearance>2.0,"Audience footprint stays beyond the road and curbs: %.2f m" % clearance)
			var index: int=heritage.fan_index
			var pose: Transform3D=session.track.road_transform(index)
			session.car.reset_to(pose)
			session.cameras.set_view(1)
			for tick in 40: await physics_frame
			session.car.linear_velocity=session.track.sides[index]*32.0
			var crash: Node=session.car.get_node("LegoCrash")
			var collided := false
			for tick in 100:
				await physics_frame
				if crash.active: collided=true; break
			check(collided,"New pyramid guard rail triggers breakup through real physics")
			if collided:
				await frames(12)
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://build/refinement/after_guardrail_collision.png")
				await frames(120)
				check(not crash.active and not session.car.freeze,"P16.3 LEGO restores control after rail impact")
			session.car.freeze=true
			session.car.driver.throttle=0
			var space := session.get_world_3d().direct_space_state
			var start: Transform3D=session.track.road_transform(16)
			var crossing := PhysicsRayQueryParameters3D.create(start*Vector3(0,0,20),start*Vector3(0,0,-10),1)
			check(space.intersect_ray(crossing).is_empty(),"Start gantry leaves the center driving lane unobstructed")
		session.free(); await process_frame
	for climate in [0,1,2]:
		session=load("res://scenes/cristo_technic.tscn").instantiate(); root.add_child(session)
		session.start_session(climate,selection.index_for("p163lego"),selection.index_for("c19lego") if climate==2 else -1)
		session.car.driver.automated=true
		for tick in 80: await physics_frame
		check(session.car.grounded_wheels==4 and session.assembly.identity.prototype_name=="P16.3LEGO","Rio launches new LEGO variant in climate %d" % climate)
		if climate==2:
			check(session.duo.assembly.identity.prototype_name=="C19LEGO" and session.duo.car.grounded_wheels>=2,"Two-player Rio uses retained car identities")
			check(session.duo.car.has_node("LegoCrash"),"Second player keeps crash recovery")
		session.free(); await process_frame
	print("REFINEMENT_FAILURES=",failures)
	quit(1 if failures else 0)
