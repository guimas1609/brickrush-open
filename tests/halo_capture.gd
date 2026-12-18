extends "res://tests/refinement_capture.gd"

func run() -> void:
	stage="halo_lowered"
	DirAccess.make_dir_recursive_absolute(directory)
	root.size=Vector2i(1440,900)
	var selection := root.get_node("GameSelection")
	selection.selected_car=selection.index_for("p163lego")
	selection.selected_weather="sun"
	selection.launched_from_menu=true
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
	await capture("p163lego_body")
	session.cameras.set_view(0)
	await capture("p163lego_cockpit")
	quit()
