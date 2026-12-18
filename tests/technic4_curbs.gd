extends SceneTree
var failures := 0
func _initialize(): call_deferred("run")
func run():
	DriverInput.configure()
	var track:=RacingTrack.new()
	root.add_child(track)
	for name: String in ["p164","c194"]:
		var identity: PrototypeIdentity=load("res://resources/"+name+"_identity.tres")
		var car:=RacingCar.new()
		car.geometry_length_scale=identity.length_scale
		car.build_default_visuals=false
		var tangent: Vector3=(track.points[56]-track.points[55]).normalized()
		var side:=tangent.cross(Vector3.UP).normalized()
		car.transform=Transform3D(Basis.looking_at(tangent),track.points[55]+side*5.4+Vector3.UP*.82)
		root.add_child(car)
		car.driver.automated=true
		var assembly:=PrototypeAssembly.new()
		assembly.car=car
		assembly.identity=identity
		car.add_child(assembly)
		for i in range(120): await physics_frame
		var curb_hits:=0
		for at: Vector3 in car.wheel_positions:
			var anchor: Vector3=car.to_global(at)
			var hit: Dictionary=car.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(anchor,anchor-Vector3.UP*1.5,1))
			if not hit.is_empty() and hit.collider.get_meta("surface",null)==preload("res://resources/curb.tres"): curb_hits+=1
		var grounded:=0
		car.driver.throttle=.35
		for i in range(240):
			await physics_frame
			if car.grounded_wheels>=3: grounded+=1
		var ok:=curb_hits>=1 and grounded>200 and car.global_basis.y.dot(Vector3.UP)>.95 and car.debris.is_empty()
		print(("PASS " if ok else "FAIL ")+identity.prototype_name+" zebras: rodas_na_zebra="+str(curb_hits)+" quadros_estaveis="+str(grounded))
		if not ok: failures+=1
		car.queue_free()
		await process_frame
	print("TECHNIC4_CURBS failures=",failures)
	quit(1 if failures else 0)
