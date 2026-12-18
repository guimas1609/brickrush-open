extends Node3D

# Short original synthesized effects, shared by the race instead of one audio
# node per car/item. All voices route through Master and respect the M toggle.
const MAX_VOICES := 8
const SAMPLE_RATE := 22050
const SOUNDS := {
	"pickup": [660.0, 1100.0, .18, .10], "use": [480.0, 220.0, .16, .16],
	"spring": [220.0, 900.0, .28, .13], "oil": [390.0, 110.0, .32, .34],
	"chicken": [640.0, 300.0, .22, .12], "toolbox": [200.0, 80.0, .24, .72],
	"lock": [160.0, 95.0, .25, .42], "slow": [420.0, 140.0, .22, .65],
	"reverse": [700.0, 260.0, .24, .10], "shield": [380.0, 850.0, .28, .08],
	"block": [740.0, 440.0, .20, .42], "break": [190.0, 60.0, .50, .90],
	"restore": [320.0, 880.0, .32, .28]
}
var engine_sound: Node
var sounds := {}
var voices: Array[AudioStreamPlayer3D] = []

func _ready() -> void:
	add_to_group("brick_effect_audio")
	for key in SOUNDS: sounds[key] = _synthesize(SOUNDS[key], hash(key))
	for i in MAX_VOICES:
		var voice := AudioStreamPlayer3D.new(); voice.bus = "Master"; voice.max_distance = 90.0; voice.unit_size = 8.0
		add_child(voice); voices.append(voice)

func _synthesize(spec: Array, seed_value: int) -> AudioStreamWAV:
	var data := PackedByteArray(); var frames := int(float(spec[2]) * SAMPLE_RATE); data.resize(frames * 2)
	var random := RandomNumberGenerator.new(); random.seed = seed_value
	var phase := 0.0
	for i in frames:
		var t := float(i) / float(frames)
		var frequency := lerpf(float(spec[0]), float(spec[1]), t)
		phase += TAU * frequency / SAMPLE_RATE
		var envelope := minf(t * 18.0, 1.0) * pow(1.0 - t, 1.6)
		var noise := random.randf_range(-1.0, 1.0)
		var sample := (sin(phase) * (1.0 - float(spec[3])) + noise * float(spec[3])) * envelope * .34
		var value := int(clampf(sample, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, value)
	var stream := AudioStreamWAV.new(); stream.format = AudioStreamWAV.FORMAT_16_BITS; stream.mix_rate = SAMPLE_RATE; stream.data = data
	return stream

func play_effect(kind: String, at: Vector3) -> void:
	if not sounds.has(kind) or (is_instance_valid(engine_sound) and engine_sound.muted): return
	for voice in voices:
		if not voice.playing:
			voice.global_position = at; voice.stream = sounds[kind]; voice.play(); return

func _process(_delta: float) -> void:
	var muted: bool = is_instance_valid(engine_sound) and engine_sound.muted
	for voice in voices: voice.volume_db = -80.0 if muted else 0.0
