extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var session = load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session)
	session.start_session(0)
	var ai := PrototypeAI.new()
	ai.car = session.car
	ai.track = session.track
	session.add_child(ai)
	var air_frames := 0
	var peak_speed := 0.0
	var longest_air := 0
	var current_air := 0
	for i in range(24000):
		await physics_frame
		peak_speed = maxf(peak_speed,session.car.linear_velocity.length()*3.6)
		if session.car.grounded_wheels==0:
			air_frames += 1
			current_air += 1
		else:
			current_air = 0
		longest_air = maxi(longest_air,current_air)
		if i%2400==0: print("DRIVE t=",i/120.0," nearest=",ai.nearest," speed=",session.car.linear_velocity.length()*3.6," recoveries=",ai.recovery_count)
		if ai.completed_circuits>0:
			print("LAP seconds=",i/120.0," recoveries=",ai.recovery_count," air_frames=",air_frames," peak_kmh=",peak_speed)
			var report := {"route_seconds":i/120.0,"timed_lap_seconds":session.last_lap,"lap_count":session.lap,"recoveries":ai.recovery_count,"air_frames":air_frames,"longest_air_seconds":longest_air/120.0,"peak_kmh":peak_speed,"detached_parts":session.car.debris.size(),"fixed_fps":120,"physics_hz":120}
			var file := FileAccess.open("res://build/cristo/stage3/drive_report.json",FileAccess.WRITE)
			file.store_string(JSON.stringify(report,"  "))
			quit(0 if ai.recovery_count==0 and session.lap>=1 and session.car.debris.is_empty() else 1)
			return
	print("FAIL no complete lap; recoveries=",ai.recovery_count," travel=",ai.travel)
	quit(1)


