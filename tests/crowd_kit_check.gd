extends SceneTree

func _initialize() -> void:
	call_deferred("check")

func check() -> void:
	# Instantiate the saved kit outside any map/session, then compare presets.
	var counts: Array[int] = []
	for preset in ["S","M","L"]:
		var kit: Node3D = load("res://scenes/crowd_grandstand.tscn").instantiate()
		kit.size_preset=preset
		root.add_child(kit)
		assert(kit.find_children("*","CollisionObject3D",true,false).is_empty(), "Audience is visual-only.")
		assert(kit.spectator_count>0 and kit.find_child("CrowdDistanceProxy",true,false)!=null)
		counts.append(kit.spectator_count)
		var copy: Node3D = load("res://scenes/crowd_grandstand.tscn").instantiate()
		copy.size_preset=preset
		root.add_child(copy)
		assert(copy.spectator_count==kit.spectator_count, "Same seed must reproduce audience placement.")
		print("CROWD_KIT_OK preset=",preset," spectators=",kit.spectator_count," batches=",kit.get_node("InstancedCrowd").get_child_count())
		kit.free(); copy.free()
	assert(counts[0]<counts[1] and counts[1]<counts[2])
	var standing: Node3D = load("res://scenes/crowd_grandstand.tscn").instantiate()
	standing.standing_only=true
	standing.size_preset="S"
	root.add_child(standing)
	assert(standing.spectator_count>12 and standing.row_count==2)
	print("CROWD_KIT_OK standing=",standing.spectator_count)
	standing.free()
	# Egypt adapter: check the footprint against the actual track polyline.
	var session: Node3D=load("res://scenes/egypt_pyramids.tscn").instantiate()
	root.add_child(session)
	for frame in 90: await physics_frame
	assert(session.car.grounded_wheels==4)
	var total := 0
	var minimum := INF
	for stand in session.find_children("DesertGrandstand_*","Node3D",true,false):
		total+=stand.spectator_count
		for x in range(13):
			for z in [-3.8,0.0,4.0,8.5]:
				var p: Vector3=stand.to_global(Vector3(lerpf(-stand.kit_width*.5-7.0,stand.kit_width*.5+7.0,float(x)/12.0),0,z))
				var nearest := INF
				for index in session.track.points.size():
					var a3: Vector3=session.track.points[index]
					var b3: Vector3=session.track.points[(index+1)%session.track.points.size()]
					var a:=Vector2(a3.x,a3.z)
					var b:=Vector2(b3.x,b3.z)
					var v:=Vector2(p.x,p.z)
					nearest=minf(nearest,v.distance_to(Geometry2D.get_closest_point_to_segment(v,a,b)))
				minimum=minf(minimum,nearest-session.track.road_width*.5)
	assert(minimum>2.0, "Grandstands and stalls must stay clear of the road and curbs.")
	assert(total>400)
	print("EGYPT_CROWD_OK total=",total," minimum_road_edge_clearance_m=",minimum)
	quit()
