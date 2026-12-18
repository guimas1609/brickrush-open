extends SceneTree

var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("run")

func check(value: bool,label: String) -> void:
	checks += 1
	print(("PASS: " if value else "FAIL: ")+label)
	if not value:
		failures += 1

func frames(count: int) -> void:
	for i: int in range(count):
		await process_frame

func run() -> void:
	if DisplayServer.get_name()!="headless":
		root.size = Vector2i(1920,1080)
	for split: bool in [false,true]:
		for name: String in ["P16.2","C19.2"]:
			for climate: int in range(2):
				var session: Node3D = load("res://scenes/weather_lab.tscn").instantiate()
				session.weather_index = climate
				session.visual_stage = 3
				root.add_child(session)
				if DisplayServer.get_name()!="headless" and checks==0:
					for i: int in range(12):
						await process_frame
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png("res://build/weather/menu.png")
				check(session.weather_picker.selected==climate,"menu respeita clima selecionado")
				session.start_session(name,split)
				session.car.driver.automated = true
				session.opponent.driver.automated = true
				if session.ai:
					session.ai.set_physics_process(false)
				for i: int in range(80):
					await physics_frame
				var controller: RefCounted = session.weather_controller
				var env: Environment = controller.environment
				var wet := climate==0
				check(controller.profile.rainy==wet and session.prototype_identity.prototype_name==name,"carro e clima independentes")
				var shared_world := true
				for viewport: SubViewport in session.split_views:
					shared_world = shared_world and viewport.world_3d==session.get_world_3d()
				check(shared_world,"telas renderizam o mesmo mundo dos carros")
				check(session.car.config==session.opponent.config and session.car.config==preload("res://resources/f1.tres"),"física e aderência compartilhadas intactas")
				check(session.car.grounded_wheels>=2 and session.opponent.grounded_wheels>=2,"pneus apoiados após acomodação")
				check(not env.volumetric_fog_enabled and env.fog_enabled,"somente neblina de distância")
				check(env.ssr_max_steps==(16 if split else 32),"orçamento automático de SSR")
				check(ProjectSettings.get_setting("rendering/environment/screen_space_reflection/half_size",true),"SSR permanece em meia resolução")
				check(controller.rig.look.shadow_lamps==(3 if wet else 0),"limite global de sombras dos postes")
				var lit := false
				for lamp: SpotLight3D in controller.rig.lamps:
					lit = lit or (lamp.visible and lamp.light_energy>0)
				check(lit==wet,"postes apagados no Sol")
				for fixture: StandardMaterial3D in controller.fixtures:
					check(fixture.emission_enabled==wet,"emissão da luminária respeita clima")
				var valid_probes: bool = session.lighting_pass.probes.size()==6
				for probe: ReflectionProbe in session.lighting_pass.probes:
					valid_probes = valid_probes and probe.update_mode==ReflectionProbe.UPDATE_ONCE and probe.cull_mask==1<<9
				check(valid_probes and session.look.reflection_resolution==256,"seis probes estáticas 256px sem carros")
				check(ProjectSettings.get_setting("rendering/reflections/reflection_atlas/reflection_size")==256 and ProjectSettings.get_setting("rendering/reflections/reflection_atlas/reflection_count")==6,"atlas do mundo criado com seis capturas de 256px")
				check(session.asphalt.material_override==controller.complete_asphalt,"novo piso aplicado ao circuito inteiro")
				check(is_equal_approx(controller.complete_asphalt.get_shader_parameter("wetness"),.95 if wet else 0.0),"piso seco/molhado correto")
				var valid_spray := true
				for spray: Node3D in session.tire_sprays:
					valid_spray = valid_spray and spray.enabled==wet and spray.quality_scale==(.375 if split else .75)
				check(valid_spray,"spray respeita clima e qualidade")
				var valid_lens := true
				for lens: CanvasLayer in session.lenses:
					valid_lens = valid_lens and lens.enabled==wet and lens.wetness==(.95 if wet else 0.0)
				check(valid_lens,"lentes secas em ambos os jogadores no Sol")
				check(session.audio_driver.rain_ambience_enabled==wet,"som de chuva respeita clima")
				if DisplayServer.get_name()!="headless":
					var audible: bool = is_instance_valid(session.audio_driver.rain_ambience) and session.audio_driver.rain_ambience.playing
					check(audible==wet,"voz real de chuva toca somente na Chuva")
					check(session.rain.visible==wet and session.rain.emitting==wet,"partículas GPU reais respeitam o clima")
				check(session.scenery_pass.near_chunk_limit==(2 if split else 3),"limite de árvores detalhadas por modo")
				var finishes := true
				for record: Dictionary in controller.car_finishes:
					finishes = finishes and record.material.normal_enabled==wet and not record.material.uv1_world_triplanar and is_equal_approx(record.material.metallic,record.metal)
				check(finishes,"gotas locais e materiais metálicos preservados")
				var dark_halo: bool = controller.halo_finishes.size()==2
				for material: StandardMaterial3D in controller.halo_finishes:
					dark_halo = dark_halo and material.metallic==0 and material.albedo_color.get_luminance()<.22
				check(dark_halo,"halo continua escuro e não metálico")
				check(session.assembly.model.materials.values()[0]!=session.opponent_assembly.model.materials.values()[0],"materiais dos carros independentes")
				if DisplayServer.get_name()!="headless" and "--capture" in OS.get_cmdline_user_args():
					await RenderingServer.frame_post_draw
					var shot := "accept_%s_%s_%s.png" % [name.replace(".","_"),"rain" if wet else "sun","split" if split else "single"]
					check(root.get_texture().get_image().save_png("res://build/weather/"+shot)==OK,"print real "+shot)
				var resource_count: int = session.get_child_count()
				for i: int in range(3):
					for keycode: int in [KEY_B,KEY_L,KEY_F6,KEY_G,KEY_K,KEY_T]:
						var key := InputEventKey.new()
						key.physical_keycode = keycode
						key.pressed = true
						session._unhandled_key_input(key)
						session._unhandled_key_input(key)
				check(session.get_child_count()==resource_count and controller.skies.size()==1,"comparações não criam objetos ou novos céus")
				if not wet:
					var dry: bool = not session.audio_driver.rain_ambience_enabled
					for material: ShaderMaterial in controller.surfaces:
						dry = dry and material.get_shader_parameter("wetness")==0.0
					for spray: Node3D in session.tire_sprays:
						dry = dry and not spray.enabled
					for lens: CanvasLayer in session.lenses:
						dry = dry and not lens.enabled
					check(dry,"B/L/F6/G/K/T não reintroduzem água no Sol")
				var positions: Array[Vector3] = []
				for probe: ReflectionProbe in session.lighting_pass.probes:
					positions.append(probe.position)
				await frames(8)
				var still := true
				for i: int in range(positions.size()):
					still = still and positions[i]==session.lighting_pass.probes[i].position
				check(still,"reflexos não recapturam por quadro")
				for view: int in range(3):
					session.cameras.set_view(view)
					if split:
						session.opponent_cameras.set_view(view)
					await frames(2)
					check(session.cameras.view_index==view,"três câmeras preservadas")
				for part: VehiclePart in session.car.parts:
					if part.detachable:
						session.car.detach_part(part)
				check(session.car.debris.size()==2,"asas continuam destacáveis")
				session._reset()
				await frames(3)
				check(session.car.debris.is_empty() and controller.profile.rainy==wet,"restauração preserva clima e recoloca asas")
				paused = true
				session.apply_weather()
				check(controller.profile.rainy==wet,"perfil pode reaplicar durante pausa")
				paused = false
				# Exercise idempotency, not an exposed in-race weather feature.
				for index: int in [1,0,1,0,climate]:
					session.weather_index = index
					session.apply_weather()
				check(controller.skies.size()==2 and session.get_child_count()==resource_count,"reaplicar perfis mantém dois céus no máximo")
				if DisplayServer.get_name()!="headless":
					var audible: bool = is_instance_valid(session.audio_driver.rain_ambience) and session.audio_driver.rain_ambience.playing
					check(audible==wet,"reaplicar Sol/Chuva restaura ou para a voz real")
				session.queue_free()
				await frames(4)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/weather"))
	var report := FileAccess.open("res://build/weather/"+("headless_tests.json" if DisplayServer.get_name()=="headless" else "gpu_tests.json"),FileAccess.WRITE)
	report.store_string(JSON.stringify({"checks":checks,"failures":failures,"combinations":8,"display":DisplayServer.get_name(),"captures":"--capture" in OS.get_cmdline_user_args()},"  "))
	print("WEATHER_TEST_RESULT checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
