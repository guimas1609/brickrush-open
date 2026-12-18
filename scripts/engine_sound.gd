extends Node

var car: RacingCar
var player: AudioStreamPlayer
var wind: AudioStreamPlayer
var tires: AudioStreamPlayer
var rumble: AudioStreamPlayer
var shift: AudioStreamPlayer
var collision: AudioStreamPlayer
var rain_ambience: AudioStreamPlayer
var rain_ambience_enabled := true

func set_rain_ambience_enabled(value: bool) -> void:
	rain_ambience_enabled = value
	if value and not is_instance_valid(rain_ambience):
		add_rain_ambience()
	if is_instance_valid(rain_ambience):
		if not value:
			rain_ambience.volume_db = -80
			rain_ambience.stop()
		elif not rain_ambience.playing:
			rain_ambience.play()
var players: Array[AudioStreamPlayer] = []
var muted: bool = false
var previous_gear: int = 1
var shift_time: float = 0.0
var coast: AudioStreamPlayer
var v12_profile: bool = false
var owns_bus: bool = false
var recorded_profile: bool = false
var recorded_low: AudioStreamPlayer
var recorded_mid: AudioStreamPlayer
var recorded_anchors: Array[float] = [387.59765625,462.9638671875,495.263671875]
var legacy_anchors: Array[float] = []
var user_reference := false
var pending_reference := -1
var profile_switch_time := 0.0
var reference_filter: AudioEffectLowPassFilter
var owns_reference_bus := false
var refinement_enabled := true
var refined_mix := preload("res://scripts/refined_engine_mix.gd").new()
var impact_pool: Array[AudioStreamPlayer] = []
var tire_activity := 0.0
var impact_serial := 0
var rio_classic_mix:=false
var rio_engine_gain_db:=0.0
var rio_wind_gain_db:=0.0
var rio_wind_enabled:=true
var rio_wind_speed_override:=-1.0
var rio_bus:=""
var rio_filter: AudioEffectLowPassFilter

func configure_rio_mix(enabled: bool,split: bool=false,second: bool=false) -> void:
	rio_classic_mix=enabled
	rio_engine_gain_db=-4.0 if split else (-1.0 if enabled else 0.0)
	rio_wind_gain_db=2.0 if enabled else 0.0
	rio_wind_enabled=not second
	if not is_instance_valid(player): return
	refined_mix.reset(recorded_anchors)
	if rio_bus.is_empty():
		rio_bus="RioEngine"+str(get_instance_id())
		AudioServer.add_bus()
		var index:=AudioServer.bus_count-1
		AudioServer.set_bus_name(index,rio_bus)
		AudioServer.set_bus_send(index,"RacingMix")
		rio_filter=AudioEffectLowPassFilter.new()
		rio_filter.cutoff_hz=16000
		AudioServer.add_bus_effect(index,rio_filter)
		var pan:=AudioEffectPanner.new()
		pan.pan=(.20 if second else -.20) if split else 0
		AudioServer.add_bus_effect(index,pan)
	for voice: AudioStreamPlayer in [recorded_low,recorded_mid,player,coast]:
		if is_instance_valid(voice): voice.bus=rio_bus
	if rio_filter: rio_filter.cutoff_hz=16000

func request_refinement(enabled: bool) -> void:
	if refinement_enabled == enabled:
		return
	refinement_enabled = enabled
	if user_reference or pending_reference == 1:
		pending_reference = 1
		profile_switch_time = 0.12

func _set_loop(voice: AudioStreamPlayer, sample: AudioStreamWAV) -> void:
	voice.stop()
	var source := sample.duplicate() as AudioStreamWAV
	source.loop_mode = AudioStreamWAV.LOOP_FORWARD
	source.loop_begin = 0
	source.loop_end = int(round(source.get_length()*source.mix_rate))
	voice.stream = source
	voice.volume_db = -80
	voice.play()

func request_reference(enabled: bool) -> void:
	if not recorded_profile or not is_instance_valid(player):
		return
	if pending_reference == -1 and user_reference == enabled:
		return
	pending_reference = 1 if enabled else 0
	profile_switch_time = 0.12

