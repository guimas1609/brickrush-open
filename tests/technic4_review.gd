extends SceneTree
var failures := 0
func check(ok: bool,label: String):
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures += 1
func _initialize(): call_deferred("run")
func frames(n: int):
	for i in range(n): await process_frame
func run():
	root.size = Vector2i(1440,900)
	var studio = load("res://scenes/technic_f1_studio.tscn").instantiate()
	root.add_child(studio)
	await frames(3)
	for c19: bool in [false,true]:
		studio.c19 = c19
		for previous: bool in [true,false]:
			studio.previous_generation = previous
			studio.rebuild()
			await frames(3)
			var model = studio.model
			var name: String = model.identity.prototype_name
			check(model.has_node("FrontWing") and model.has_node("RearWing") and model.has_node("HumanCockpit/ClosedCockpitFloor"),name+" asas e cockpit preservados")
			var wheels := 0
			for node in model.get_children():
				if node.name.begins_with("FrontWheel") or node.name.begins_with("RearWheel"): wheels += 1
			check(wheels==4,name+" quatro rodas independentes")
			if not previous:
				check(model.find_children("*","MultiMeshInstance3D",true,false).size()>=12,name+" estrutura com vigas perfuradas")
			if DisplayServer.get_name()!="headless":
				for view in [0,1,2,3,4]:
					studio.set_view(view)
					await frames(35)
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png("res://build/technic4/%s_view%d.png" % [name.replace(".","_"),view])
					print("CAPTURE ",name," view",view)
	print("TECHNIC4 failures=",failures)
	quit(1 if failures else 0)
