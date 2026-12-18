extends SceneTree
var failures:=0
func _initialize(): call_deferred("run")
func frames(n: int):
	for i in range(n): await process_frame
func check(ok: bool,label: String):
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures+=1
func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/local_race"))
	root.size=Vector2i(1280,800)
	var session=load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session)
	await frames(3); await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/local_race/menu.png")
	var windows: bool="--windows" in OS.get_cmdline_user_args()
	session.mode_picker.select(2 if windows else 1)
	session.map_picker.select(1 if "--oval" in OS.get_cmdline_user_args() else 0)
	session.start_session(0,root.get_node("GameSelection").index_for("c19lego"),root.get_node("GameSelection").index_for("p16lego"))
	session.car.driver.automated=true; session.duo.car.driver.automated=true
	var race=session.duo.get_node("LocalRace") if session.duo.has_node("LocalRace") else null
	if race==null:
		for child in session.duo.get_children():
			if child.get_script()==load("res://scripts/local_race.gd"): race=child
	check(race!=null,"corrida criada com contagem e ranking")
	if race==null: quit(1); return
	race.score_path="res://build/local_race/test_ranking.cfg"; race.wins={}
	check(session.car.freeze and session.duo.car.freeze,"ambos os carros presos na largada")
	session.duo._checkpoint(session.car,0,true)
	check(not session.lap_running and session.expected_checkpoint==0,"checkpoints ignorados durante a contagem")
	check(session.assembly.identity.prototype_name=="C19LEGO" and session.assembly.model.has_node("FixedBodywork"),"C19LEGO selecionado com adesivos e acabamento próprio")
	await frames(40)
	await RenderingServer.frame_post_draw
	for i in range(2): session.duo.split_views[i].get_texture().get_image().save_png("res://build/local_race/countdown_%d.png" % i)
	await frames(160)
	check(race.phase=="racing" and not session.car.freeze and not session.duo.car.freeze,"VAI libera os dois carros simultaneamente")
	check(session.lap_running and session.duo.running and session.expected_checkpoint==1,"primeira volta começa no VAI, sem exigir volta extra de aquecimento")
	check(session.duo.split_views[0].world_3d==session.duo.split_views[1].world_3d,"jogadores compartilham mapa e clima")
	if windows:
		check(session.duo.display_windows.size()==2,"duas janelas nativas configuradas para os monitores")
		print("MONITORS detected=",DisplayServer.get_screen_count()," selected=",session.monitor_ids)
		for i in range(2):
			print("WINDOW ",i," viewport=",session.duo.split_views[i].size)
			session.duo.display_windows[i].get_texture().get_image().save_png("res://build/local_race/monitor_%d.png" % i)
	# Exercise the actual ordered checkpoint lap counter, without waiting for three driven laps.
	session.duo._checkpoint(session.car,0,true)
	for lap in range(3):
		for gate in [1,2,3,4,0]: session.duo._checkpoint(session.car,gate,true)
	await frames(2)
	check(race.phase=="finished" and race.winner==0,"três voltas válidas declaram o vencedor")
	var name: String=session.player_names[0]
	check(int(race.wins.get(name,0))==1,"vitória registrada uma única vez")
	race.finish(0)
	check(int(race.wins[name])==1,"evento repetido não duplica vitória")
	var file:=ConfigFile.new(); file.load(race.score_path)
	check(int(file.get_value("ranking","wins",{}).get(name,0))==1,"ranking salvo em disco")
	await RenderingServer.frame_post_draw
	session.duo.split_views[0].get_texture().get_image().save_png("res://build/local_race/winner.png")
	race.begin()
	check(race.phase=="countdown" and session.lap==0 and session.duo.lap==0 and int(race.wins[name])==1,"revanche zera a corrida e preserva o ranking")
	print("LOCAL_RACE failures=",failures," map=",session.selected_map)
	quit(1 if failures else 0)
