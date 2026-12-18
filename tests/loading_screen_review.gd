extends SceneTree

var action_ran := false

func _initialize() -> void: call_deferred("review")

func review() -> void:
	root.size = Vector2i(1280, 720)
	var screen = root.get_node("LoadingScreen")
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_mute(bus, false)
	assert(screen.begin())
	assert(screen.loading and screen.overlay.visible and AudioServer.is_bus_mute(bus))
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/loading_screen_current.png")
	screen.finish()
	assert(not screen.loading and not AudioServer.is_bus_mute(bus))
	AudioServer.set_bus_mute(bus, true)
	assert(screen.begin())
	screen.finish()
	assert(AudioServer.is_bus_mute(bus))
	AudioServer.set_bus_mute(bus, false)
	screen.run_action(func(): action_ran = true; assert(AudioServer.is_bus_mute(bus)))
	for i in 8: await process_frame
	assert(action_ran and not screen.loading and not AudioServer.is_bus_mute(bus))
	print("LOADING SCREEN REVIEW PASSED")
	quit()
