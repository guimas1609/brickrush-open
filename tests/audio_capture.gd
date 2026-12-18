extends SceneTree

var failures: int = 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool,label: String) -> void:
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures += 1

func run() -> void:
	if DisplayServer.get_name()=="headless":
		push_error("Este teste precisa de renderização e áudio reais")
		quit(2)
		return
	var session: Node3D = load("res://scenes/test_area.tscn").instantiate()
	root.add_child(session)
	var car: RacingCar = session.car
	car.driver.automated = true
	var sound: Node
	for child: Node in session.get_children():
		if child.get_script()==preload("res://scripts/engine_sound.gd"): sound = child
	sound.add_v12_profile(true)
	var user_reference := "--reference" in OS.get_cmdline_user_args()
	var refined := "--refined" in OS.get_cmdline_user_args()
	if user_reference:
		sound.request_refinement(refined)
		sound.request_reference(true)
	await create_timer(1.0).timeout
	if user_reference:
		check(sound.user_reference,"ensaio físico usa referência autorizada")
	for voice: AudioStreamPlayer in [sound.recorded_low,sound.recorded_mid,sound.player]:
		var source: AudioStreamWAV = voice.stream
		check(source.format==AudioStreamWAV.FORMAT_16_BITS,"ciclo gravado usa PCM de 16 bits")
		check(absf(float(source.loop_end)/source.mix_rate-source.get_length())<0.001,"repetição cobre a duração real do ciclo")
	var capture := AudioEffectRecord.new()
	var bus := AudioServer.get_bus_index("RacingMix")
	AudioServer.add_bus_effect(bus,capture)
	capture.set_recording_active(true)
	print("AUDIO_PHASE idle")
	await create_timer(3.0).timeout
	car.reset_to(Transform3D(Basis.IDENTITY,Vector3(-43,0.82,180)))
	await create_timer(0.5).timeout
	print("AUDIO_PHASE progressive acceleration")
	for step: int in range(4):
		car.driver.throttle = float(step+1)/4.0
		await create_timer(1.0).timeout
	print("AUDIO_PHASE full load and shifts")
	car.driver.throttle = 1
	await create_timer(3.0).timeout
	print("AUDIO_PHASE overrun")
	car.driver.throttle = 0
	await create_timer(1.5).timeout
	print("AUDIO_PHASE braking and reverse")
	car.driver.brake = 1
	await create_timer(6.0).timeout
	check(car.reversing,"sequência de áudio inclui ré real")
	capture.set_recording_active(false)
	var recording := capture.get_recording()
	var path := "res://build/reference_engine_driving_review.wav" if user_reference else "res://build/engine_driving_review.wav"
	if user_reference and refined:
		path = "res://build/refined_engine_driving_review.wav"
	check(recording!=null and recording.get_length()>15,"mixagem do jogo capturada para avaliação")
	if recording!=null: recording.save_to_wav(path)
	AudioServer.remove_bus_effect(bus,AudioServer.get_bus_effect_count(bus)-1)
	var paused_rpm := car.engine_rpm
	paused = true
	await process_frame
	await process_frame
	check(car.engine_rpm==paused_rpm,"pausa mantém estado do motor")
	paused = false
	print("Audio review: ",ProjectSettings.globalize_path(path))
	session.queue_free()
	await process_frame
	quit(0 if failures==0 else 1)
