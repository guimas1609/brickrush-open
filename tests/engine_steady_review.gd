extends SceneTree

func _initialize() -> void: call_deferred("review")

func review() -> void:
	var sound = load("res://scripts/engine_sound.gd").new()
	var sample: AudioStreamWAV = sound._steady_engine_loop(80)
	assert(sample.data.size() == 44100)
	assert(sample.data.decode_s16(0) == sample.data.decode_s16(44100 / 2))
	var mix = load("res://scripts/refined_engine_mix.gd").new()
	var anchors: Array[float] = [80.0, 120.0, 180.0]
	mix.reset(anchors)
	var hz := 0.0
	for i in 600:
		var result: Dictionary = mix.step(1.0 / 60.0, 1.0, .8)
		if i == 0: hz = result.hz
		assert(absf(result.hz - hz) < .001)
		assert(mix.shift_remaining == 0.0)
	mix.note_shift(true)
	assert(mix.shift_remaining > 0.0)
	print("STEADY ENGINE REVIEW PASSED")
	sound.free()
	quit()