func _install_reference(enabled: bool) -> void:
	var files: Array[String] = ["res://assets/audio/f1_recorded_low.wav", "res://assets/audio/f1_recorded_mid.wav", "res://assets/audio/f1_recorded_high.wav"]
	var anchors: Array[float] = legacy_anchors.duplicate()
	if enabled:
		var folder := "res://assets/audio/user_f1/refined/" if refinement_enabled else "res://assets/audio/user_f1/"
		var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder+"manifest.json"))
		files.clear()
		anchors.clear()
		for layer: Dictionary in manifest.layers:
			files.append(folder + str(layer.file))
			anchors.append(float(layer.anchor_hz))
	var sources: Array[AudioStreamWAV] = []
	for path: String in files:
		var source := load(path) as AudioStreamWAV
		if source == null:
			push_error("Referência de áudio indisponível: " + path)
			return
		sources.append(source)
	if enabled and AudioServer.get_bus_index("ReferenceEngine") == -1:
		AudioServer.add_bus()
		var index := AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, "ReferenceEngine")
		AudioServer.set_bus_send(index, "RacingMix")
		reference_filter = AudioEffectLowPassFilter.new()
		reference_filter.cutoff_hz = 16000
		AudioServer.add_bus_effect(index, reference_filter)
		owns_reference_bus = true
	var voices: Array[AudioStreamPlayer] = [recorded_low, recorded_mid, player]
	for i: int in range(3):
		_set_loop(voices[i],sources[i])
		voices[i].bus = "ReferenceEngine" if enabled else "RacingMix"
	recorded_anchors = anchors
	user_reference = enabled
	refined_mix.reset(anchors)
	tire_activity = 0.0
	_set_loop(tires,load("res://assets/audio/refined/wet_scrub.wav") if enabled and refinement_enabled else preload("res://assets/audio/tire_loop.wav"))
	collision.stop()
	if enabled and refinement_enabled and impact_pool.is_empty():
		for path: String in ["res://assets/audio/refined/impact_light.wav","res://assets/audio/refined/impact_medium.wav","res://assets/audio/refined/impact_heavy.wav"]:
			var voice := _voice(load(path),false,-80)
			voice.max_polyphony = 2
			impact_pool.append(voice)
	for voice: AudioStreamPlayer in impact_pool:
		voice.stop()

func _ready() -> void:
	if DisplayServer.get_name() == "headless" or AudioServer.get_driver_name() == "Dummy":
		return
	if AudioServer.get_bus_index("RacingMix") == -1:
		AudioServer.add_bus()
		var index := AudioServer.bus_count-1
		AudioServer.set_bus_name(index,"RacingMix")
		var limiter := AudioEffectHardLimiter.new()
		limiter.ceiling_db = -1.0
		AudioServer.add_bus_effect(index,limiter)
		owns_bus = true
	player = _voice(preload("res://assets/audio/engine_loop.wav"), true, -25)
	wind = _voice(preload("res://assets/audio/wind_loop.wav"), true, -80)
	tires = _voice(preload("res://assets/audio/tire_loop.wav"), true, -80)
	rumble = _voice(preload("res://assets/audio/rumble_loop.wav"), true, -80)
	shift = _voice(preload("res://assets/audio/shift.wav"), false, -26)
	collision = _voice(_body_impact_sample(), false, -22)
	car.impact.connect(_impact)
	car.repositioned.connect(_reset)

func _body_impact_sample() -> AudioStreamWAV:
	# A short broadband body impact with a softer debris tail; no pitched beep.
	var sample := AudioStreamWAV.new()
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate = 22050
	var frames := int(sample.mix_rate * 0.32)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var random := RandomNumberGenerator.new()
	random.seed = 7319
	var body := 0.0
	var debris := 0.0
	for i: int in range(frames):
		var time := float(i) / sample.mix_rate
		var noise := random.randf_range(-1.0, 1.0)
		body = lerpf(body, noise, 0.07)
		debris = lerpf(debris, noise, 0.42)
		var attack := minf(time / 0.002, 1.0)
		var tail := clampf((0.32 - time) / 0.03, 0.0, 1.0)
		var value := (body * 2.5 * exp(-time * 24.0) + (noise - debris) * 0.20 * exp(-time * 40.0)) * attack * tail
		data.encode_s16(i * 2, int(clampf(value, -0.95, 0.95) * 32767.0))
	sample.data = data
	return sample

