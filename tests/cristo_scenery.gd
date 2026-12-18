extends SceneTree
var failures := 0
func check(ok: bool,label: String):
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures += 1
func _initialize(): call_deferred("run")
func run():
	var session = load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session)
	session.start_session(0)
	session.car.driver.automated = true
	for i in range(150): await physics_frame
	var track = session.track
	var file := FileAccess.open("res://tests/fixtures/cristo_stage3_route.bin",FileAccess.READ)
	var before: Dictionary = file.get_var()
	check(before.points==track.points,"traçado exatamente igual à etapa 3")
	check(before.banks==track.road_banks and before.length==track.length_m,"inclinações e comprimento preservados")
	check(before.spawn==track.spawn_transform(),"largada preservada")
	check(session.car.config==preload("res://resources/f1.tres"),"física do carro preservada")
	var bad := 0
	var instances := 0
	for key in track.batches:
		for transform: Transform3D in track.batches[key].transforms:
			instances += 1
			if not transform.is_finite() or absf(transform.basis.determinant())<.00001: bad += 1
	check(bad==0,"peças do cenário sem transformações inválidas")
	check(track.batches.size()<100,"paleta compartilhada mantém os lotes abaixo de 100")
	var missing := 0
	var obstructed := 0
	var space: PhysicsDirectSpaceState3D = session.get_world_3d().direct_space_state
	for i in range(track.points.size()):
		for lane: float in [-6.4,0.0,6.4]:
			var point: Vector3 = track.points[i]+track.road_sides[i]*lane
			var ray := PhysicsRayQueryParameters3D.create(point+Vector3.UP*2,point-Vector3.UP*2,1)
			if space.intersect_ray(ray).is_empty(): missing += 1
			var clearance := PhysicsRayQueryParameters3D.create(point+Vector3.UP*.1,point+Vector3.UP*3.5,1)
			if not space.intersect_ray(clearance).is_empty(): obstructed += 1
	check(missing==0 and obstructed==0,"cenário preserva piso e espaço livre nas três faixas")
	var report := {"failures":failures,"instances":instances,"batches":track.batches.size(),"points":track.points.size(),"route_unchanged":before.points==track.points,"length":track.length_m}
	FileAccess.open("res://build/cristo/stage4/scenery_report.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
	print("STAGE4 ",JSON.stringify(report))
	quit(1 if failures else 0)


