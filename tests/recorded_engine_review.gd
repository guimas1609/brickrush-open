extends SceneTree

func _initialize() -> void: call_deferred("review")

func review() -> void:
	var sound = load("res://scripts/engine_sound.gd").new()
	root.add_child(sound)
	sound.set_process(false)
	for property in ["player", "recorded_low", "recorded_mid", "tires", "collision"]:
		var voice := AudioStreamPlayer.new(); sound.add_child(voice); sound.set(property, voice)
	sound.legacy_anchors.assign([465.0, 875.0, 1315.0])
	sound._install_reference(true)
	assert(sound.user_reference)
	assert(sound.recorded_anchors.size() == 3)
	assert(sound.recorded_low.stream.data == load("res://assets/audio/user_f1/refined/low.wav").data)
	assert(sound.player.stream.data == load("res://assets/audio/user_f1/refined/high.wav").data)
	var hz := 0.0
	for i in 600:
		var result: Dictionary = sound.refined_mix.step(1.0 / 60.0, 1.0, .8)
		if i == 0: hz = result.hz
		assert(absf(result.hz - hz) < .001)
		assert(sound.refined_mix.shift_remaining == 0.0)
	sound.refined_mix.note_shift(true)
	assert(sound.refined_mix.shift_remaining > 0.0)
	print("RECORDED ENGINE REVIEW PASSED")
	sound.free()
	quit()
