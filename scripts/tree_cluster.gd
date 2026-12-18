extends MultiMeshInstance3D

var car: RacingCar
var center: Vector3
var elapsed: float = 1.0
var near_mesh: Mesh = preload("res://assets/models/tree_near.res")
var far_mesh: Mesh = preload("res://assets/models/tree_forest.res")

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed < 0.35 or not is_instance_valid(car):
		return
	elapsed = 0.0
	var distance := car.global_position.distance_to(center)
	var target := near_mesh if distance < 27.0 else far_mesh
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if distance<45.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if multimesh.mesh != target:
		multimesh.mesh = target
