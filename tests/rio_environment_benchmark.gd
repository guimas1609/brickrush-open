extends SceneTree
func _initialize(): call_deferred("run")
func frames(n: int):
	for i in range(n): await process_frame
func run():
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var phase: String="baseline" if "--baseline" in OS.get_cmdline_user_args() else "final"
	var selected_case: int=-1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--case="): selected_case=int(arg.trim_prefix("--case="))
	var output: String="res://build/rio_etapas/benchmark_"+phase
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	var viewport:=SubViewport.new()
	viewport.size=Vector2i(1280,720)
	viewport.own_world_3d=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	for climate in [0,1]:
		for duo in [false,true]:
			if selected_case>=0 and selected_case!=climate*2+int(duo): continue
			var session=load("res://scenes/cristo_technic.tscn").instantiate()
			viewport.add_child(session)
			session.start_session(climate,0,1 if duo else -1)
			session.car.driver.automated=true
			session.car.freeze=true
			session.recovery_cooldown=10000.0
			if duo:
				session.duo.car.driver.automated=true
				session.duo.car.freeze=true
			await frames(90)
			var times: Array[float]=[]
			var label: String=("rain" if climate else "sun")+("_duo" if duo else "_solo")
			for i in range(session.track.points.size()):
				var pose: Transform3D=session.track.road_transform(i)
				session.car.global_transform=pose
				session.car.reset_physics_interpolation()
				session.last_safe_index=i
				if duo:
					session.duo.car.global_transform=session.track.road_transform((i+9)%session.track.points.size())
					session.duo.car.reset_physics_interpolation()
				var start:=Time.get_ticks_usec()
				await process_frame
				await RenderingServer.frame_post_draw
				times.append((Time.get_ticks_usec()-start)/1000.0)
				if i==400: viewport.get_texture().get_image().save_png(output+"/"+label+".png")
				if i%250==0: print("PROGRESS ",phase," ",label," ",i,"/763")
			var mean:=0.0
			var slow:=0
			for ms in times:
				mean+=ms
				if ms>33.333: slow+=1
			mean/=times.size()
			times.sort()
			var report: Dictionary={"phase":phase,"climate":climate,"duo":duo,"resolution":[1280,720],"frames":times.size(),"length_m":session.track.length_m,"mean_ms":mean,"p95_ms":times[int(times.size()*.95)],"over_33ms":slow,"method":"Full 763-point deterministic route replay, frozen physics, fixed-fps 60, always-updating offscreen viewport, vsync disabled; wall frame submission time, not a GPU-only measurement. Screenshot readbacks excluded."}
			FileAccess.open(output+"/"+label+".json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
			print("BENCHMARK ",JSON.stringify(report))
			session.queue_free()
			await frames(4)
	quit()
