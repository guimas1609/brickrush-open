class_name PrototypeAssembly
extends Node3D

var car: RacingCar
var identity: Resource = preload("res://resources/p164_identity.tres")
var model: Node3D
var cockpit_visible: bool = true
var sleeves: Array[MeshInstance3D] = []
var elbows: Array[Vector3] = []
var display: Label3D

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	model = identity.model_script.new() if identity.model_script else preload("res://scripts/p161_model.gd").new()
	model.identity = identity
	car.add_child(model)
	if identity.prototype_name.begins_with("STOCK"):
		car.config = preload("res://resources/stock_physics.tres").duplicate(true)
		car.mass = car.config.mass_kg
		for i in car.wheel_positions.size():
			car.wheel_positions[i].z *= model.LENGTH_FACTOR
			car.wheels[i].position.z = car.wheel_positions[i].z
		for part: VehiclePart in car.parts:
			for child in part.get_children():
				if child is GeometryInstance3D: child.hide()
			part.detachable = false
		for shape_node in car.get_children():
			if shape_node is CollisionShape3D and shape_node.shape is BoxShape3D:
				shape_node.shape = shape_node.shape.duplicate()
				shape_node.shape.size = Vector3(1.98,.62,4.32 * model.LENGTH_FACTOR)
				shape_node.position.y = .24
		for visual: Node3D in model.get_children():
			if visual.name.begins_with("FrontWheel") or visual.name.begins_with("RearWheel"):
				var i := (0 if visual.position.x < 0 else 1)+(2 if visual.position.z > 0 else 0)
				visual.reparent(car.wheel_rotors[i],false)
				visual.position = Vector3.ZERO
		return
	if identity.prototype_name == "MOTOTAXI LEGO":
		model.scale = Vector3.ONE
		model.position = Vector3(0,-.25,0)
		return
	model.scale = Vector3(0.82,0.7906977,0.85)
	model.position = Vector3(0,-0.64,0)
	_add_garage_nickname()
	if identity is PrototypeIdentity:
		var cosmetics := preload("res://scripts/garage_cosmetics.gd").new()
		cosmetics.identity = identity
		car.add_child(cosmetics)
	var wheels: Array[Node3D] = []
	for node: Node in model.get_children():
		if node.name.begins_with("FrontWheel") or node.name.begins_with("RearWheel"):
			wheels.append(node)
	for visual: Node3D in wheels:
		var index := (0 if visual.position.x<0 else 1)+(2 if visual.position.z>0 else 0)
		visual.reparent(car.wheel_rotors[index],false)
		visual.position = Vector3.ZERO
		visual.scale = Vector3(model.scale.x,model.scale.y,model.scale.y)
	for part: VehiclePart in car.parts:
		if part.detachable:
			var visual: Node3D = model.get_node("FrontWing" if part.part_id=="front_wing" else "RearWing")
			visual.reparent(part,false)
			visual.name = "P161WingGeometry"
			visual.position = model.position-part.position
			visual.scale *= model.scale
	for child: Node in model.wheel.get_children():
		if child is Label3D:
			display = child
			display.pixel_size = 0.00048
			break
	for child: Node in model.get_node("HumanCockpit").get_children():
		if child is MeshInstance3D and child.mesh is CapsuleMesh:
			sleeves.append(child)
			elbows.append(Vector3(-0.36 if elbows.is_empty() else 0.36,0.38,0.36))
	car.repositioned.connect(func() -> void: model.wheel.rotation = Vector3.ZERO)

