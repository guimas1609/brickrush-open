extends SceneTree

func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	root.size = Vector2i(1280, 720)
	var selection: Node = root.get_node("GameSelection")
	selection.selected_mode = "local"
	selection.selected_map = "interlagos"
	selection.launched_from_menu = true
	var session: Node3D = load("res://scenes/interlagos.tscn").instantiate()
	root.add_child(session)
	for i in 90: await physics_frame
	var effect: Node
	for child in session.get_children():
		if child.get_script() == load("res://scripts/rio_motion.gd"):
			effect = child
			break
	assert(effect != null, "O efeito de velocidade compartilhado não foi instalado em Interlagos")
	session.cameras.set_view(1)
	session.car.freeze = true
	session.car.linear_velocity = -session.car.global_basis.z * 40.0
	for i in 60: await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	root.get_texture().get_image().save_png("res://build/prototype_speed_feedback_current.png")
	session.cameras.set_view(0)
	for i in 60: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/prototype_speed_feedback_cockpit.png")
	session.cameras.set_view(2)
	for i in 60: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/prototype_speed_feedback_distant.png")
	var intense_strength: float = effect.strength
	effect.preset = 1
	for i in 60: await process_frame
	var gentle_strength: float = effect.strength
	assert(gentle_strength < intense_strength, "O preset gentil deve reduzir o efeito")
	effect.preset = 2
	for i in 2: await process_frame
	assert(effect.strength == 0.0 and not effect.rect.visible, "O preset desligado deve ocultar o efeito")
	assert(session.cameras.arcade_chase_fov_delta == 0.0 and session.cameras.arcade_cockpit_fov_delta == 0.0 and session.cameras.arcade_distant_fov_delta == 0.0, "Desligar o efeito deve restaurar as três câmeras")
	effect.preset = 0
	session.cameras.motion_enabled = false
	for i in 2: await process_frame
	assert(effect.strength == 0.0 and not effect.rect.visible, "A opção de movimento deve desligar o efeito periférico")
	assert(session.cameras.arcade_chase_fov_delta == 0.0 and session.cameras.arcade_cockpit_fov_delta == 0.0 and session.cameras.arcade_distant_fov_delta == 0.0, "A opção de movimento deve restaurar as três câmeras")
	print("SPEED_FEEDBACK strength=", intense_strength, " gentle=", gentle_strength, " off=checked, camera_motion=checked, chase_fov_delta=", session.cameras.arcade_chase_fov_delta, " cockpit_fov_delta=", session.cameras.arcade_cockpit_fov_delta, " distant_fov_delta=", session.cameras.arcade_distant_fov_delta)
	session.queue_free()
	await process_frame
	quit()
