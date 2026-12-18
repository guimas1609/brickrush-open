extends SceneTree
var failures: int = 0
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool,label: String) -> void:
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok:
		failures += 1
func _run() -> void:
	var session: Node3D = load("res://scenes/reference_stage.tscn").instantiate()
	root.add_child(session)
	var rig: Node3D = session.get_node("EnvironmentLighting")
	var car: RacingCar = session.car
	car.freeze = true
	car.driver.automated = true
	rig.set_process(false)
	check(rig.get_node("ForestHorizon").cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"panorama não lança sombras")
	var image := preload("res://assets/textures/forest_panorama.png").get_image()
	check(image.detect_alpha()!=Image.ALPHA_NONE and image.get_width()>=2000,"panorama tem transparência real")
	var probes: Array[Node] = rig.find_children("TrackReflection*","ReflectionProbe",false,false)
	check(probes.size()==6,"seis capturas locais distribuídas")
	var static_only := true
	for probe: ReflectionProbe in probes:
		static_only = static_only and probe.cull_mask==(1<<9) and probe.update_mode==ReflectionProbe.UPDATE_ONCE
	check(static_only,"reflexos estáticos capturam apenas cenário")
	var car_excluded := true
	for visual: Node in car.find_children("*","VisualInstance3D",true,false):
		car_excluded = car_excluded and visual.layers & (1<<9)==0
	check(car_excluded,"carro não aparece nas capturas estáticas")
	check(int(ProjectSettings.get_setting("rendering/reflections/reflection_atlas/reflection_size"))==session.look.reflection_resolution,"resolução dos reflexos segue EnvironmentLook")
	var budget := true
	var smooth := true
	for index: int in range(0,session.track.points.size(),9):
		car.global_position = session.track.points[index]+Vector3.UP
		for frame: int in range(45):
			var before: Array[float] = []
			for light: SpotLight3D in rig.lamps:
				before.append(light.shadow_opacity)
			rig._process(1.0/60.0)
			var count := 0
			for i: int in range(rig.lamps.size()):
				var light: SpotLight3D = rig.lamps[i]
				if light.shadow_enabled:
					count += 1
				smooth = smooth and absf(light.shadow_opacity-before[i])<=0.05
			budget = budget and count<=3
	check(budget,"no máximo três postes com sombras durante todo o circuito")
	check(smooth,"troca de sombras usa transição gradual")
	car.reset_to(session.track.spawn_transform())
	var cleared := true
	for light: SpotLight3D in rig.lamps:
		cleared = cleared and not light.shadow_enabled
	check(cleared,"reposicionamento reinicia seleção de sombras")
	check(rig.process_mode==Node.PROCESS_MODE_PAUSABLE,"pausa interrompe atualização de iluminação")
	var trees := session.find_children("DetailedTrees*","MultiMeshInstance3D",true,false)
	var lods := not trees.is_empty()
	for tree: Node in trees:
		lods = lods and tree.is_processing() and tree.near_mesh.resource_path.ends_with("tree_near.res")
	check(lods,"árvores próximas têm folhagem densa e LOD ativo")
	session.queue_free()
	await process_frame
	await create_timer(0.1).timeout
	quit(0 if failures==0 else 1)
