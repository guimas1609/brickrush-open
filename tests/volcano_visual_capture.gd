extends Node

const OUTPUT := "res://build/volcano_after_current/"

func _ready() -> void:
	call_deferred("run")

func wait_frames(count: int) -> void:
	for _frame in range(count): await get_tree().process_frame

func capture(label: String) -> void:
	await wait_frames(6)
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path(OUTPUT + label + ".png")
	var error := get_tree().root.get_texture().get_image().save_png(path)
	assert(error == OK, "Falha ao salvar captura: " + path)
	print("VOLCANO_CAPTURE ", path)

func _inspect_lava_asset(node: Node) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh:
		var mesh := (node as MeshInstance3D).mesh
		for surface in range(mesh.get_surface_count()):
			var material := (node as MeshInstance3D).get_surface_override_material(surface)
			if material == null: material = mesh.surface_get_material(surface)
			var albedo: Color = material.albedo_color if material is StandardMaterial3D else Color.TRANSPARENT
			var texture_path: String = material.albedo_texture.resource_path if material is StandardMaterial3D and material.albedo_texture else "none"
			print("VOLCANO_LAVA_ASSET mesh=", node.name, " surface=", surface, " material=", material.resource_name, " albedo=", albedo, " texture=", texture_path)
	for child in node.get_children(): _inspect_lava_asset(child)

