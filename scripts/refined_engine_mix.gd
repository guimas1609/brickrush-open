extends RefCounted

var anchors: Array[float] = []
var acoustic_hz := 0.0
var load_envelope := 0.0
var shift_remaining := 0.0
var shift_duration := 0.09
var shift_depth := 2.0

func reset(values: Array[float]) -> void:
	anchors = values.duplicate()
	acoustic_hz = 0.0
	load_envelope = 0.0
	shift_remaining = 0.0

func note_shift(up: bool) -> void:
	shift_duration = 0.09 if up else 0.065
	shift_depth = 2.0 if up else 0.7
	shift_remaining = shift_duration

func step(delta: float, throttle: float, revs: float, launch: float = 0.0) -> Dictionary:
	var target := lerpf(anchors[0]*0.65, anchors[2]*1.12, clampf(revs,0,1))
	if acoustic_hz <= 0:
		acoustic_hz = target
	var response := 32.0 if shift_remaining>0 else (18.0 if target>acoustic_hz else 12.0)
	# All three layers use this one trajectory for both pitch and crossfade.
	acoustic_hz = exp(lerpf(log(acoustic_hz),log(target),1-exp(-response*delta)))
	load_envelope = lerpf(load_envelope,clampf(throttle,0,1),1-exp(-(24.0 if throttle>load_envelope else 9.0)*delta))
	var amplitudes: Array[float] = [0.0,0.0,0.0]
	var index := 0 if acoustic_hz<anchors[1] else 1
	var weight := clampf(log(acoustic_hz/anchors[index])/log(anchors[index+1]/anchors[index]),0,1)
	amplitudes[index] = cos(weight*PI*0.5)
	amplitudes[index+1] = sin(weight*PI*0.5)
	shift_remaining = maxf(0,shift_remaining-delta)
	var dip := shift_depth*sin(PI*shift_remaining/shift_duration)
	return {"hz":acoustic_hz,"amplitudes":amplitudes,
		"level":-20.0+load_envelope*7.0+clampf(revs,0,1)*3.0+clampf(launch,0,1)*.9-dip,
		"cutoff":lerpf(3600.0,12500.0,load_envelope)+clampf(revs,0,1)*2200.0}
