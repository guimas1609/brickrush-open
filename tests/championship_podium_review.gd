extends SceneTree

func _initialize() -> void: call_deferred("review")

func review() -> void:
	root.size = Vector2i(1280, 720)
	var podium = load("res://scripts/championship_podium.gd").new()
	podium.standings = [{"name":"PILOTO VERMELHO", "rank":1, "points":118}, {"name":"PILOTO AZUL", "rank":2, "points":94}, {"name":"PILOTO VERDE", "rank":3, "points":76}]
	root.add_child(podium)
	for i in 5: await process_frame
	assert(podium.get_child_count() == 2 and podium.get_child(1).stream != null)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/championship_podium_current.png")
	print("CHAMPIONSHIP PODIUM REVIEW PASSED")
	quit()
