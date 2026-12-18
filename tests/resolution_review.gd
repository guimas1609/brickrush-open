extends SceneTree

func _initialize() -> void: call_deferred("review")

func review() -> void:
	var selection = root.get_node("GameSelection")
	var old: int = selection.resolution_index
	selection.set_resolution(0)
	for i in 4: await process_frame
	assert(root.size == Vector2i(960, 540))
	var settings := ConfigFile.new()
	assert(settings.load("user://player_settings.cfg") == OK)
	assert(settings.get_value("video", "resolution") == 0)
	selection.set_resolution(old)
	print("RESOLUTION REVIEW PASSED")
	quit()