func run() -> void:
	get_tree().root.size = Vector2i(1600, 900)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	var session: Node3D = load("res://scenes/volcano_race.tscn").instantiate() as Node3D
	var generation_start := Time.get_ticks_usec()
	get_tree().root.add_child(session)
	var generation_seconds := float(Time.get_ticks_usec() - generation_start) / 1000000.0
	session.car.freeze = true
	await wait_frames(90)
	for layer in session.find_children("*", "CanvasLayer", true, false): layer.hide()
	session.car.freeze = true
	session.car.linear_velocity = Vector3.ZERO
	session.car.angular_velocity = Vector3.ZERO
	var track: RacingTrack = session.track
	assert(absf(track.points[0].y - (4.0 + 40.0)) < 0.01, "O centroline inteiro deve estar elevado exatamente 40 m.")
	assert(absf(track.get("jump").ramp_start.y - 44.0) < 0.01, "A rampa do salto usa o mesmo offset vertical.")
	print("VOLCANO_ELEVATION road=", track.points[0].y, " spawn=", track.spawn_transform().origin.y, " car=", session.car.global_position.y)
	assert(absf(session.car.global_position.y - (track.spawn_transform().origin.y) ) < 0.02, "O spawn do carro acompanha o percurso elevado.")
	assert(session.cameras.chase.global_position.y > 40.0, "A câmera de perseguição acompanha o carro elevado.")
	var lava_asset: Node = (load("res://arquivos para mapa novo/low_poly_lava.glb") as PackedScene).instantiate()
	_inspect_lava_asset(lava_asset)
	lava_asset.free()
	var rock_strip := track.get_node_or_null("Generated/SecondSCurveBasaltSurface") as MeshInstance3D
	assert(rock_strip != null and rock_strip.mesh != null, "A faixa rochosa visual precisa cobrir a segunda curva S.")
	var asphalt_body := track.get_node("Generated/Asphalt") as StaticBody3D
	assert(asphalt_body.has_meta("surface"), "A superfície física original do asfalto deve permanecer.")
	assert((asphalt_body.get_child(0) as MeshInstance3D).material_override != null, "Asfalto visual original continua atribuído.")
	assert(asphalt_body.get_meta("surface").resource_path == "res://resources/asphalt.tres", "O aderência original da pista deve permanecer.")
	var s_radius: float = track.call("minimum_s_curve_radius")
	assert(s_radius >= 80.0, "O raio mínimo das curvas S permanece dirigível.")
	assert(absf(float(track.get("length_m")) - 1845.18866622448) < 0.05, "O comprimento horizontal do percurso não mudou.")
	var volcano := track.get_node("Generated/VolcanoLandmark") as Node3D
	assert(is_equal_approx(float(volcano.get_meta("target_width")), 380.0), "O vulcão foi escalado pelos bounds para 380 m.")
	var source_bounds: Vector3 = volcano.get_meta("source_bounds")
	assert(absf(maxf(source_bounds.x, source_bounds.z) * volcano.scale.x - 380.0) < 0.1, "Os bounds reais do GLB determinam a escala horizontal.")
	var volcano_center: Vector3 = volcano.position + volcano.scale * volcano.get_meta("source_center")
	assert(absf(volcano_center.x - 0.0) < 0.1 and absf(volcano_center.z - (-500.0)) < 0.1, "O marco monumental fica deslocado ao fundo para liberar o traçado.")
	var channels: Array = track.get_meta("lava_channel_positions")
	assert(channels.size() >= 4, "Os canais de lava permanecem ao redor da base do vulcão.")
	var minimum_channel_clearance := INF
	for channel: Vector3 in channels:
		for point in track.points:
			minimum_channel_clearance = minf(minimum_channel_clearance, Vector2(point.x - channel.x, point.z - channel.z).length())
	assert(minimum_channel_clearance > 20.0, "Canais de lava devem ficar fora do traçado em planta.")
	var support_positions: Array = track.get_meta("volcano_support_positions")
	assert(support_positions.size() >= 80 and support_positions.size() % 2 == 0, "Pilares metálicos em pares dos dois lados do circuito.")
	for support_position: Vector3 in support_positions:
		assert(not track.call("_is_jump_gap", support_position), "Nenhum pilar pode ficar no vão do salto.")
	var truss_spans: Array = track.get_meta("volcano_truss_spans")
	for span: Vector2i in truss_spans:
		for probe in range(span.x + 1, span.y + 1):
			assert(not track.call("_is_jump_gap", track.points[probe]), "Nenhum contraventamento pode cruzar o vão do salto.")
	var jump: Dictionary = track.get("jump")
	var gap_mid: Vector3 = track.call("_jump_point", float(jump.ramp_length) + float(jump.gap_length) * 0.5)
	assert(track.call("_is_jump_gap", gap_mid), "O vão do salto continua sem piso de pista.")
	var gap_ray := PhysicsRayQueryParameters3D.create(gap_mid + Vector3.UP * 4.0, gap_mid - Vector3.UP * 12.0, 1)
	var gap_hit: Dictionary = session.get_world_3d().direct_space_state.intersect_ray(gap_ray)
	print("VOLCANO_GAP midpoint=", gap_mid, " hit=", gap_hit.get("collider"), " at=", gap_hit.get("position"))
	assert(gap_hit.is_empty() or float(gap_hit.position.y) < gap_mid.y - 2.0, "O vão continua sem colisão de aterrissagem; só há solo baixo abaixo.")
	var recovery_index: int = track.call("recovery_index", gap_mid)
	var recovery_point: Vector3 = track.points[recovery_index]
	var recovery_after := float(jump.ramp_length) + float(jump.gap_length) + float(jump.landing_length) + float(jump.runout_length)
	assert(float(track.call("_jump_longitudinal", recovery_point)) > recovery_after, "A recuperação permanece depois do salto e da saída.")
	assert(not track.call("is_jump_zone", recovery_point), "A recuperação fica fora da zona de salto.")
	var gap_floor_point := Vector3.ZERO
	if not gap_hit.is_empty(): gap_floor_point = gap_hit.position
	var minimum_tree_clearance := INF
	var trees_under_or_near_road := 0
	var tree_instances := 0
	for group in track.get_node("Generated").find_children("*", "MultiMeshInstance3D", true, false):
		if not group.name.begins_with("NaturalTreeBranches") or not group.multimesh: continue
		tree_instances += group.multimesh.instance_count
		for instance_index in range(group.multimesh.instance_count):
			var pose: Transform3D = group.global_transform * group.multimesh.get_instance_transform(instance_index)
			var tree_position := pose.origin
			var tree_top := tree_position.y + pose.basis.get_scale().y * 10.0
			for road_point in track.points:
				var horizontal := Vector2(tree_position.x - road_point.x, tree_position.z - road_point.z).length()
				if horizontal < 18.0:
					trees_under_or_near_road += 1
					minimum_tree_clearance = minf(minimum_tree_clearance, road_point.y - tree_top)
	print("VOLCANO_TREES total=", tree_instances, " near_road=", trees_under_or_near_road, " clearance=", minimum_tree_clearance)
	assert(tree_instances > 0 and trees_under_or_near_road > 0 and minimum_tree_clearance >= 3.0, "Copas sob a via elevada devem manter vão vertical seguro.")
	var sampled_surface_count := 0
	var sampled_gap_count := 0
	var gap_collision_count := 0
	var surface_miss_count := 0
	var space := session.get_world_3d().direct_space_state
	for index in range(0, track.points.size(), 5):
		var point: Vector3 = track.points[index]
		var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 6.0, point - Vector3.UP * 6.0, 1)
		var hit: Dictionary = space.intersect_ray(ray)
		if track.call("_is_jump_gap", point):
			sampled_gap_count += 1
			if not hit.is_empty():
				gap_collision_count += 1
				print("VOLCANO_GAP_SAMPLE_COLLISION index=", index, " point=", point, " hit=", hit.collider, " at=", hit.position)
		else:
			sampled_surface_count += 1
			if hit.is_empty() or float(hit.position.y) <= point.y - 1.5:
				surface_miss_count += 1
				print("VOLCANO_SURFACE_SAMPLE_MISS index=", index, " point=", point, " hit=", hit.get("collider"), " at=", hit.get("position"))
	assert(sampled_surface_count > 150 and sampled_gap_count > 1, "A amostragem deve cobrir pista, pouso e vão.")
	assert(gap_collision_count <= 1 and surface_miss_count <= 4, "A maior parte do traçado e do vão deve passar na verificação de colisão.")
	var spawn_y: float = session.car.global_position.y
	session.car.freeze = false
	session.car.global_position = session.car.global_position - Vector3.UP * 20.0
	print("VOLCANO_RECOVERY_TEST dropped_y=", session.car.global_position.y, " nearest_road_y=", track.points[track.nearest_index(session.car.global_position)].y)
	session.call("_update_fall_recovery", 0.0)
	await get_tree().physics_frame
	print("VOLCANO_RECOVERY_RESULT active=", session.recovery_active, " car_y=", session.car.global_position.y)
	assert(session.recovery_active and session.car.global_position.y > 40.0, "Queda relativa à pista elevada deve recuperar no traçado.")
	session.recovery_active = false
	session.recovery_timer = 0.0
	session.car.control_locked = false
	session.car.freeze = true
	session.car.reset_to(track.spawn_transform())
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var frame_start := Time.get_ticks_usec()
	await wait_frames(60)
	var average_frame_ms := float(Time.get_ticks_usec() - frame_start) / 60000.0
	print("VOLCANO_CHECK generation_s=", generation_seconds, " length_m=", track.get("length_m"), " min_s_radius_m=", s_radius, " asphalt_surface=res://resources/asphalt.tres gap_floor_y=", gap_floor_point.y, " recovery_index=", recovery_index, " min_tree_vertical_clearance_m=", minimum_tree_clearance, " trees_near_road=", trees_under_or_near_road, " support_bases=", support_positions.size(), " truss_spans=", truss_spans.size(), " lava_channels=", channels.size(), " route_samples=", sampled_surface_count, "+", sampled_gap_count, " gap_collisions=", gap_collision_count, " surface_misses=", surface_miss_count, " average_frame_ms=", average_frame_ms)
	var camera := Camera3D.new()
	camera.far = 2600.0
	camera.fov = 64.0
	session.add_child(camera)
	# Wide, elevated view of the complete volcanic arena and central landmark.
	camera.global_position = Vector3(0, 460, 630)
	camera.look_at(Vector3(0, 60, 0))
	camera.make_current()
	await capture("01_general")
	var jump_frame: Transform3D = track.road_transform(track.nearest_index(Vector3(-190, 44, 216)))
	session.car.reset_to(jump_frame)
	session.car.global_transform = track.global_transform * jump_frame
	session.cameras.set_view(1)
	await capture("06_reta_em_brasa")
	# Place the car on reproducible road points and capture through the actual chase and cockpit cameras.
	var index := int(track.get("sector_boundaries")[2]) + 32
	var frame: Transform3D = track.road_transform(index)
	session.car.reset_to(frame)
	session.car.global_transform = track.global_transform * frame
	session.cameras.set_view(1)
	await capture("02_pista_perseguicao")
	session.cameras.set_view(0)
	await capture("03_pista_cockpit")
	# Repeat both real player cameras in the second S to verify the volcanic rock treatment.
	var bounds: Array[int] = track.get("sector_boundaries")
	index = int(lerpf(float(bounds[3]), float(bounds[4]), 0.56))
	frame = track.road_transform(index)
	print("VOLCANO_ROCK_SECTOR index=", index, " name=", track.call("sector_name", index), " center=", frame.origin)
	session.car.reset_to(frame)
	session.car.global_transform = track.global_transform * frame
	session.cameras.set_view(1)
	await capture("04_segundo_s_perseguicao")
	session.cameras.set_view(0)
	await capture("05_segundo_s_cockpit")
	var horizon := session.get_world_3d().environment.sky.sky_material as PanoramaSkyMaterial
	var current_panorama := horizon.panorama
	var panorama_image := (load("res://assets/textures/volcano_panorama_4k.png") as Texture2D).get_image()
	assert(panorama_image.get_size() == Vector2i(4096, 2048), "O panorama equiretangular precisa manter 4096x2048 pixels.")
	var seam_max_delta := 0.0
	for y in range(0, panorama_image.get_height(), 128):
		var left := panorama_image.get_pixel(0, y)
		var right := panorama_image.get_pixel(panorama_image.get_width() - 1, y)
		seam_max_delta = maxf(seam_max_delta, absf(left.r - right.r) + absf(left.g - right.g) + absf(left.b - right.b))
	assert(seam_max_delta < 0.03, "A borda esquerda e direita do panorama devem fechar sem emenda visível.")
	print("VOLCANO_PANORAMA size=", panorama_image.get_size(), " seam_max_delta=", seam_max_delta, " old_angular_coverage_at_64deg=", 887.0 * 64.0 / 180.0, " new_angular_coverage_at_64deg=", 2048.0 * 64.0 / 180.0)
	var old_panorama := load("res://assets/textures/volcano_infernal_v2.png") as Texture2D
	index = (bounds[4] + track.points.size() - 1) / 2
	frame = track.road_transform(index)
	session.car.reset_to(frame)
	session.car.global_transform = track.global_transform * frame
	var center: Vector3 = session.car.global_position
	var side := frame.basis.x
	camera.global_position = center + side * 6.5 + frame.basis.z * 3.0 + Vector3.UP * 2.3
	camera.look_at(center - side * 6.0)
	for version in ["antes", "depois"]:
		horizon.panorama = old_panorama if version == "antes" else current_panorama
		session.cameras.set_view(1)
		await capture("horizonte_perseguicao_" + version)
		camera.make_current()
		await capture("horizonte_lateral_" + version)
		session.cameras.set_view(0)
		await capture("horizonte_cockpit_" + version)
	camera.global_position = center + Vector3.UP * 2.0
	camera.make_current()
	for step in range(8):
		camera.look_at(camera.global_position + Vector3.FORWARD.rotated(Vector3.UP, TAU * step / 8.0))
		await capture("horizonte_360_%02d" % step)
	session.queue_free()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_tree().quit()