func _steady_engine_loop(frequency: int) -> AudioStreamWAV:
	# Integer-frequency harmonics loop seamlessly and contain no baked-in
	# acceleration or gear changes; pitch comes exclusively from engine RPM.
	var sample := AudioStreamWAV.new()
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate = 22050
	var data := PackedByteArray(); data.resize(sample.mix_rate * 2)
	for i in range(sample.mix_rate):
		var phase := TAU * float(frequency * i) / float(sample.mix_rate)
		var value := sin(phase) * .48 + sin(phase * 2.0 + .25) * .20 + sin(phase * 3.0 + .6) * .11 + sin(phase * 4.0) * .045
		data.encode_s16(i * 2, int(clampf(value, -1.0, 1.0) * 32767.0))
	sample.data = data
	return sample

func _voice(sample: AudioStreamWAV, looped: bool, volume: float) -> AudioStreamPlayer:
	var voice := AudioStreamPlayer.new()
	var source := sample.duplicate() as AudioStreamWAV
	if looped:
		source.loop_mode = AudioStreamWAV.LOOP_FORWARD
		source.loop_begin = 0
		source.loop_end = int(round(source.get_length()*source.mix_rate))
	voice.stream = source
	voice.volume_db = volume
	voice.bus = "RacingMix"
	add_child(voice)
	players.append(voice)
	if looped:
		voice.play()
	return voice

func _exit_tree() -> void:
	for voice: AudioStreamPlayer in players:
		voice.stop()
		voice.stream = null
	if not rio_bus.is_empty() and AudioServer.get_bus_index(rio_bus)>=0:
		AudioServer.remove_bus(AudioServer.get_bus_index(rio_bus))
	if owns_reference_bus and AudioServer.get_bus_index("ReferenceEngine") >= 0:
		AudioServer.remove_bus(AudioServer.get_bus_index("ReferenceEngine"))
	if owns_bus:
		AudioServer.remove_bus(AudioServer.get_bus_index("RacingMix"))

func add_v12_profile(use_recording: bool = true) -> void:
	if not is_instance_valid(player) or v12_profile:
		return
	v12_profile = true
	recorded_profile = use_recording
	player.stop()
	var source := load("res://assets/audio/user_f1/refined/high.wav" if use_recording else "res://assets/audio/v12_load.wav").duplicate() as AudioStreamWAV
	source.loop_mode = AudioStreamWAV.LOOP_FORWARD
	source.loop_begin = 0
	source.loop_end = int(round(source.get_length()*source.mix_rate))
	player.stream = source
	player.play()
	coast = _voice(load("res://assets/audio/user_f1/refined/mid.wav" if use_recording else "res://assets/audio/v12_coast.wav"),true,-30)
	if use_recording:
		var manifest: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/audio/recorded_v12_manifest.json"))
		for i: int in range(3): recorded_anchors[i] = float(manifest[i].dominant_hz)
		legacy_anchors = recorded_anchors.duplicate()
		recorded_low = _voice(load("res://assets/audio/user_f1/refined/low.wav"),true,-30)
		recorded_mid = _voice(load("res://assets/audio/user_f1/refined/mid.wav"),true,-80)
		_install_reference(true)

func add_rain_ambience() -> void:
	if DisplayServer.get_name() != "headless" and not is_instance_valid(rain_ambience):
		rain_ambience = _voice(preload("res://assets/audio/wind_loop.wav"),true,-28)
		rain_ambience.pitch_scale = 1.6