func configure_camera(cameras: RacingCameras) -> void:
	if identity.prototype_name.begins_with("STOCK"):
		cameras.view_count=2
		cameras.eye_position=Vector3(0,1.5,-.4)
		cameras.chase_offset=Vector3(0,2,6)
		cameras.chase_target=Vector3(0,.3,0)
		cameras.set_view(1)
		return
	if identity.prototype_name == "MOTOTAXI LEGO":
		cameras.view_count=2
		cameras.eye_position = model.camera_eye()
		cameras.cockpit.fov = 76
		cameras.cockpit.near=.025
		cameras.chase_offset = Vector3(2.8, 1.25, 1.8)
		cameras.chase_target = Vector3(0, .72, .02)
		model.hide_head_for_eye_camera(cameras)
		cameras.set_view(1)
		return
	cameras.eye_position = model.position+Vector3(0,1.00,0.43)*model.scale
	if identity.prototype_name.ends_with("LEGO"):
		cameras.eye_position.y += .032
	cameras.cockpit.cull_mask = (1<<20)-1
	if model.has_method("update_driver"):
		# Hide only this driver's head in their eye camera, keeping both pilots
		# present in mirrors, external cameras and the other split-screen view.
		var head_layer: int=1<<(17 if car.driver.action_prefix=="p2_" else 18)
		model.set_meta("driver_head_layer",head_layer)
		for mesh: MeshInstance3D in model.get_node("ExternalHelmet").find_children("*","MeshInstance3D",true,false):
			mesh.layers=head_layer
		cameras.cockpit.cull_mask &= ~head_layer
		var outer_layer: int=1<<(15 if car.driver.action_prefix=="p2_" else 16)
		var eye_layer: int=1<<(22 if car.driver.action_prefix=="p2_" else 21)
		for group: Node in model.exterior.get_children():
			if group.name.begins_with("TechnicSidepod") or group.name.begins_with("CockpitCoaming"):
				if group is GeometryInstance3D: group.layers=outer_layer
				for mesh: GeometryInstance3D in group.find_children("*","GeometryInstance3D",true,false): mesh.layers=outer_layer
		for mesh: GeometryInstance3D in model.lego_cockpit.get_node("EyeCockpitShell").find_children("*","GeometryInstance3D",true,false): mesh.layers=eye_layer
		cameras.cockpit.cull_mask=(cameras.cockpit.cull_mask&~outer_layer)|eye_layer
	cameras.cockpit.near = 0.025
	cameras.cockpit.fov = 76
	cameras.chase_offset = Vector3(0,1.65,5.25*identity.length_scale)
	cameras.chase_target = Vector3(0,-0.05,-0.40)
	cameras.set_view(0)

func configure_online_bot_visuals() -> void:
	# Bots are only viewed from outside. Their hidden cockpit does not need the
	# per-frame driver/sleeve animation or a separate shadow pass for every part.
	set_process(false)
	var cockpit := model.get_node_or_null("HumanCockpit")
	if cockpit: cockpit.visible = false
	for mesh: GeometryInstance3D in car.find_children("*", "GeometryInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _process(delta: float) -> void:
	if identity.prototype_name.begins_with("STOCK"): return
	if identity.prototype_name == "MOTOTAXI LEGO":
		model.animate(car,delta)
		return
	model.wheel.rotation.z = lerp_angle(model.wheel.rotation.z,car.steer*2.6,1-exp(-15*delta))
	model.hands.visible = cockpit_visible
	var helmet := model.get_node_or_null("ExternalHelmet")
	if helmet:
		helmet.visible = not cockpit_visible
	for i: int in range(sleeves.size()):
		var side := -1.0 if i==0 else 1.0
		var hand: Vector3 = model.wheel.transform*Vector3(side*0.265,-0.105,0.115)
		var direction := hand-elbows[i]
		sleeves[i].position = (hand+elbows[i])*0.5
		sleeves[i].quaternion = Quaternion(Vector3.UP,direction.normalized())
		(sleeves[i].mesh as CapsuleMesh).height = direction.length()+0.10
		sleeves[i].visible = cockpit_visible
	if display:
		display.text = "%s   %03d\n%05d RPM" % ["R" if car.reversing else str(car.gear),int(car.linear_velocity.length()*3.6),int(car.engine_rpm)]
	if model.has_method("update_driver"):
		model.update_driver(car,cockpit_visible)

func _add_garage_nickname() -> void:
	if not identity is PrototypeIdentity or identity.garage_nickname.is_empty(): return
	var plate := RacingGeometry.box(model, Vector3(1.65, 0.23, 0.025), Vector3(0, 1.31, 2.67), Color("15212a")); plate.name = "GarageNicknamePlate"
	var sticker := Label3D.new(); sticker.name = "GarageNickname"; sticker.text = identity.garage_nickname
	sticker.font_size = 48; sticker.pixel_size = 0.0022 * identity.garage_text_scale
	sticker.outline_size = 4; sticker.outline_modulate = Color(0.02, 0.02, 0.03, 0.9); sticker.modulate = identity.garage_text_color
	sticker.position = Vector3(identity.garage_text_offset, 1.31, 2.69); sticker.no_depth_test = false
	sticker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; model.add_child(sticker)
