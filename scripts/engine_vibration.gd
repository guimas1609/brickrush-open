extends Node

var car: RacingCar
var model: Node3D
var base_position:=Vector3.ZERO
var base_rotation:=Vector3.ZERO
var phase:=0.0
var intensity:=0.0

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_PAUSABLE
	base_position=model.position
	base_rotation=model.rotation
	car.repositioned.connect(reset)

func reset() -> void:
	intensity=0.0
	phase=0.0
	if is_instance_valid(model):
		model.position=base_position
		model.rotation=base_rotation

func _process(delta: float) -> void:
	if not is_instance_valid(model): return
	var revs:=smoothstep(.16,.92,car.engine_revs())
	var load:=smoothstep(.08,.68,maxf(car.engine_load,car.delivered_throttle))
	var launch:=smoothstep(1.5,13.0,maxf(-car.local_acceleration.z,0.0))
	var target: float=(.22+.78*load)*revs*(.55+.45*launch)
	intensity=lerpf(intensity,target,1-exp(-11*delta))
	phase+=delta*(42.0+car.engine_revs()*48.0)
	# Bodywork moves only millimetres: visible in a chase shot, comfortable in
	# the cockpit and completely separate from the physics body.
	model.position=base_position+Vector3(sin(phase*1.73)*.0017,intensity*sin(phase*2.31)*.0042,sin(phase*.81)*.0012)*intensity
	model.rotation=base_rotation+Vector3(sin(phase*1.19)*.0022,intensity*sin(phase*.73)*.0015,sin(phase*1.47)*.0030)*intensity
