extends "res://scripts/technic_f1_model.gd"
# A P16-only revision. The saved B22/L13 and C19 retain their existing factory.
var abs_panels: Array[StandardMaterial3D]=[]
var surface_wetness:=0.0
var lego_cockpit: Node3D

func _cockpit() -> void:
	lego_cockpit=preload("res://scripts/lego_cockpit.gd").new()
	lego_cockpit.model=self
	add_child(lego_cockpit)

func _helmet() -> void:
	lego_cockpit.build_helmet()

func update_driver(vehicle: RacingCar,cockpit: bool) -> void:
	lego_cockpit.update_driver(vehicle,cockpit)

func mat(color: Color,metal: float=0.0,roughness: float=.48) -> StandardMaterial3D:
	var material:=super.mat(color,metal,roughness)
	if color in [RED,GOLD,BLACK,Color("20252c")]:
		if color in [BLACK,Color("20252c")]: material.albedo_color=Color(.018,.022,.029)
		material.set_meta("technic_abs",true)
		_finish(material)
	return material

func _finish(material: StandardMaterial3D) -> void:
	material.metallic=0
	material.metallic_specular=.50
	material.clearcoat_enabled=false
	var dark: bool=material.albedo_color.get_luminance()<.025
	material.roughness=(.42 if dark else .29)-surface_wetness*.045+float(material.get_meta("mould_variation",0.0))
	material.normal_enabled=false
	material.roughness_texture=null

func set_surface_wetness(value: float) -> void:
	surface_wetness=clampf(value,0,1)
	for material: StandardMaterial3D in materials.values():
		if material.has_meta("technic_abs"): _finish(material)
	for material in abs_panels: _finish(material)
	for material: StandardMaterial3D in connector_materials.values(): _finish(material)

func moulded(parent: Node3D,piece_name: String,sections: Array,color: Color=RED) -> MeshInstance3D:
	var node:=loft(parent,piece_name,sections,color)
	var finish:=mat(color).duplicate() as StandardMaterial3D
	finish.set_meta("mould_variation",float(abs_panels.size()%3-1)*.018)
	_finish(finish)
	abs_panels.append(finish)
	node.material_override=finish
	node.set_meta("technic_moulded_piece",true)
	return node

func joint(parent: Node3D,at: Vector3,side: float,blue: bool=false) -> void:
	axle_pin(parent,at,Vector3(side,0,0),Color("23518b") if blue else BLACK)

func _front_nose() -> void:
	var nose:=Node3D.new()
	nose.name="TechnicNoseAssembly"
	exterior.add_child(nose)
	moulded(nose,"NoseTip",[[-2.91,.075,.30,.37,0],[-2.72,.13,.30,.405,0],[-2.28,.18,.32,.46,0]])
	moulded(nose,"NoseCentre",[[-2.26,.18,.32,.46,0],[-1.75,.245,.34,.545,0],[-1.15,.34,.34,.64,0]])
	moulded(nose,"NoseShoulder",[[-1.13,.34,.34,.64,0],[-.94,.37,.33,.665,0],[-.78,.38,.33,.67,0]])
	for side: float in [-1.0,1.0]:
		connector_beam(nose,"NoseTechnicSpar",Vector3(side*.12,.285,-2.62),Vector3(side*.29,.34,-.88),BLACK)
		joint(nose,Vector3(side*.19,.385,-2.22),side,true)
		joint(nose,Vector3(side*.35,.49,-1.11),side)
	label(nose,identity.prototype_name,Vector3(0,.57,-1.57),Vector3(-PI/2-.14,0,0),.0011)

func _sidepod(side: float) -> void:
	var pod:=Node3D.new()
	pod.name="TechnicSidepodLeft" if side<0 else "TechnicSidepodRight"
	exterior.add_child(pod)
	moulded(pod,"RadiatorShoulder",[[-.62,.22,.49,.75,side*.68],[-.44,.275,.43,.78,side*.67],[-.15,.28,.40,.745,side*.67]])
	moulded(pod,"SidePanel",[[-.125,.275,.40,.742,side*.67],[.20,.26,.365,.71,side*.66],[.56,.22,.34,.63,side*.61]])
	moulded(pod,"TaperedRearPanel",[[.585,.205,.34,.625,side*.59],[.96,.15,.31,.49,side*.49],[1.36,.095,.30,.385,side*.35]])
	# The radiator is recessed beneath a separate rounded intake lip.
	moulded(pod,"RecessedRadiator",[[-.643,.165,.545,.677,side*.68],[-.629,.165,.545,.677,side*.68]],BLACK)
	moulded(pod,"IntakeLip",[[-.656,.215,.682,.728,side*.68],[-.56,.235,.70,.754,side*.68]])
	for i in range(5):
		box(pod,Vector3(side*(.55+i*.065),.609,-.652),Vector3(.009,.115,.014),Color("343940"))
	connector_beam(pod,"PerforatedSill",Vector3(side*.89,.31,-.48),Vector3(side*.70,.31,.91),BLACK)
	connector_beam(pod,"IntakeMount",Vector3(side*.86,.46,-.86),Vector3(side*.88,.46,-.62),RED)
	connector_beam(pod,"RearDiagonal",Vector3(side*.67,.32,.90),Vector3(side*.33,.59,1.46),BLACK)
	for at: Vector3 in [Vector3(.955,.54,-.32),Vector3(.90,.46,.29),Vector3(.68,.37,.95)]:
		joint(pod,Vector3(side*at.x,at.y,at.z),side,at.z>.8)
	for i in range(5):
		var vent:=box(pod,Vector3(side*(.68-i*.026),.71-i*.028,.13+i*.105),Vector3(.19,.009,.025),BLACK)
		vent.rotation.y=side*.22
	label(pod,identity.prototype_name,Vector3(side*.975,.555,-.01),Vector3(0,side*PI/2,0),.00115)

