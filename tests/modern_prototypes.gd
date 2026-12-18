extends SceneTree

const OUTPUT := "res://build/modern_prototypes/"
var failures := 0
var geometry_report: Array[Dictionary] = []
var mesh_report: Array[Dictionary] = []

func _initialize() -> void:
	call_deferred("run")

func frames(count: int) -> void:
	for i: int in range(count):
		await process_frame

func check(ok: bool, label: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok:
		failures += 1

func capture(label: String) -> void:
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(OUTPUT + label + ".png") == OK, "print " + label)

func geometry(model: Node3D) -> void:
	var count := 0
	var bad := 0
	var triangles := 0
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		if not node.has_meta("modern_panel"):
			continue
		count += 1
		var arrays: Array = node.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		triangles += vertices.size() / 3
		for i: int in range(vertices.size()):
			if not vertices[i].is_finite() or not normals[i].is_finite() or absf(normals[i].length() - 1) > 0.01:
				bad += 1
		var cap_vertices: int = node.get_meta("cap_triangles") * 3
		var cap_start := vertices.size() - cap_vertices * 2
		for i: int in range(cap_start, vertices.size()):
			var sign_z := -1.0 if i < cap_start + cap_vertices else 1.0
			if normals[i].z * sign_z < 0.98:
				bad += 1
	check(count >= 30 and bad == 0, "painéis novos fechados e com normais válidas")
	geometry_report.append({"name": model.identity.prototype_name, "panels": count, "panel_triangles": triangles, "bad_normals": bad})
	print("MODERN_GEOMETRY ", geometry_report[-1])

func mesh_stats(model: Node3D) -> void:
	var triangles := 0
	var meshes := 0
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		meshes += 1
		triangles += node.mesh.get_faces().size() / 3
	mesh_report.append({"name": model.identity.prototype_name, "meshes": meshes, "triangles": triangles, "materials": model.materials.size()})
	print("MODEL_COST ", mesh_report[-1])

func run() -> void:
	var visual := "--visual" in OS.get_cmdline_user_args()
	if visual:
		root.size = Vector2i(1600,1000)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	var studio: Node3D = load("res://scenes/p162_studio.tscn").instantiate()
	root.add_child(studio)
	await frames(30)
	check(studio.model.identity.prototype_name == "P16.2", "estúdio cria diretamente a geometria .2")
	for profile: PrototypeIdentity in [preload("res://resources/p162_identity.tres"), preload("res://resources/c192_identity.tres")]:
		studio.profile = profile
		studio.previous_generation = false
		studio.rebuild()
		geometry(studio.model)
		check(studio.model.get_node_or_null("HumanCockpit/ClosedCockpitFloor") != null, "cockpit fechado preservado")
		check(studio.model.get_node_or_null("ExternalHelmet") != null and studio.model.get_node_or_null("FrontWing") != null and studio.model.get_node_or_null("RearWing") != null, "capacete externo e asas separadas")
		var wheel_count := 0
		for child: Node in studio.model.get_children():
			if child.name.begins_with("FrontWheel") or child.name.begins_with("RearWheel"):
				wheel_count += 1
		check(wheel_count == 4, "quatro rodas aprovadas reutilizadas")
		var tire: MeshInstance3D = studio.model.get_node("FrontWheelLeft").get_child(0)
		check(is_equal_approx(tire.mesh.get_aabb().size.y,tire.mesh.get_aabb().size.z), "pneu circular nos dois eixos de rotação")
		if visual:
			for old: bool in [true, false]:
				studio.previous_generation = old
				studio.rebuild()
				mesh_stats(studio.model)
				for view: int in range(5):
					studio.set_view(view)
					await frames(30)
					await capture("%s_%s_view%d" % [profile.prototype_name.replace(".","_"), "before" if old else "after", view])
	studio.queue_free()
	await frames(5)
	for split: bool in [false, true]:
		var session: Node3D = load("res://scenes/modern_duel.tscn").instantiate()
		root.add_child(session)
		session.start_session("C19.2" if split else "P16.2", split)
		session.car.driver.automated = true
		session.opponent.driver.automated = true
		if session.ai:
			session.ai.set_physics_process(false)
		for tick: int in range(120):
			await physics_frame
		check(session.prototype_identity.prototype_name.ends_with(".2") and session.opponent_assembly.identity.prototype_name.ends_with(".2"), "escolhas criam dois protótipos .2")
		check(session.car.grounded_wheels >= 2 and session.opponent.grounded_wheels >= 2, "física mantém pneus apoiados")
		check(session.car.config == session.opponent.config and session.car.wheel_positions[0] == Vector3(-0.87,0.12,-1.45), "configuração física e entre-eixos aprovados preservados")
		check(session.assembly.model.get_script() == preload("res://scripts/p162_model.gd"), "montagem compartilhada seleciona modelo novo sem ocultar o antigo")
		check(session.car.collision_mask == 3 and session.opponent.collision_mask == 3, "colisões entre os dois mantidas")
		check(session.assembly.model.materials.values()[0] != session.opponent_assembly.model.materials.values()[0], "materiais independentes")
		session.cameras.set_view(0)
		await frames(3)
		check(not session.assembly.model.get_node("ExternalHelmet").visible and session.assembly.model.hands.visible, "primeira pessoa sem capacete na lente e com mãos humanas")
		session.cameras.set_view(1)
		await frames(3)
		check(session.assembly.model.get_node("ExternalHelmet").visible and not session.assembly.model.hands.visible, "capacete externo sem mãos soltas fora do cockpit")
		session.car.freeze = true
		session.opponent.freeze = true
		session.set_lens(false)
		if visual:
			root.size = Vector2i(1920,1080)
			for view: int in range(3):
				session.cameras.set_view(view)
				if split:
					session.opponent_cameras.set_view(view)
				await frames(120)
				await capture(("split" if split else "track") + "_camera%d" % view)
		for part: VehiclePart in session.car.parts:
			if part.detachable:
				session.car.detach_part(part)
				check(not part.attached, "asa .2 destacável: " + part.part_id)
		var fragments_safe: bool = session.car.debris.size() == 2
		for fragment: RigidBody3D in session.car.debris:
			fragments_safe = fragments_safe and fragment.collision_layer == 4 and fragment.collision_mask == 1
		check(fragments_safe, "fragmentos separados da colisão entre carros")
		session.car.freeze = false
		session.car.reset_to(session.player_spawn)
		for tick: int in range(90):
			await physics_frame
		var restored: bool = session.car.debris.is_empty()
		for part: VehiclePart in session.car.parts:
			restored = restored and part.attached
		check(restored and session.car.grounded_wheels >= 2, "restauração recoloca asas .2 e limpa fragmentos")
		if visual:
			await frames(30)
			await capture(("split" if split else "track") + "_restored")
		session.queue_free()
		await frames(5)
	if visual:
		var file := FileAccess.open(OUTPUT + "report.json", FileAccess.WRITE)
		file.store_string(JSON.stringify({"failures": failures, "geometry": geometry_report, "models": mesh_report, "adapter": RenderingServer.get_video_adapter_name()}, "  "))
		file.close()
	print("MODERN_RESULT failures=", failures)
	quit(0 if failures == 0 else 1)
