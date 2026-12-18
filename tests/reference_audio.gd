extends SceneTree

var failures := 0
var checks := 0
const OUTPUT := "res://build/reference_audio/"

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok:
		failures += 1

func run() -> void:
	if DisplayServer.get_name() == "headless":
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	root.size = Vector2i(1280,720)
	var session: Node3D = load("res://scenes/modern_duel.tscn").instantiate()
	root.add_child(session)
	session.start_session("P16.2",true)
	# This regression deliberately preserves the first, user-approved reference bank.
	session.set_audio_refinement(false)
	session.car.driver.automated = true
	session.opponent.driver.automated = true
	await create_timer(.6).timeout
	session.car.freeze = true
	session.opponent.freeze = true
	var sound: Node = session.audio_driver
	check(sound != null and sound.user_reference,"entrada .2 ativa referência por padrão")
	var buses := AudioServer.bus_count
	var voice_count: int = sound.players.size()
	check(sound.player.bus == "ReferenceEngine" and sound.wind.bus == "RacingMix" and sound.rain_ambience.bus == "RacingMix", "filtro exclusivo do motor")
	var engines := 0
	for child: Node in session.get_children():
		if child.get_script() == preload("res://scripts/engine_sound.gd"):
			engines += 1
	check(engines==1,"tela dividida mantém um motor e uma ambiência")
	for voice: AudioStreamPlayer in [sound.recorded_low,sound.recorded_mid,sound.player]:
		var stream: AudioStreamWAV = voice.stream
		check(stream.format==AudioStreamWAV.FORMAT_16_BITS and stream.mix_rate==44100,"PCM 16-bit 44,1 kHz")
		check(stream.loop_end==int(round(stream.get_length()*stream.mix_rate)),"loop usa quadros da duração real")
	var capture := AudioEffectRecord.new()
	var bus := AudioServer.get_bus_index("RacingMix")
	AudioServer.add_bus_effect(bus,capture)
	for revised: bool in [false,true]:
		session.set_reference_audio(revised)
		await create_timer(.5).timeout
		check(sound.user_reference==revised,"alternância concluída após fade")
		check(sound.players.size()==voice_count and AudioServer.bus_count==buses,"comparação não acumula vozes ou buses")
		var low_cutoff := 0.0
		var cutoff_checked := false
		var shifts_checked := 0
		capture.set_recording_active(true)
		# Controlled bench sequence: identical RPM/load history, not an endurance drive.
		var clock_start := Time.get_ticks_usec()
		while true:
			var time := (Time.get_ticks_usec()-clock_start)/1000000.0
			if time >= 9.5:
				break
			var revs := 0.0
			var load := .05
			var gear := 1
			if time >= 1 and time < 4:
				revs = (time-1)/3
				load = .85
			elif time >= 4 and time < 5:
				revs = .74 + (time-4)*.2
				load = 1.0
				gear = 2
			elif time >= 5 and time < 7:
				revs = .94 - (time-5)*.3
				load = 0
				gear = 2
			elif time >= 7 and time < 8:
				revs = .55 - (time-7)*.5
				load = .10
			session.car.engine_rpm = lerpf(session.car.config.idle_rpm,session.car.config.redline_rpm,revs)
			session.car.engine_load = load
			session.car.gear = gear
			await process_frame
			if revised and time >= .75 and low_cutoff==0:
				low_cutoff = sound.reference_filter.cutoff_hz
			if revised and time >= 3.75 and not cutoff_checked:
				check(sound.reference_filter.cutoff_hz > low_cutoff+5000,"carga abre filtro em vez de só aumentar volume")
				cutoff_checked = true
			if (time >= 4.1 and shifts_checked==0) or (time >= 7.1 and shifts_checked==1):
				check(not sound.shift.playing,"troca sem sample avulso")
				shifts_checked += 1
		capture.set_recording_active(false)
		var recording := capture.get_recording()
		check(recording != null and recording.get_length()>=9,"captura real do mixer")
		if recording:
			check(recording.save_to_wav(OUTPUT+("reference" if revised else "previous")+".wav")==OK,"WAV de comparação salvo")
	# Exercise the actual key path, keeping sample count bounded.
	var key := InputEventKey.new()
	key.pressed = true
	key.physical_keycode = KEY_F7
	session._unhandled_key_input(key)
	await create_timer(.4).timeout
	check(not sound.user_reference and sound.player.bus=="RacingMix","F7 retorna ao perfil anterior")
	session._unhandled_key_input(key)
	await create_timer(.4).timeout
	check(sound.user_reference and sound.players.size()==voice_count and AudioServer.bus_count==buses,"F7 restaura referência sem crescimento")
	sound.muted = true
	await create_timer(.2).timeout
	var silent := true
	for voice: AudioStreamPlayer in sound.players:
		silent = silent and (not voice.playing or voice.volume_db<=-79)
	check(silent,"mute cobre todas as vozes")
	sound.muted = false
	await create_timer(.2).timeout
	paused = true
	await process_frame
	check(sound.player.stream_paused,"pausa suspende o motor")
	paused = false
	await process_frame
	check(not sound.player.stream_paused,"retomar libera áudio")
	sound.car.repositioned.emit()
	check(sound.shift_time==0 and not sound.collision.playing,"restauração limpa feedback de troca e impacto")
	AudioServer.remove_bus_effect(bus,AudioServer.get_bus_effect_count(bus)-1)
	session.set_lens(false)
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(OUTPUT+"integration.png")==OK,"print real da integração")
	session.queue_free()
	await process_frame
	await process_frame
	check(AudioServer.get_bus_index("ReferenceEngine")==-1 and AudioServer.get_bus_index("RacingMix")==-1,"encerramento remove buses próprios")
	var file := FileAccess.open(OUTPUT+"runtime.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"checks":checks,"failures":failures,"bench_nominal_seconds":9.5,"physical_controllers_tested":false},"  "))
	print("REFERENCE_AUDIO_RESULT checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