func _engine_cover() -> void:
	# Two moulded airbox cheeks, rather than a tall flat central slab.
	for side: float in [-1.0,1.0]:
		moulded(exterior,"AirboxCheek",[[.61,.132,.49,1.105,side*.14],[.82,.14,.45,1.115,side*.15],[1.12,.108,.40,.945,side*.12]])
		moulded(exterior,"EngineTail",[[1.14,.108,.40,.93,side*.12],[1.48,.075,.35,.68,side*.085],[1.94,.035,.31,.405,side*.045]])
		connector_beam(exterior,"ExposedGearboxBeam",Vector3(side*.35,.33,1.15),Vector3(side*.30,.42,1.96),BLACK)
		link(exterior,Vector3(side*.22,.42,1.80),Vector3(side*.30,.66,1.29),.035,Color("555a61"))
		for i in range(7):
			var spring:=TorusMesh.new()
			spring.inner_radius=.039
			spring.outer_radius=.052
			spring.rings=12
			spring.ring_segments=8
			var coil:=mesh_node(exterior,spring,mat(Color("525860"),.6,.4),Vector3(side*.25,.49+i*.02,1.65-i*.045))
			coil.quaternion=Quaternion(Vector3.UP,Vector3(side*.08,.24,-.51).normalized())
	box(exterior,Vector3(0,1.065,.617),Vector3(.20,.12,.025),BLACK)

func _wing(front: bool) -> void:
	var wing:=Node3D.new()
	wing.name="FrontWing" if front else "RearWing"
	add_child(wing)
	var z: float=-2.65 if front else 2.30
	var height: float=.25 if front else 1.0
	var span: float=1.26 if front else .98
	for i in range(3 if front else 2):
		var h: float=height+i*(.052 if front else .15)
		var center: float=z+i*.13
		moulded(wing,"MouldedWingBlade",[[center-.13,span-.07,h-.012,h+.012,0],[center-.065,span,h-.016,h+.02,0],[center+.11,span-.015,h+.005,h+.032,0]],BLACK if i==0 else RED)
	for side: float in [-1.0,1.0]:
		moulded(wing,"MouldedEndplate",[[z-.20,.028,height-.035,height+.13,side*span],[z+.10,.03,height-.015,height+.14,side*span],[z+.45,.025,height+.02,height+.15,side*span]],BLACK if front else RED)
		# Holes remain open above the endplate instead of being backed by solid panels.
		connector_beam(wing,"VisibleEndplateBeam",Vector3(side*span,height+.23,z-.12),Vector3(side*span,height+.23,z+.39),BLACK)
		joint(wing,Vector3(side*(span+.05),height+.23,z+.29),side,true)
		if not front:
			connector_beam(wing,"RearWingPylon",Vector3(side*.24,.4,1.96),Vector3(side*.24,.99,2.28),BLACK)
	if not front: label(wing,identity.prototype_name,Vector3(0,1.18,2.62),Vector3.ZERO,.0016)

func _ready() -> void:
	super._ready()
	for node in exterior.get_children():
		if node.name.begins_with("MirrorHousing") or (node is MeshInstance3D and is_equal_approx(absf(node.position.x),.68) and is_equal_approx(node.position.y,.74)):
			exterior.remove_child(node)
			node.queue_free()
	for side: float in [-1.0,1.0]:
		connector_beam(exterior,"MirrorTechnicArm",Vector3(side*.43,.67,-.70),Vector3(side*.98,.80,-.60),BLACK)
		var mirror_scale: float=.70 if identity.prototype_name.ends_with("LEGO") else 1.0
		var sections: Array=[[-.72,.085,.78,.88,side*1.015],[-.64,.13,.775,.90,side*1.015],[-.548,.13,.775,.90,side*1.015]]
		for section: Array in sections:
			section[0]=-.63+(float(section[0])+.63)*mirror_scale
			section[1]=float(section[1])*mirror_scale
			section[2]=.8375+(float(section[2])-.8375)*mirror_scale
			section[3]=.8375+(float(section[3])-.8375)*mirror_scale
		moulded(exterior,"MirrorHousing",sections)
		joint(exterior,Vector3(side*(1.015+.135*mirror_scale),.825,-.63),side)
	# AI cars keep the physical housings but never allocate rear-view cameras.
	# This reserves the GPU budget for the player's readable cockpit mirrors.
	if not get_parent().get_meta("ai_grid", false):
		var mirrors:=preload("res://scripts/p16_mirrors.gd").new()
		mirrors.name="FunctionalMirrors"
		add_child(mirrors)
	set_surface_wetness(0)

func _halo() -> void:
	var halo:=Node3D.new()
	halo.name="RaisedHalo"
	exterior.add_child(halo)
	var previous:=Vector3.ZERO
	for i in range(49):
		var angle: float=-PI/2+PI*i/48.0
		var point:=Vector3(.42*sin(angle),1.16+.018*cos(angle),.58-1.36*cos(angle))
		if i>0: link(halo,previous,point,.027,BLACK)
		previous=point
	for side: float in [-1.0,1.0]:
		link(halo,Vector3(side*.42,.64,.58),Vector3(side*.42,1.16,.58),.031,BLACK)
	link(halo,Vector3(0,.63,-.78),Vector3(0,1.178,-.78),.017,BLACK)

