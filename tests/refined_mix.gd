extends SceneTree

var failures := 0
var checks := 0

func check(value: bool, label: String) -> void:
	checks += 1
	print(("PASS: " if value else "FAIL: ")+label)
	if not value:
		failures += 1

func _initialize() -> void:
	var mix := preload("res://scripts/refined_engine_mix.gd").new()
	mix.reset([387.59765625,462.9638671875,495.263671875])
	var finite := true
	var constant_power := true
	var bounded := true
	var previous := 0.0
	var max_step := 0.0
	for i: int in range(1200):
		var revs := float(i)/1199
		var value: Dictionary = mix.step(1.0/120.0,1,revs)
		var power := 0.0
		for amplitude: float in value.amplitudes:
			power += amplitude*amplitude
			bounded = bounded and amplitude>=0 and amplitude<=1.00001
		constant_power = constant_power and absf(power-1)<0.00001
		finite = finite and is_finite(value.hz) and is_finite(value.level) and is_finite(value.cutoff)
		if previous>0:
			max_step = maxf(max_step,absf(value.hz-previous))
		previous = value.hz
	check(finite and bounded,"trajetória finita e amplitudes limitadas")
	check(constant_power,"crossfade com potência constante")
	check(max_step<1,"varredura de RPM sem saltos de afinação")
	var a: Dictionary = mix.step(1,1,.5)
	var b: Dictionary = mix.step(1,1,.5)
	check(absf(float(a.hz)-float(b.hz))<.02,"RPM constante sem modulação aleatória")
	var released: Dictionary = mix.step(.016,0,.5)
	check(float(released.cutoff)<float(b.cutoff) and float(released.cutoff)>3600,"desaceleração fecha filtro progressivamente")
	mix.note_shift(true)
	var up: Dictionary = mix.step(.045,1,.5)
	mix.note_shift(false)
	var down: Dictionary = mix.step(.0325,1,.5)
	check(float(up.level)<float(down.level),"alívio de torque maior na subida que na redução")
	mix.reset([387.59765625,462.9638671875,495.263671875])
	check(mix.acoustic_hz==0 and mix.shift_remaining==0 and mix.load_envelope==0,"restauração limpa envoltórias")
	print("REFINED_MIX_RESULT checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