func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	if Input.is_action_just_pressed("mute_audio"):
		muted = not muted
	var speed := car.linear_velocity.length()
	# The filtered load keeps continuity; delivered pedal makes taps answer
	# promptly in the recording as well as in the car itself.
	var throttle := maxf(car.engine_load,car.delivered_throttle*.92)
	var revs := car.engine_revs()
	if car.gear != previous_gear:
		if car.gear > 0 and previous_gear > 0:
			shift_time = 0.10
			if (user_reference or rio_classic_mix) and refinement_enabled:
				refined_mix.note_shift(car.gear>previous_gear)
		previous_gear = car.gear
	shift_time = maxf(0.0, shift_time - delta)
	var dip := 1.5 * shift_time / 0.10
	if recorded_profile:
		if pending_reference >= 0:
			# Fade the old loops down before replacing; the new loops start silent.
			for voice: AudioStreamPlayer in [recorded_low, recorded_mid, player]:
				_volume(voice, -80, delta)
			profile_switch_time -= delta
			if profile_switch_time <= 0:
				_install_reference(pending_reference == 1)
				pending_reference = -1
		else:
			_mix_recording(delta,throttle,revs)
	else:
		var pitch := (3000.0+revs*14000.0)/9000.0 if v12_profile else 0.65+revs*2.1
		player.pitch_scale = lerpf(player.pitch_scale,pitch,1.0-exp(-16.0*delta))
		var launch := smoothstep(1.5,13.0,maxf(-car.local_acceleration.z,0.0))
		_volume(player, -25.0 + throttle * 15.0 + revs * 3.0 + launch*.9 - dip if v12_profile else -28.0+throttle*7.0+revs*3.0+launch*.7-dip, delta)
		if is_instance_valid(coast):
			coast.pitch_scale = player.pitch_scale
			_volume(coast,-16.0-throttle*20.0+revs*2.0,delta)
	var wind_speed: float=rio_wind_speed_override if rio_wind_speed_override>=0 else speed
	_volume(wind,lerpf(-65,-25,pow(clampf(wind_speed/55.5556,0,1),1.3))+rio_wind_gain_db if rio_wind_enabled else -80,delta)
	# Tire scrub follows sustained sliding, not steering lock itself.
	var slip := smoothstep(0.35, 0.95, car.tire_slip) * smoothstep(5.0, 18.0, speed)
	if car.grounded_wheels < 2:
		slip = 0.0
	if user_reference and refinement_enabled:
		var activity := smoothstep(0.16,0.90,car.tire_slip)*smoothstep(3.0,18.0,speed) if car.grounded_wheels>=2 else 0.0
		tire_activity = lerpf(tire_activity,activity,1-exp(-(18.0 if activity>tire_activity else 9.0)*delta))
		_volume(tires,-80.0 if tire_activity<0.002 else -32.0+linear_to_db(tire_activity),delta)
		tires.pitch_scale = 0.85+minf(speed/60.0,1)*0.15+car.tire_slip*0.08
	else:
		_volume(tires, -80.0 if slip < 0.01 else -34.0 + linear_to_db(slip), delta)
		tires.pitch_scale = 0.78
	var roughness := car.surface_roughness * clampf(speed / 14.0, 0.0, 1.0)
	_volume(rumble, lerpf(-80.0, -24.0, roughness), delta)
	if is_instance_valid(rain_ambience):
		_volume(rain_ambience,-28.0 if rain_ambience_enabled else -80.0,delta)
	rumble.pitch_scale = 0.8 + clampf(speed / 30.0, 0.0, 1.0)
	if muted:
		shift.stop()
		collision.stop()
		for voice: AudioStreamPlayer in impact_pool:
			voice.stop()

func _volume(voice: AudioStreamPlayer, target: float, delta: float) -> void:
	if not is_instance_valid(voice): return
	if voice in [player,recorded_low,recorded_mid,coast]: target+=rio_engine_gain_db
	voice.volume_db = -80.0 if muted else lerpf(voice.volume_db, target, 1.0 - exp(-10.0 * delta))

