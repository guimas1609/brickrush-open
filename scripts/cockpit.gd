extends Node3D

var car: RacingCar
var wheel: Node3D
var display: Label3D
var rev_lights: Array[MeshInstance3D] = []

func _ready() -> void:
	name = "CockpitInterior"
	car = get_parent() as RacingCar
	var dark := Color("101c26")
	var rubber := Color("19252e")
	RacingGeometry.box(self, Vector3(0.66, 0.19, 0.12), Vector3(0, 0.55, -0.92), dark)
	display = Label3D.new()
	display.position = Vector3(0, 0.56, -0.852)
	display.font_size = 38
	display.pixel_size = 0.0016
	display.modulate = Color("94ffd9")
	display.outline_size = 0
	display.no_depth_test = false
	add_child(display)
	for i: int in range(9):
		var light := RacingGeometry.box(self, Vector3(0.042, 0.014, 0.015), Vector3(-0.24 + float(i) * 0.06, 0.665, -0.85), Color("1c3038"))
		rev_lights.append(light)
	wheel = Node3D.new()
	wheel.position = Vector3(0, 0.43, -0.78)
	add_child(wheel)
	RacingGeometry.box(wheel, Vector3(0.34, 0.09, 0.06), Vector3.ZERO, dark)
	for side: float in [-1.0, 1.0]:
		var grip := RacingGeometry.box(wheel, Vector3(0.075, 0.22, 0.07), Vector3(side * 0.22, 0.025, 0), rubber)
		grip.rotation.z = -side * 0.15
		RacingGeometry.box(wheel, Vector3(0.12, 0.035, 0.05), Vector3(side * 0.16, -0.065, 0), dark)
		RacingGeometry.box(wheel, Vector3(0.025, 0.025, 0.02), Vector3(side * 0.12, 0.015, 0.04), Color("e83b32") if side < 0 else Color("36acda"))
	RacingGeometry.box(wheel, Vector3(0.025, 0.06, 0.02), Vector3(0, 0.04, 0.04), Color("f3c75b"))

func _process(delta: float) -> void:
	wheel.rotation.z = lerp_angle(wheel.rotation.z, car.steer * 2.6, 1.0 - exp(-15.0 * delta))
	var revs := car.engine_revs()
	var gear_text := "R" if car.reversing else str(car.gear)
	display.text = "%s  %03d km/h\n%05d RPM" % [gear_text, int(car.linear_velocity.length() * 3.6), int(3500 + revs * 10000)]
	for i: int in range(rev_lights.size()):
		var color := Color("32ddad") if i < 5 else (Color("f0c94c") if i < 7 else Color("f15e58"))
		var material := rev_lights[i].material_override as StandardMaterial3D
		var lit := revs > 0.2 + float(i) * 0.085
		material.albedo_color = color if lit else Color("1c3038")
		material.emission_enabled = lit
		material.emission = color
