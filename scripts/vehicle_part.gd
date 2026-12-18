class_name VehiclePart
extends Node3D

signal detached(part: VehiclePart)

@export var part_id: String = "part"
@export var break_speed: float = 8.0
@export var downforce: float = 0.0
@export var detachable: bool = false
@export var dimensions: Vector3 = Vector3.ONE
var attached: bool = true

func detach(vehicle: RigidBody3D) -> RigidBody3D:
	if not attached or not detachable:
		return null
	attached = false
	var debris := RigidBody3D.new()
	debris.name = part_id + "_debris"
	debris.mass = 8.0
	debris.collision_layer = 4
	debris.collision_mask = 1
	debris.continuous_cd = true
	vehicle.get_parent().add_child(debris)
	debris.global_transform = global_transform
	for child: Node in get_children():
		if child is Node3D:
			debris.add_child(child.duplicate())
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	debris.add_child(collision)
	debris.linear_velocity = vehicle.linear_velocity + vehicle.angular_velocity.cross(global_position - vehicle.global_position)
	debris.angular_velocity = vehicle.angular_velocity + Vector3(0.8, 0.3, 1.2)
	visible = false
	detached.emit(self)
	return debris

func restore() -> void:
	attached = true
	visible = true
