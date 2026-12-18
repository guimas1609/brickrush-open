extends SceneTree

var failures := 0
var checks := 0
const OUTPUT := "res://build/p163/"

func _initialize() -> void:
	call_deferred("run")

func check(value: bool, label: String) -> void:
	checks += 1
	print(("PASS: " if value else "FAIL: ")+label)
	if not value:
		failures += 1

func frames(count: int) -> void:
	for i: int in range(count):
		await process_frame

func capture(label: String) -> void:
	await frames(12)
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(OUTPUT+label+".png")==OK,"print "+label)

func run() -> void:
	var visual := DisplayServer.get_name()!="headless"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	if visual:
		root.size = Vector2i(1600,1000)
	var studio: Node3D = load("res://scenes/p163_studio.tscn").instantiate()
	root.add_child(studio)
	await frames(10)
	var costs: Array[Dictionary] = []
	for previous: bool in [true,false]:
		studio.previous_generation = previous
		studio.rebuild()
		var model: Node3D = studio.model
		check(model.identity.prototype_name==("P16.2" if previous else "P16.3"),"identidade da geração")
		var triangles := 0
		var bad := 0
		var meshes := model.find_children("*","MeshInstance3D",true,false)
		for mesh: MeshInstance3D in meshes:
			triangles += mesh.mesh.get_faces().size()/3
			for surface: int in range(mesh.mesh.get_surface_count()):
				var arrays: Array = mesh.mesh.surface_get_arrays(surface)
				for vertex: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
					if not vertex.is_finite():
						bad += 1
				for normal: Vector3 in arrays[Mesh.ARRAY_NORMAL]:
					if not normal.is_finite() or absf(normal.length()-1)>.01:
						bad += 1
		check(bad==0,"geometria finita")
		var batches := model.find_children("*","MultiMeshInstance3D",true,false)
		for batch: MultiMeshInstance3D in batches:
			triangles += batch.multimesh.mesh.get_faces().size()/3*batch.multimesh.instance_count
		costs.append({"prototype":model.identity.prototype_name,"meshes":meshes.size(),"batches":batches.size(),"triangles":triangles})
		var wheel_count := 0
		for node: Node in model.get_children():
			if node.name.begins_with("FrontWheel") or node.name.begins_with("RearWheel"):
				wheel_count += 1
				var tire: MeshInstance3D = node.get_child(0)
				check(is_equal_approx(tire.mesh.get_aabb().size.y,tire.mesh.get_aabb().size.z),"pneu circular")
				if not previous:
					check(tire.material_override is ShaderMaterial,"sulcos e textura local na borracha")
					var arrays: Array = tire.mesh.surface_get_arrays(0)
					var valid := true
					for normal: Vector3 in arrays[Mesh.ARRAY_NORMAL]:
						valid = valid and normal.is_finite() and absf(normal.length()-1)<.01
					check(valid and arrays[Mesh.ARRAY_TEX_UV].size()>0,"normais suaves e UVs próprias do pneu")
		check(wheel_count==4,"quatro rodas separadas")
		check(model.has_node("HumanCockpit/ClosedCockpitFloor") and model.has_node("FrontWing") and model.has_node("RearWing"),"cockpit e asas preservados")
		if visual:
			for view: int in range(5):
				studio.set_view(view)
				await capture(("before" if previous else "after")+"_view%d" % view)
			studio.wheel_detail()
			await capture("before_wheel" if previous else "after_wheel")
	studio.queue_free()
	await frames(4)
	for split: bool in [false,true]:
		for weather: int in range(2):
			var session: Node3D = load("res://scenes/p163_track.tscn").instantiate()
			session.weather_index = weather
			root.add_child(session)
			session.start_session("P16.3",split)
			session.car.driver.automated = true
			session.opponent.driver.automated = true
			if session.ai:
				session.ai.set_physics_process(false)
			for i: int in range(100):
				await physics_frame
			check(session.assembly.identity.prototype_name=="P16.3" and session.opponent_assembly.identity.prototype_name=="C19.2",".3 selecionável sem renomear C19.2")
			check(session.car.config==preload("res://resources/f1.tres") and session.car.grounded_wheels>=2,"mesma física com pneus apoiados")
			check(session.weather_controller.profile.rainy==(weather==0),"clima preservado")
			for view: int in range(3):
				session.cameras.set_view(view)
				if split:
					session.opponent_cameras.set_view(view)
				check(session.cameras.view_index==view,"câmera de pista %d" % view)
				if visual:
					await capture("track_%s_%s_view%d" % ["rain" if weather==0 else "sun","split" if split else "single",view])
			for part: VehiclePart in session.car.parts:
				if part.detachable:
					session.car.detach_part(part)
			check(session.car.debris.size()==2,"asas destacáveis .3")
			session._reset()
			await frames(3)
			check(session.car.debris.is_empty(),"restauração .3")
			session.queue_free()
			await frames(4)
	var report := FileAccess.open(OUTPUT+("visual" if visual else "headless")+"_review.json",FileAccess.WRITE)
	report.store_string(JSON.stringify({"checks":checks,"failures":failures,"geometry":costs,"physics_changed":false,"tread":"shader relief, not displaced geometry"},"  "))
	print("P163_RESULT checks=%d failures=%d costs=%s" % [checks,failures,JSON.stringify(costs)])
	quit(1 if failures else 0)
