extends SceneTree

func _initialize() -> void: call_deferred("run")
func frames(n: int) -> void:
	for i in n: await process_frame
func run() -> void:
	var args := OS.get_cmdline_user_args()
	var stage: String=args[0] if not args.is_empty() else "before"
	DirAccess.make_dir_recursive_absolute("res://build/sphinx_review")
	root.size=Vector2i(1440,900)
	var session: Node3D=load("res://scenes/egypt_pyramids.tscn").instantiate()
	root.add_child(session)
	session.car.driver.automated=true
	for i in 80: await physics_frame
	session.car.freeze=true
	var statue: Node3D=session.track.get_node("Generated/Sphinx")
	var bounds := AABB()
	var initialized := false
	var vertices := PackedVector3Array()
	for mesh: MeshInstance3D in statue.find_children("*","MeshInstance3D",true,false):
		var pose := statue.global_transform.affine_inverse()*mesh.global_transform
		var box: AABB=pose*mesh.get_aabb()
		bounds=bounds.merge(box) if initialized else box
		initialized=true
		for surface in mesh.mesh.get_surface_count():
			var arrays: Array=mesh.mesh.surface_get_arrays(surface)
			for vertex: Vector3 in arrays[Mesh.ARRAY_VERTEX]: vertices.append(pose*vertex)
	var head_center := Vector3.ZERO
	var count := 0
	for vertex: Vector3 in vertices:
		if vertex.y>bounds.position.y+bounds.size.y*.75:
			head_center+=vertex; count+=1
	head_center/=maxi(count,1)
	print("SPHINX_LOCAL bounds=",bounds," head_center=",head_center," statue=",statue.transform)
	if stage=="after":
		var layout := preload("res://scripts/egypt_layout.gd")
		assert(layout.validate(session.track.points).is_empty(),"Updated monument site must pass the circuit layout checks.")
		var site: Dictionary=layout.sphinx_site()
		var toward := Vector3(site.faces.x-statue.position.x,0,site.faces.y-statue.position.z).normalized()
		assert(statue.basis.z.dot(toward)>.999,"Face and paws must point toward the road.")
		var collider: CollisionShape3D=statue.get_child(1)
		var half: Vector3=collider.shape.size*.5
		var corners: Array[Vector3]=[]
		for local: Vector3 in [Vector3(-half.x,0,-half.z),Vector3(half.x,0,-half.z),Vector3(half.x,0,half.z),Vector3(-half.x,0,half.z)]:
			corners.append(statue.to_global(local))
		var clearance := INF
		for i in session.track.points.size():
			var a3: Vector3=session.track.points[i]
			var b3: Vector3=session.track.points[(i+1)%session.track.points.size()]
			var a := Vector2(a3.x,a3.z); var b := Vector2(b3.x,b3.z)
			for j in 4:
				var c := Vector2(corners[j].x,corners[j].z)
				var d := Vector2(corners[(j+1)%4].x,corners[(j+1)%4].z)
				clearance=minf(clearance,c.distance_to(Geometry2D.get_closest_point_to_segment(c,a,b)))
				clearance=minf(clearance,a.distance_to(Geometry2D.get_closest_point_to_segment(a,c,d)))
		clearance-=session.track.road_width*.5+.95
		assert(clearance>4.0,"The statue and collision must remain outside the curb.")
		print("SPHINX_PLACEMENT_OK facing_road=true minimum_collision_to_curb_m=",clearance)
	for canvas: CanvasLayer in session.find_children("*","CanvasLayer",true,false): canvas.hide()
	var camera := Camera3D.new(); camera.fov=60; camera.far=1500; session.add_child(camera)
	camera.position=Vector3(237,5,-138)
	camera.look_at(Vector3(163,10,-109)); camera.make_current()
	await frames(30); await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/sphinx_review/"+stage+"_roadside.png")
	camera.position=Vector3(250,53,-68)
	camera.look_at(Vector3(170,5,-112))
	await frames(25); await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/sphinx_review/"+stage+"_overview.png")
	print("SPHINX_CAPTURE ",stage)
	quit()
