extends "res://scripts/p162_model.gd"

# Third generation is a derived design: no duplicate car factory or physics.
func detail_batch(parent: Node3D, label_name: String, transforms: Array[Transform3D], color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = transforms.size()
	for i: int in range(transforms.size()):
		batch.set_instance_transform(i,transforms[i])
	var node := MultiMeshInstance3D.new()
	node.name = label_name
	node.multimesh = batch
	node.material_override = mat(color)
	parent.add_child(node)

func mat(color: Color, metal: float = 0.0, roughness: float = .48) -> StandardMaterial3D:
	var result := super.mat(color,metal,roughness)
	if color==RED:
		result.roughness = .30
		result.clearcoat = .30
		result.clearcoat_roughness = .26
	return result

func revised_sections(label_name: String, sections: Array) -> Array:
	var revised := sections.duplicate(true)
	for section: Array in revised:
		var z: float = section[0]
		if label_name=="ContinuousNose":
			section[1] *= 1.07 if z> -1.8 else .94
			section[3] = maxf(section[2]+.012,section[3]-(.025 if z< -2.0 else 0.0))
		elif label_name=="UndercutBody":
			section[2] += .065 if z<.55 else .015
			section[3] += .025 if z<.2 else -.015
			section[1] *= 1.04 if z<.55 else .90
		elif label_name=="CokeBottleEngineCover" and z>1.0:
			section[1] *= .88
			section[3] -= .035
		elif label_name.begins_with("FrontFlap"):
			section[1] *= 1.10
			section[4] *= 1.12
	return revised

func loft(parent: Node3D, label_name: String, sections: Array, color: Color, trough: float = 0, foil: bool = false) -> MeshInstance3D:
	return super.loft(parent,label_name,revised_sections(label_name,sections),color,trough,foil)

func pod_surface(sections: Array, z: float, angle: float) -> Vector3:
	# Trim follows the revised skin rather than floating at the old .2 shape.
	return super.pod_surface(revised_sections("UndercutBody",sections),z,angle)

func _front_nose() -> void:
	super._front_nose()
	for side: float in [-1.0,1.0]:
		loft(exterior,"NoseTransition",[[-1.48,.025,.39,.55,side*.23],[-1.12,.035,.39,.59,side*.30],[-.82,.04,.38,.62,side*.36]],RED)
		loft(exterior,"FrontFlowGuide",[[-1.18,.012,.26,.40,side*.43],[-.85,.012,.25,.44,side*.56],[-.62,.012,.25,.40,side*.65]],BLACK)

func _sidepod(side: float) -> void:
	super._sidepod(side)
	var pod: Node3D = exterior.get_node("SculptedSidepodLeft" if side<0 else "SculptedSidepodRight")
	for node: Node in pod.get_children():
		if node is MeshInstance3D and absf(node.position.x)>.9 and is_equal_approx(node.position.y,.43):
			node.position += Vector3(side*.028,.05,0)
	loft(pod,"RaisedIntakeBrow",[[-.56,.245,.70,.75,side*.70],[-.44,.275,.72,.78,side*.70],[-.22,.28,.73,.78,side*.70]],RED)
	var grill: Array[Transform3D] = []
	var vents: Array[Transform3D] = []
	for i: int in range(6):
		grill.append(Transform3D(Basis.IDENTITY.scaled(Vector3(.009,.105,.014)),Vector3(side*(.55+i*.06),.61,-.514)))
	detail_batch(pod,"RadiatorGrill",grill,Color("30363b"))
	loft(pod,"UndercutGuide",[[-.55,.018,.30,.37,side*.91],[.05,.018,.27,.32,side*.95],[.73,.014,.26,.30,side*.77]],BLACK)
	for i: int in range(6):
		vents.append(Transform3D(Basis(Vector3.UP,side*.32).scaled(Vector3(.17,.012,.027)),Vector3(side*(.48-i*.018),.66-i*.035,.44+i*.13)))
	detail_batch(pod,"CoolingLouvers",vents,BLACK)

func _engine_cover() -> void:
	super._engine_cover()
	for side: float in [-1.0,1.0]:
		loft(exterior,"RearCoolingExit",[[1.67,.022,.40,.57,side*.135],[2.04,.028,.37,.51,side*.10]],BLACK)
		for i: int in range(3):
			link(exterior,Vector3(side*.12,.43+i*.027,1.98),Vector3(side*.17,.43+i*.027,2.09),.006,Color("424951"))

func _wing(front: bool) -> void:
	super._wing(front)
	var assembly: Node3D = get_node("FrontWing" if front else "RearWing")
	if not front:
		for side: float in [-1.0,1.0]:
			link(assembly,Vector3(side*.70,1.10,2.32),Vector3(side*.70,1.21,2.44),.012,BLACK)
			link(assembly,Vector3(side*.12,1.08,2.26),Vector3(side*.12,1.17,2.45),.013,BLACK)
			socket(assembly,Vector3(side*.70,1.18,2.41),Vector3(side,0,0),BLACK)

func _cockpit() -> void:
	super._cockpit()
	for side: float in [-1.0,1.0]:
		# Small sewn patches on human gloves; the hand anatomy/rig is retained.
		ellipsoid(hands,Vector3(side*.273,.005,.111),Vector3(.027,.032,.004),Color("d4d1c8"),.96)
		var paddle := box(wheel,Vector3(side*.179,-.005,-.041),Vector3(.038,.105,.009),Color("22262b"))
		paddle.rotation.z = side*.15

func _helmet() -> void:
	super._helmet()
	var helmet: Node3D = get_node("ExternalHelmet")
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in range(32):
		for index: Vector2i in [Vector2i(i,0),Vector2i(i+1,0),Vector2i(i+1,1),Vector2i(i,0),Vector2i(i+1,1),Vector2i(i,1)]:
			var angle := lerpf(-PI/2,PI/2,index.x/32.0)
			tool.add_vertex(Vector3(-.012 if index.y==0 else .012,.162*cos(angle),.157*sin(angle)))
	tool.generate_normals()
	var stripe := mesh_node(helmet,tool.commit(),mat(RED))
	stripe.name = "HelmetRacingStripe"

func _wheel(side: float, z: float, rear: bool) -> void:
	super._wheel(side,z,rear)
	var rotor: Node3D = get_node(("RearWheel" if rear else "FrontWheel")+("Left" if side<0 else "Right"))
	var tire: MeshInstance3D = rotor.get_child(0)
	var width := .44 if rear else .36
	var profile := [Vector2(-.5*width,.25),Vector2(-.5*width,.34),Vector2(-.47*width,.385),Vector2(-.40*width,.416),Vector2(-.29*width,.43),Vector2(0,.43),Vector2(.29*width,.43),Vector2(.40*width,.416),Vector2(.47*width,.385),Vector2(.5*width,.34),Vector2(.5*width,.25)]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: int in range(profile.size()-1):
		for segment: int in range(96):
			for index: Vector2i in [Vector2i(row,segment),Vector2i(row+1,segment),Vector2i(row+1,segment+1),Vector2i(row,segment),Vector2i(row+1,segment+1),Vector2i(row,segment+1)]:
				var point: Vector2 = profile[index.x]
				var tangent: Vector2 = profile[mini(index.x+1,profile.size()-1)]-profile[maxi(index.x-1,0)]
				var normal := Vector2(-tangent.y,tangent.x).normalized()
				var angle := TAU*index.y/96.0
				tool.set_normal(Vector3(normal.x,normal.y*cos(angle),normal.y*sin(angle)))
				# Arc-row UV avoids degenerate tangents on the vertical sidewall.
				tool.set_uv(Vector2(float(index.x)/(profile.size()-1),index.y/96.0))
				tool.add_vertex(Vector3(point.x,cos(angle)*point.y,sin(angle)*point.y))
	tool.index()
	tool.generate_tangents()
	tire.mesh = tool.commit()
	tire.name = "DetailedRainRubber"
	var rubber := ShaderMaterial.new()
	rubber.shader = preload("res://assets/shaders/p163_rubber.gdshader")
	rubber.set_shader_parameter("tire_width",width)
	tire.material_override = rubber
	for child: Node in rotor.get_children():
		if child is Label3D:
			child.text = identity.prototype_name+" / RAIN" if child.position.y>0 else "RADIAL  /  18"
			child.modulate = Color("b1ada7")
			child.pixel_size = .00036
	for face: float in [-1.0,1.0]:
		var edge := width*.5+.002
		_lathe(rotor,[[edge+.003,.266],[edge+.006,.261],[edge+.004,.255]],face,mat(Color("454950"),.40,.42))
		_lathe(rotor,[[edge+.003,.311],[edge+.004,.313],[edge+.003,.315]],face,mat(Color("33353a"),0,.78))
		link(rotor,Vector3(face*(edge-.014),-.15,.08),Vector3(face*(edge+.006),-.15,.08),.009,Color("454950"))

