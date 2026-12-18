extends Node
# Cosmetic breakup tied to real impact impulses; other players keep driving.
var car: RacingCar
var model: Node3D
var cameras: RacingCameras
var recovery_owner: Node
var active:=false
var elapsed:=0.0
var old_view:=0
var was_frozen:=false
var root: Node3D
var batches: Array[MultiMeshInstance3D]=[]
var poses: Array[Transform3D]=[]
var velocities: Array[Vector3]=[]
var spins: Array[Vector3]=[]
var hidden: Array[Node3D]=[]
var wheel_debris: Array[Node3D]=[]
var wheel_poses: Array[Transform3D]=[]
var wheel_velocities: Array[Vector3]=[]
var wheel_spins: Array[Vector3]=[]
var completed_count:=0
const COUNT:=80
const DURATION:=1.8
func _ready() -> void:
	car.vehicle_broken.connect(_on_car_broken)
	car.repositioned.connect(_restored)
func _on_car_broken() -> void:
	_impact(1.0)
func _impact(strength: float) -> void:
	if strength<.48 or active or car.get_tree().paused: return
	var audio := get_tree().get_first_node_in_group("brick_effect_audio")
	if audio: audio.play_effect("break", car.global_position)
	active=true; elapsed=0; old_view=cameras.view_index; was_frozen=car.freeze
	var velocity:=car.linear_velocity
	car.freeze=true
	if recovery_owner==car.get_parent(): recovery_owner.damage_message="Impacto forte · remontando o carro..."
	cameras.set_view(1)
	# All prototype variants use the same assembly, but only some mark each
	# brick as lego_bodywork. Hide the assembled shell consistently for all.
	if model.visible:
		hidden.append(model); model.hide()
	for part: VehiclePart in car.parts:
		for node: Node in part.get_children():
			if node is Node3D and not node is CollisionObject3D and node.visible:
				hidden.append(node); node.hide()
	root=Node3D.new(); root.name="LegoCrashDebris"; root.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	car.get_parent().add_child(root)
	var rng:=RandomNumberGenerator.new(); rng.seed=761+completed_count
	# The visual tires release with the bodywork. Their physical wheel anchors
	# stay in place until automatic recovery, so the car can never get stuck.
	var moto_wheels: Array[Node3D]=[]
	if model.identity.prototype_name == "MOTOTAXI LEGO":
		for wheel_key in ["front_wheel","rear_wheel"]:
			var wheel:=model.get(wheel_key) as Node3D
			if wheel: moto_wheels.append(wheel)
	else:
		for rotor in car.wheel_rotors:
			if rotor.get_child_count()==0: continue
			var source:=rotor.get_child(0) as Node3D
			if source and source.visible: moto_wheels.append(source)
	for i in range(moto_wheels.size()):
		var source: Node3D=moto_wheels[i]
		if source==null or not source.visible: continue
		var thrown:=source.duplicate() as Node3D
		hidden.append(source); source.hide()
		# Tire dirt is a separate overlay attached by the desert effects.
		# Hide it too so the intact wheel silhouettes cannot float in mid-air.
		for overlay: Node in source.get_parent().get_children():
			if overlay != source and overlay is Node3D and overlay.visible:
				hidden.append(overlay); overlay.hide()
		root.add_child(thrown)
		thrown.global_transform=source.global_transform
		wheel_debris.append(thrown)
		wheel_poses.append(thrown.global_transform)
		var side:= -1.0 if i%2==0 else 1.0
		var end:= -1.0 if (moto_wheels.size()==2 and i==0) or (moto_wheels.size()!=2 and i<2) else 1.0
		wheel_velocities.append(velocity*.52+car.global_basis*Vector3(side*rng.randf_range(3.5,6.5),rng.randf_range(2.0,4.5),end*rng.randf_range(2.2,4.0)))
		wheel_spins.append(Vector3(rng.randf_range(-14,14),rng.randf_range(-18,18),rng.randf_range(-14,14)))
	var debris_colors: Array[Color]=[model.identity.primary,Color("262b32")]
	if model.identity.prototype_name == "MOTOTAXI LEGO": debris_colors=[model.identity.primary,model.identity.accent,Color("e4b52c")]
	for color: Color in debris_colors:
		var group:=MultiMeshInstance3D.new()
		var multi:=MultiMesh.new(); multi.transform_format=MultiMesh.TRANSFORM_3D
		multi.mesh=preload("res://scripts/lego_geometry.gd").unit_brick(); multi.instance_count=ceili(float(COUNT)/debris_colors.size())
		group.multimesh=multi; group.material_override=model.mat(color); root.add_child(group); batches.append(group)
	for i in range(COUNT):
		var local:=Vector3(rng.randf_range(-.75,.75),rng.randf_range(-.15,.30),rng.randf_range(-2.2,2.2))
		var size:=Vector3(rng.randf_range(.07,.15),rng.randf_range(.04,.10),rng.randf_range(.09,.22))
		var pose:=Transform3D(car.global_basis.scaled_local(size),car.to_global(local))
		poses.append(pose)
		velocities.append(velocity*.25+car.global_basis*Vector3(local.x*rng.randf_range(4,9),rng.randf_range(2,5),local.z*rng.randf_range(1,3)))
		spins.append(Vector3(rng.randf_range(-5,5),rng.randf_range(-5,5),rng.randf_range(-5,5)))
		var batch_index:=i%debris_colors.size()
		batches[batch_index].multimesh.set_instance_transform(i/debris_colors.size(),pose)
