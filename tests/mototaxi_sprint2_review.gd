extends Node

var checks := 0
var failures := 0

func _ready() -> void:
	call_deferred("run")

func expect(value: bool, label: String) -> void:
	checks += 1
	if not value: failures += 1
	print(("PASS " if value else "FAIL ")+label)

func frames(count: int) -> void:
	for i in count: await get_tree().process_frame

func physics_frames(count: int) -> void:
	for i in count: await get_tree().physics_frame

func capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)

func run() -> void:
	get_tree().root.size=Vector2i(1440,900)
	var folder="res://build/mototaxi_reconstrucao"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var selection=get_node("/root/GameSelection")
	DriverInput.configure()
	selection.selected_map="rio"; selection.reverse_track=false; selection.selected_mode="training"
	selection.selected_car=selection.index_for("mototaxi"); selection.launched_from_menu=true
	selection.mototaxi_outfit=0
	var p16_saved_color: Color=selection.garage_primary
	var garage=load("res://scripts/car_customization.gd").new()
	get_tree().root.add_child(garage)
	await frames(100)
	await capture(folder+"/garage_colete.png")
	var camera_azimuth:=atan2(2.6,-3.8)
	for angle in [["garage_frente",camera_azimuth-PI],["garage_lado",camera_azimuth-PI*.5],["garage_traseira",camera_azimuth]]:
		garage.pivot.rotation.y=angle[1]
		await frames(3)
		await capture(folder+"/"+angle[0]+".png")
	garage.pivot.rotation.y=0.0
	var moto_model=garage.preview_assembly.model
	expect(is_equal_approx(moto_model.front_steer.position.z,-.73) and is_equal_approx(moto_model.rear_wheel.position.z,.73) and is_equal_approx(moto_model.front_steer.position.y+moto_model.model.position.y,.375) and is_equal_approx(moto_model.rear_wheel.position.y+moto_model.model.position.y,.375),"eixos visuais alinham-se aos apoios físicos em z +/-0,82 e contato do pneu")
	expect(garage.preview_assembly.model.wrist_groups.size()==2,"duas mãos articuladas acompanham os punhos do guidão")
	expect(garage.preview_assembly.model.rider.get_node_or_null("ReflectiveMotoTaxiVest")!=null,"roupa clássica mostra colete com faixas refletivas")
	garage.viewport.get_texture().get_image().save_png("res://assets/ui/previews/cars/mototaxi.png")
	expect(garage.preview_assembly.model.get("front_wheel")!=null,"garagem carrega a moto real com roda dianteira montada")
	var outfit_picker:=garage.find_children("*","OptionButton",true,false)[0] as OptionButton
	outfit_picker.select(1); outfit_picker.item_selected.emit(1); await frames(40)
	if not garage.build_timer.is_stopped(): await garage.build_timer.timeout
	else: garage._build_preview()
	await frames(45)
	expect(garage.preview_assembly.model.identity.pilot_outfit==1,"preview recompõe a roupa selecionada antes da captura")
	expect(garage.preview_assembly.model.rider.get_node_or_null("ReflectiveMotoTaxiVest")==null,"macacão alternativo não recebe as faixas do colete")
	await capture(folder+"/garage_macacao.png")
	garage._save_mototaxi()
	expect(selection.mototaxi_garage_saved and selection.mototaxi_outfit==1,"personalização da moto e roupa salva em seção independente")
	var settings:=ConfigFile.new(); settings.load(selection.SETTINGS_PATH)
	expect(settings.has_section_key("garage_mototaxi","bike") and settings.has_section_key("garage_mototaxi","outfit"),"cores e roupa persistem na seção garage_mototaxi")
	expect(selection.garage_primary==p16_saved_color,"personalização salva da moto não altera a garagem do P16")
	selection.mototaxi_outfit=0; selection._save_settings()
	garage.queue_free(); await frames(4)
	var session=load("res://scenes/cristo_technic.tscn").instantiate()
	get_tree().root.add_child(session)
	session.start_session(0,selection.index_for("mototaxi"),-1)
	await physics_frames(150)
	session.car.driver.automated=true
	expect(session.car.upright_assist and session.car.wheel_positions.size()==4,"moto usa quatro pontos de apoio e assistência de equilíbrio")
	expect(session.assembly.model.identity.prototype_name=="MOTOTAXI LEGO","mototáxi selecionado no treino do Rio")
	session.car.freeze=false; session.car.driver.automated=true; session.car.driver.throttle=.65; session.car.driver.steering=.35
	await physics_frames(100)
	expect(session.car.linear_velocity.length()>.5 and absf(session.assembly.model.model.rotation.z)>.005,"acelerador move a moto e anima a inclinação ao esterçar")
	session.car.steer=.7; session.assembly.model.animate(session.car,.5)
	var steers_right: bool = session.assembly.model.front_steer.rotation.y>.15 and session.assembly.model.wrist_groups[0].rotation.y>.15
	var right_contact: bool = session.assembly.model.forearm_contact_error(0)<.06 and session.assembly.model.forearm_contact_error(1)<.06
	session.car.steer=-.7; session.assembly.model.animate(session.car,.5)
	var left_contact: bool = session.assembly.model.forearm_contact_error(0)<.06 and session.assembly.model.forearm_contact_error(1)<.06
	expect(steers_right and session.assembly.model.front_steer.rotation.y<-.15 and session.assembly.model.wrist_groups[0].rotation.y<-.15 and right_contact and left_contact,"antebraços, mãos e guidão mantêm contato nos dois sentidos")
	session.car.freeze=true; session.car.linear_velocity=Vector3.ZERO; session.car.driver.throttle=0; session.car.driver.steering=0; await physics_frames(60)
	expect(session.assembly.model.model.rotation.z<.03 and session.car.global_basis.y.dot(Vector3.UP)>.9,"moto recupera o prumo ao parar sem tombar")
	session.car.freeze=true; session.car.linear_velocity=Vector3.ZERO
	session.cameras.set_view(1); await frames(50); await capture(folder+"/rio_terceira_pessoa.png")
	session.cameras.set_view(0); await frames(50); await capture(folder+"/rio_primeira_pessoa.png")
	expect(session.cameras.view_count==2 and session.cameras.view_index==0,"alternância da câmera limitada a terceira e primeira pessoa")
	selection.explosion_enabled=true
	for expected_lives in [3,2,1,0]:
		session.car._apply_collision_damage()
		expect(session.car.durability==expected_lives,"sequência de durabilidade chega a %d" % expected_lives)
	expect(session.car.broken and session.car.durability==0,"quarta colisão inicia destruição após a sequência de quatro vidas")
	await physics_frames(16); await capture(folder+"/destruicao.png")
	var crash=session.car.get_node("LegoCrash")
	expect(crash.active and crash.wheel_debris.size()==2 and crash.wheel_debris[0].global_position.distance_to(crash.wheel_debris[1].global_position)>.3,"efeito solta e separa visualmente os dois pneus reais da moto")
	await physics_frames(240)
	expect(session.car.durability==4 and not crash.active,"moto remonta, recupera quatro vidas e encerra o efeito")
	expect(session.cameras.view_index==0,"a destruição termina e devolve a câmera anterior")
	selection.explosion_enabled=false
	session.car._apply_collision_damage()
	expect(session.car.durability==4,"com explosão desligada os impactos não consomem vidas")
	selection.explosion_enabled=true
	expect(selection.mototaxi_outfit==0 and selection.mototaxi_garage_saved,"colete padrão e personalização sobrevivem à remontagem")
	selection.selected_car=selection.index_for("p16lego")
	expect(selection.selected_identity().primary==selection.garage_primary,"P16 continua usando sua pintura independente")
	session.queue_free(); await frames(5)
	selection.selected_car=selection.index_for("mototaxi"); selection.selected_mode="training"; selection.selected_map="rio"
	var menu=load("res://scenes/main_menu.tscn").instantiate(); get_tree().root.add_child(menu); await frames(45)
	expect(menu.car_index==1 and menu.car_image.texture.resource_path.ends_with("mototaxi.png"),"menu usa a miniatura 3D real e restaura o Mototáxi no treino do Rio")
	menu.mode_index=3; menu.car_index=1; menu._refresh()
	expect(menu.car_index==0,"Mototáxi volta ao P16 ao sair do treino do Rio")
	menu.queue_free()
	await frames(5)
	selection.selected_car=selection.index_for("p16lego"); selection.selected_mode="training"
	var p16_session=load("res://scenes/cristo_technic.tscn").instantiate(); get_tree().root.add_child(p16_session)
	p16_session.start_session(0,selection.index_for("p16lego"),-1); await physics_frames(130)
	for i in 4: p16_session.car._apply_collision_damage()
	var p16_crash=p16_session.car.get_node("LegoCrash")
	expect(p16_crash.active and p16_crash.wheel_debris.size()==4,"efeito de destruição do P16 mantém suas quatro rodas")
	await physics_frames(240)
	expect(p16_session.car.durability==4 and not p16_crash.active,"P16 também remonta normalmente após o quarto impacto")
	print("MOTOTAXI SPRINT 2: ",checks," checks, ",failures," falhas")
	get_tree().quit(1 if failures else 0)