func _mix_recording(delta: float,throttle: float,revs: float) -> void:
	if (user_reference or rio_classic_mix) and refinement_enabled:
		var launch := smoothstep(1.5,13.0,maxf(-car.local_acceleration.z,0.0))
		var mix: Dictionary = refined_mix.step(delta,throttle,revs,launch)
		var voices: Array[AudioStreamPlayer] = [recorded_low,recorded_mid,player]
		for i: int in range(3):
			voices[i].pitch_scale = clampf(float(mix.hz)/recorded_anchors[i],0.5,2.5)
			_volume(voices[i],maxf(-80.0,float(mix.level)+linear_to_db(maxf(.001,float(mix.amplitudes[i])))),delta)
		if reference_filter:
			reference_filter.cutoff_hz = lerpf(reference_filter.cutoff_hz,float(mix.cutoff),1-exp(-12*delta))
		if rio_filter: rio_filter.cutoff_hz=lerpf(rio_filter.cutoff_hz,float(mix.cutoff),1-exp(-12*delta))
		_volume(coast,-80,delta)
		return
	# Anchors are measured spectral peaks, not claimed real engine RPM values.
	var target_hz := lerpf(recorded_anchors[0]*0.8,recorded_anchors[2]*1.12,revs)
	if user_reference:
		target_hz = lerpf(recorded_anchors[0]*0.65, recorded_anchors[2]*1.12, revs)
		if reference_filter:
			var cutoff := lerpf(3600.0, 12500.0, throttle) + revs*2200.0
			reference_filter.cutoff_hz = lerpf(reference_filter.cutoff_hz, cutoff, 1-exp(-12*delta))
	var anchors := recorded_anchors
	var voices: Array[AudioStreamPlayer] = [recorded_low,recorded_mid,player]
	var mix_low := clampf((anchors[1]-target_hz)/(anchors[1]-anchors[0]),0,1)
	var mix_high := clampf((target_hz-anchors[1])/(anchors[2]-anchors[1]),0,1)
	var weights: Array[float] = [mix_low,1.0-mix_low-mix_high,mix_high]
	for i: int in range(3):
		var pitch_response := 35.0 if shift_time > 0.0 else 16.0
		voices[i].pitch_scale = lerpf(voices[i].pitch_scale,clampf(target_hz/anchors[i],0.5,2.5),1-exp(-pitch_response*delta))
		var level := -22.0+throttle*9.0+revs*2.0
		if user_reference:
			# A short torque-release dip in the continuous engine, not a shift sample.
			var gear_dip := 3.0 * sin(PI * clampf(shift_time/0.10, 0, 1))
			level = -20.0 + throttle*7.0 + revs*3.0 - gear_dip
		_volume(voices[i],maxf(-80.0,level+linear_to_db(maxf(0.001,sqrt(weights[i])))),delta)
	# The same continuous layers carry overrun at lower load, avoiding a duplicate
	# middle recording with an independently advancing phase.
	_volume(coast,-80.0,delta)

func _impact(strength: float) -> void:
	if user_reference and refinement_enabled:
		if muted or strength<0.04 or impact_pool.is_empty():
			return
		strength = clampf(strength,0,1)
		var index := 0 if strength<0.28 else (1 if strength<0.65 else 2)
		var voice := impact_pool[index]
		voice.volume_db = lerpf(-32.0,-17.0,sqrt(strength))
		# Tiny fixed-sequence variation only on impacts, never on engine pitch.
		voice.pitch_scale = lerpf(1.05,0.90,strength)+float(impact_serial%3-1)*.018
		impact_serial += 1
		voice.play()
		return
	if not muted:
		collision.volume_db = lerpf(-32.0, -19.0, strength)
		collision.pitch_scale = lerpf(1.15, 0.80, strength)
		collision.play()

func _reset() -> void:
	previous_gear = 1
	shift_time = 0.0
	shift.stop()
	collision.stop()
	for voice: AudioStreamPlayer in impact_pool:
		voice.stop()
	tire_activity = 0.0
	if not recorded_anchors.is_empty():
		refined_mix.reset(recorded_anchors)
