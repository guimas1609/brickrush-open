extends Node3D
var car: RacingCar
var owner_model: Node3D
var views: Array[SubViewport]=[]
var cameras: Array[Camera3D]=[]
var glasses: Array[MeshInstance3D]=[]
var elapsed:=0.0
const GLASS_LAYER:=1<<19
func _ready() -> void:
	owner_model=get_parent()
	var ancestor:=get_parent()
	while ancestor:
		if ancestor is RacingCar:
			car=ancestor
			break
		ancestor=ancestor.get_parent()
	for side: float in [-1.0,1.0]:
		var glass:=MeshInstance3D.new()
		glass.name="LeftMirrorGlass" if side<0 else "RightMirrorGlass"
		var quad:=QuadMesh.new()
		var mirror_scale: float=.70 if owner_model.identity.prototype_name.ends_with("LEGO") else 1.0
		quad.size=Vector2(.255,.122)*mirror_scale
		glass.mesh=quad
		glass.position=Vector3(side*1.015,.84,(-.63+.105*mirror_scale)*owner_model.identity.length_scale)
		glass.rotation.y=-side*.12
		glass.layers=GLASS_LAYER
		glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(glass)
		glasses.append(glass)
		if not is_instance_valid(car) or DisplayServer.get_name()=="headless":
			var polish:=StandardMaterial3D.new()
			polish.albedo_color=Color("89939f")
			polish.metallic=.95
			polish.roughness=.10
			glass.material_override=polish
			continue
		var viewport:=SubViewport.new()
		viewport.name="LeftRearView" if side<0 else "RightRearView"
		viewport.size=Vector2i(384,192)
		viewport.world_3d=get_viewport().world_3d
		viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
		viewport.msaa_3d=Viewport.MSAA_DISABLED
		add_child(viewport)
		views.append(viewport)
		var camera:=Camera3D.new()
		camera.near=.08
		camera.far=240
		camera.fov=68
		camera.cull_mask=((1<<20)-1)&~GLASS_LAYER
		camera.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
		viewport.add_child(camera)
		camera.make_current()
		cameras.append(camera)
		var material:=ShaderMaterial.new()
		material.shader=preload("res://assets/shaders/p16_mirror.gdshader")
		material.set_shader_parameter("rear_view",viewport.get_texture())
		glass.material_override=material
	_update_views()
func _update_views() -> void:
	for i in range(cameras.size()):
		var pose:=glasses[i].global_transform
		var side: float=-1.0 if i==0 else 1.0
		cameras[i].global_position=pose.origin+pose.basis.z*.045
		cameras[i].look_at(cameras[i].global_position+(pose.basis.z+pose.basis.x*side*.32).normalized(),car.global_basis.y)
		views[i].render_target_update_mode=SubViewport.UPDATE_ONCE
func _process(delta: float) -> void:
	if views.is_empty() or get_tree().paused: return
	# Rear views are only refreshed when the driver is using the cockpit.
	if not owner_model.get_meta("cockpit_active",owner_model.hands.visible): return
	elapsed+=delta
	if elapsed<1.0/15.0: return
	elapsed=0
	_update_views()

