extends SceneTree
func _initialize(): call_deferred("run")
func run():
	root.size=Vector2i(1280,800)
	var session=load("res://scenes/cristo_technic.tscn").instantiate(); root.add_child(session)
	for i in range(5): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/local_race/menu_monitors.png")
	quit()