func _process(delta: float) -> void:
	if not active: return
	elapsed+=delta
	var space:=car.get_world_3d().direct_space_state
	for i in range(poses.size()):
		var previous:=poses[i].origin
		velocities[i].y-=9.8*delta
		poses[i].origin+=velocities[i]*delta
		var ray:=PhysicsRayQueryParameters3D.create(previous,poses[i].origin,1)
		var hit:=space.intersect_ray(ray)
		if not hit.is_empty():
			poses[i].origin=hit.position+hit.normal*.04
			velocities[i]=velocities[i].bounce(hit.normal)*.32
			spins[i]*=.7
		poses[i].basis=Basis.from_euler(spins[i]*delta)*poses[i].basis
		var batch_index:=i%batches.size()
		batches[batch_index].multimesh.set_instance_transform(i/batches.size(),poses[i])
	for i in range(wheel_poses.size()):
		var previous:=wheel_poses[i].origin
		wheel_velocities[i].y-=9.8*delta
		wheel_poses[i].origin+=wheel_velocities[i]*delta
		var wheel_hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(previous,wheel_poses[i].origin,1))
		if not wheel_hit.is_empty():
			wheel_poses[i].origin=wheel_hit.position+wheel_hit.normal*.12
			wheel_velocities[i]=wheel_velocities[i].bounce(wheel_hit.normal)*.42
			wheel_spins[i]*=.72
		wheel_poses[i].basis=Basis.from_euler(wheel_spins[i]*delta)*wheel_poses[i].basis
		if is_instance_valid(wheel_debris[i]): wheel_debris[i].global_transform=wheel_poses[i]
	if elapsed>=DURATION:
		completed_count+=1
		car.restore_durability()
		_restored()
		if "recovery_cooldown" in recovery_owner: recovery_owner.recovery_cooldown=0
		if recovery_owner.has_method("reset_second"): recovery_owner.reset_second()
		else: recovery_owner._reset()
func _restored() -> void:
	if not active: return
	var audio := get_tree().get_first_node_in_group("brick_effect_audio")
	if audio: audio.play_effect("restore", car.global_position)
	if car.broken: car.restore_durability()
	active=false
	for node in hidden:
		if is_instance_valid(node): node.show()
	hidden.clear()
	if is_instance_valid(root): root.queue_free()
	batches.clear(); poses.clear(); velocities.clear(); spins.clear()
	wheel_debris.clear(); wheel_poses.clear(); wheel_velocities.clear(); wheel_spins.clear()
	car.freeze=was_frozen
	cameras.set_view(old_view)
func _exit_tree() -> void:
	if is_instance_valid(root): root.queue_free()
