extends SceneTree
var failures:=0
func _initialize(): call_deferred("run")
func check(ok: bool,label: String):
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures+=1
func run():
	var session=load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session)
	session.start_session(0,0,1)
	for i in range(5): await process_frame
	check(session.engine_voices.size()==2,"duas vozes de motor no Rio")
	var first=session.engine_voices[0]
	var second=session.engine_voices[1]
	check(first.rio_classic_mix and second.rio_classic_mix,"clássico ajustado padrão")
	check(first.rio_wind_enabled and not second.rio_wind_enabled,"uma camada de vento compartilhada")
	check(first.rio_engine_gain_db==-4 and second.rio_engine_gain_db==-4,"ganho equilibrado em duas telas")
	if DisplayServer.get_name()!="headless":
		check(first.rio_bus!=second.rio_bus and first.rio_filter!=second.rio_filter,"filtros e buses exclusivos por motor")
		check(first.recorded_low.stream.resource_path=="" or first.recorded_low.stream.get_length()>0,"ciclos anteriores preservados e carregados")
	var bus_count:=AudioServer.bus_count
	for iteration in range(4):
		session.audio_preset=iteration%2
		session._configure_audio()
	check(AudioServer.bus_count==bus_count,"alternância de áudio não acumula buses")
	var event:=InputEventKey.new()
	event.pressed=true
	event.physical_keycode=KEY_F7
	var previous: int=session.audio_preset
	session._unhandled_key_input(event)
	check(session.audio_preset==1-previous,"F7 compara os perfis durante o treino")
	paused=true
	for i in range(3): await process_frame
	paused=false
	session.queue_free()
	await process_frame
	print("RIO_AUDIO_MIX failures=",failures)
	quit(1 if failures else 0)
