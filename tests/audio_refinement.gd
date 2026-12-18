extends SceneTree

var failures := 0
var checks := 0
const OUTPUT := "res://build/audio_refinement/"

func _initialize() -> void:
	call_deferred("run")

func check(value: bool, label: String) -> void:
	checks += 1
	print(("PASS: " if value else "FAIL: ")+label)
	if not value:
		failures += 1

func wait(seconds: float) -> void:
	await create_timer(seconds).timeout

func save(capture: AudioEffectRecord, name: String) -> void:
	capture.set_recording_active(false)
	var stream := capture.get_recording()
	check(stream != null and stream.get_length()>1,"mixagem capturada: "+name)
	if stream:
		check(stream.save_to_wav(OUTPUT+name+".wav")==OK,"WAV salvo: "+name)

func run() -> void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	root.size = Vector2i(1280,720)
	var session: Node3D = load("res://scenes/modern_duel.tscn").instantiate()
	root.add_child(session)
	session.start_session("P16.2",true)
	session.car.driver.automated = true
	session.opponent.driver.automated = true
	await wait(.6)
	session.car.freeze = true
	session.opponent.freeze = true
	var sound: Node = session.audio_driver
	check(sound.user_reference and sound.refinement_enabled,"refinamento ativo no modo .2")
	var voices: int = sound.players.size()
	var buses := AudioServer.bus_count
	check(sound.impact_pool.size()==3,"pool de impacto fixo em três tipos")
	for voice: AudioStreamPlayer in [sound.recorded_low,sound.recorded_mid,sound.player]:
		check(voice.stream.format==AudioStreamWAV.FORMAT_16_BITS and voice.stream.get_length()>3,"sequência longa sem compressão")
	var capture := AudioEffectRecord.new()
	var bus := AudioServer.get_bus_index("RacingMix")
	AudioServer.add_bus_effect(bus,capture)
	for refined: bool in [false,true]:
		session.set_audio_refinement(refined)
		await wait(.4)
		check(sound.refinement_enabled==refined and sound.user_reference,"F8 mantém o motor de referência")
		check(sound.players.size()==voices and AudioServer.bus_count==buses,"comparação sem crescimento de vozes/buses")
		capture.set_recording_active(true)
		var start := Time.get_ticks_usec()
		var aligned := true
		while true:
			var t := (Time.get_ticks_usec()-start)/1000000.0
			if t>=12:
				break
			var revs := .10
			var load := .05
			var gear := 1
			if t>=1 and t<4:
				revs = .10+.9*(t-1)/3
				load = .9
			elif t>=4 and t<5.5:
				revs = .72+.25*(t-4)/1.5
				load = 1
				gear = 2
			elif t>=5.5 and t<8:
				revs = .97-.6*(t-5.5)/2.5
				load = 0
				gear = 2
			elif t>=8 and t<9:
				revs = .53-.33*(t-8)
				load = .10
			elif t>=9:
				revs = .38
				load = .3
			session.car.engine_rpm = lerpf(session.car.config.idle_rpm,session.car.config.redline_rpm,revs)
			session.car.engine_load = load
			session.car.gear = gear
			await process_frame
			if refined and t>1.2:
				var values: Array[AudioStreamPlayer] = [sound.recorded_low,sound.recorded_mid,sound.player]
				var reference_hz: float = values[0].pitch_scale*sound.recorded_anchors[0]
				for i: int in range(3):
					aligned = aligned and absf(values[i].pitch_scale*sound.recorded_anchors[i]-reference_hz)<.01
		save(capture,"refined_engine" if refined else "approved_engine")
		if refined:
			check(aligned,"todas as vozes compartilham a mesma trajetória de tom")
		check(not sound.shift.playing,"nenhum sample separado de marcha")
	# Isolate tire/impact recordings without changing their live gain laws.
	sound.set_process(false)
	for voice: AudioStreamPlayer in sound.players:
		voice.volume_db = -80
	capture.set_recording_active(true)
	session.car.linear_velocity = Vector3.ZERO
	session.car.tire_slip = 1
	session.car.grounded_wheels = 4
	for i: int in range(30):
		sound._process(1.0/60)
	check(sound.tires.volume_db<=-79,"volante no fim de curso parado não chia")
	session.car.linear_velocity = Vector3(0,0,-22)
	session.car.tire_slip = .85
	for i: int in range(60):
		sound._process(1.0/60)
	for voice: AudioStreamPlayer in sound.players:
		if voice!=sound.tires:
			voice.volume_db = -80
	check(sound.tires.volume_db>-40,"derrapagem com velocidade ativa borracha")
	await wait(1.4)
	session.car.grounded_wheels = 0
	for i: int in range(120):
		sound._process(1.0/60)
	for voice: AudioStreamPlayer in sound.players:
		if voice!=sound.tires:
			voice.volume_db = -80
	check(sound.tires.volume_db<=-79,"pneus em voo silenciam o atrito")
	await wait(.3)
	save(capture,"tires")
	for voice: AudioStreamPlayer in sound.players:
		voice.volume_db = -80
	capture.set_recording_active(true)
	var serial: int = sound.impact_serial
	sound._impact(.01)
	check(sound.impact_serial==serial,"microcontato não produz pancada")
	for strength: float in [.15,.45,.90]:
		session.car.impact.emit(strength)
		await wait(.8)
	save(capture,"impacts")
	check(sound.impact_serial==serial+3,"sinal físico usa três intensidades de impacto")
	for i: int in range(30):
		sound._impact(.9)
	check(sound.players.size()==voices and sound.impact_pool[2].max_polyphony==2,"impactos rápidos mantêm pool limitado")
	sound.muted = true
	sound._process(.2)
	var stopped := true
	for voice: AudioStreamPlayer in sound.impact_pool:
		stopped = stopped and not voice.playing
	check(stopped,"mute interrompe todos os impactos")
	sound.muted = false
	sound._impact(.9)
	sound._reset()
	stopped = true
	for voice: AudioStreamPlayer in sound.impact_pool:
		stopped = stopped and not voice.playing
	check(stopped and sound.tire_activity==0,"restauração limpa impactos e atrito")
	sound.set_process(true)
	paused = true
	await process_frame
	check(sound.player.stream_paused and sound.tires.stream_paused,"pausa suspende motor e pneus")
	paused = false
	await process_frame
	var key := InputEventKey.new()
	key.pressed = true
	key.physical_keycode = KEY_F8
	session._unhandled_key_input(key)
	await wait(.4)
	check(not sound.refinement_enabled and sound.recorded_low.stream.get_length()<1,"F8 recupera exatamente o banco aprovado")
	session._unhandled_key_input(key)
	await wait(.4)
	check(sound.refinement_enabled and sound.recorded_low.stream.get_length()>3,"F8 retorna aos ciclos longos")
	session.set_reference_audio(false)
	await wait(.4)
	check(not sound.user_reference and sound.player.bus=="RacingMix","F7 preserva alternativa V12")
	session.set_reference_audio(true)
	await wait(.4)
	check(sound.user_reference and sound.players.size()==voices,"retorno à referência sem recriar pool")
	AudioServer.remove_bus_effect(bus,AudioServer.get_bus_effect_count(bus)-1)
	session.set_lens(false)
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(OUTPUT+"integration.png")==OK,"print real do comparativo F8")
	session.queue_free()
	await process_frame
	await process_frame
	check(AudioServer.get_bus_index("RacingMix")==-1 and AudioServer.get_bus_index("ReferenceEngine")==-1,"limpeza dos buses de áudio")
	var file := FileAccess.open(OUTPUT+"runtime.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"checks":checks,"failures":failures,"voices":voices,"impact_pool":3},"  "))
	print("AUDIO_REFINEMENT_RESULT checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
