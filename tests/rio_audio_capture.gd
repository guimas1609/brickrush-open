extends SceneTree
func _initialize(): call_deferred("run")
func run():
	DriverInput.configure()
	var revised: bool="--after" in OS.get_cmdline_user_args()
	Engine.max_fps=60
	var world:=Node3D.new()
	root.add_child(world)
	var car:=RacingCar.new()
	car.freeze=true
	car.build_default_visuals=false
	world.add_child(car)
	car.driver.automated=true
	var sound:=preload("res://scripts/engine_sound.gd").new()
	sound.car=car
	world.add_child(sound)
	sound.add_v12_profile()
	if revised: sound.configure_rio_mix(true)
	await create_timer(.5).timeout
	var recorder:=AudioEffectRecord.new()
	var bus:=AudioServer.get_bus_index("RacingMix")
	AudioServer.add_bus_effect(bus,recorder)
	recorder.set_recording_active(true)
	for i in range(630):
		var t:=i/60.0
		var rpm:=3500.0
		var load:=0.0
		if t>=1 and t<5:
			rpm=lerpf(4000,14500,(t-1)/4)
			load=.9
		elif t>=5 and t<7:
			rpm=lerpf(10300,14500,(t-5)/2)
			load=1
		elif t>=7:
			rpm=lerpf(13000,3500,(t-7)/3.5)
			load=.05
		car.engine_rpm=rpm
		car.engine_load=load
		car.gear=1 if t<5 else (2 if t<7 else 1)
		car.linear_velocity=Vector3(0,0,-maxf(0,(rpm-3500)/350))
		await process_frame
	recorder.set_recording_active(false)
	await process_frame
	var output: String="res://build/rio_immersion/audio_"+("after" if revised else "before")+".wav"
	var result:=recorder.get_recording().save_to_wav(output)
	print("RIO_AUDIO ",output," result=",result)
	AudioServer.remove_bus_effect(bus,AudioServer.get_bus_effect_count(bus)-1)
	world.queue_free()
	await process_frame
	quit(0 if result==OK else 1)
