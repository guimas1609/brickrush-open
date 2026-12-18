extends SceneTree
func _initialize(): call_deferred("run")
func frames(n: int):
	for i in range(n): await process_frame
func run():
	var session=load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session); session.start_session(0,root.get_node("GameSelection").index_for("p16lego"),root.get_node("GameSelection").index_for("c19lego"))
	session.car.driver.automated=true; session.duo.car.driver.automated=true
	for i in range(120): await physics_frame
	session.cameras.set_view(0); session.duo.cameras.set_view(0)
	var first_count: int=session.recovery_count
	var second_count: int=session.duo.recovery_count
	var at: Vector3=session.car.position
	session.car.driver.throttle=.35
	var crash=session.duo.car.get_node("LegoCrash")
	session.duo.car.impact.emit(.8)
	var independent: bool=crash.active and not session.car.freeze and session.cameras.view_index==0 and session.duo.cameras.view_index==1
	await frames(135)
	var restored: bool=not crash.active and session.duo.recovery_count==second_count+1 and session.recovery_count==first_count and session.duo.cameras.view_index==0
	var moving: bool=session.car.position.distance_to(at)>.3
	print("LEGO_CRASH_DUO independent=",independent," restored=",restored," other_player_moving=",moving)
	quit(0 if independent and restored and moving else 1)
