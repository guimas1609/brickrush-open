extends SceneTree

var session: Node3D
var camera: Camera3D
var stage := "before"
var directory := "res://build/refinement"

func _initialize() -> void: call_deferred("run")
func frames(n: int) -> void:
	for i in n: await process_frame
func capture(label: String) -> void:
	await frames(24)
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(directory+"/"+stage+"_"+label+".png")==OK)
	print("REFINEMENT_CAPTURE ",stage,"_",label)
func place_view(index: int, offset: Vector3, target: Vector3) -> void:
	var frame: Transform3D = session.track.road_transform(index)
	camera.global_position = frame*offset
	camera.look_at(frame*target)
	camera.make_current()
func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty(): stage=args[0]
	DirAccess.make_dir_recursive_absolute(directory)
	root.size=Vector2i(1440,900)
	var selection := root.get_node("GameSelection")
	selection.launched_from_menu=true
	selection.selected_car=selection.CAR_PATHS.find("res://resources/p16lego_identity.tres")
	selection.selected_weather="sun"
	session=load("res://scenes/egypt_pyramids.tscn").instantiate()
	root.add_child(session)
	session.car.driver.automated=true
	for i in 90: await physics_frame
	session.car.freeze=true
	session.cameras.motion_enabled=false
	camera=Camera3D.new(); camera.fov=55; camera.far=1800; session.add_child(camera)
	place_view(16,Vector3(17,12,26),Vector3(0,3,-3))
	await capture("start")
	var index: int=session.track.nearest_index(Vector3(-150,0,260))
	print("PYRAMID_CAPTURE_INDEX ",index," / ",session.track.points.size())
	place_view(index,Vector3(-17,9,22),Vector3(4,2,-9))
	await capture("pyramid")
	place_view(index,Vector3(0,15,10),Vector3(0,0,-10))
	await capture("curve")
	session.free()
	await process_frame
	for car_id: String in ["p16lego","c19lego","p163","p163lego"]:
		var car_path := "res://resources/"+car_id+"_identity.tres"
		var car_index: int=selection.CAR_PATHS.find(car_path)
		if car_index<0: continue
		selection.selected_car=car_index; selection.launched_from_menu=true
		session=load("res://scenes/egypt_pyramids.tscn").instantiate()
		root.add_child(session)
		session.car.driver.automated=true
		for i in 75: await physics_frame
		session.car.freeze=true
		session.cameras.motion_enabled=false
		camera=Camera3D.new(); camera.fov=48; camera.far=1800; session.add_child(camera)
		camera.global_position=session.car.to_global(Vector3(3.8,2.2,-5.2))
		camera.look_at(session.car.to_global(Vector3(0,-.08,-.15)))
		camera.make_current()
		await capture(car_id+"_body")
		session.cameras.set_view(0)
		await capture(car_id+"_cockpit")
		session.free()
		await process_frame
	quit()
