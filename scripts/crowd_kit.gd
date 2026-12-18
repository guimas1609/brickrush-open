class_name RaceCrowdKit
extends Node3D

# Reusable race furniture. Local -Z faces the circuit. Dimensions are metres.
# Maps opt into structural collisions; standalone visual use stays lightweight.
@export var collision_enabled: bool = false
@export_enum("S", "M", "L") var size_preset: String = "M"
@export var width_override: float = 0.0
@export var crowd_seed: int = 417
@export_range(.0, 1.0) var occupancy: float = .90
@export var standing_only: bool = false
@export var roof_enabled: bool = true
@export var fan_zone_enabled: bool = false
@export var primary_color := Color("157a83")
@export var secondary_color := Color("f0be43")
@export var uniform_shirts := false
@export var banner_text := "RACE CLUB"
@export var animate_crowd: bool = true
var spectator_count := 0
var flag_count := 0
var kit_width := 0.0
var row_count := 0
var _batches: Dictionary = {}
var _meshes: Dictionary = {}
var _static_material: StandardMaterial3D
var _arm_material: ShaderMaterial
var _flag_material: ShaderMaterial
var _rng := RandomNumberGenerator.new()
const SKIN := Color("f6c644")
const FRAME := Color("38464c")
const SHIRTS := [Color("c83935"), Color("177e91"), Color("e5b640"), Color("ece4d0"), Color("26548c"), Color("4c805d"), Color("b45f31"), Color("e2b3a3")]
const TROUSERS := [Color("25364c"), Color("3d4449"), Color("675746"), Color("ddd8c5")]

func _ready() -> void:
	_rng.seed = crowd_seed
	kit_width = width_override if width_override > 0 else {"S": 14.0, "M": 22.0, "L": 32.0}[size_preset]
	row_count = {"S": 3, "M": 4, "L": 6}[size_preset]
	_static_material = StandardMaterial3D.new()
	_static_material.vertex_color_use_as_albedo = true
	_static_material.vertex_color_is_srgb = true
	_static_material.roughness = .54
	_arm_material = ShaderMaterial.new()
	_arm_material.shader = preload("res://assets/shaders/crowd_motion.gdshader")
	_arm_material.set_shader_parameter("motion_enabled",animate_crowd)
	_flag_material = ShaderMaterial.new()
	_flag_material.shader = preload("res://assets/shaders/crowd_motion.gdshader")
	_flag_material.set_shader_parameter("fabric", true)
	_flag_material.set_shader_parameter("motion_enabled",animate_crowd)
	if standing_only:
		_build_standing()
	else:
		_build_stand()
		if fan_zone_enabled:
			_build_fan_zone()
	_flush()
	_build_distance_proxy()
	if collision_enabled:
		_build_collisions()
	set_meta("spectator_count", spectator_count)
	set_meta("crowd_kit", true)

func _build_collisions() -> void:
	var body := StaticBody3D.new()
	body.name = "CrowdStructureCollision"
	body.collision_layer = 1
	body.collision_mask = 2
	add_child(body)
	# The visible front railing stops the car before the spectators. Stepped
	# decks match the stand geometry instead of adding a tall invisible wall.
	_collision_box(body,Vector3(kit_width,1.1,.18),Vector3(0,.55,-.65))
	if not standing_only:
		for row in row_count:
			var height := .35 + row * .68
			_collision_box(body,Vector3(kit_width,height,1.3),Vector3(0,height*.5,row*1.3))

func _collision_box(body: StaticBody3D, size: Vector3, at: Vector3) -> void:
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	collider.position = at
	body.add_child(collider)

func _build_stand() -> void:
	var depth := float(row_count) * 1.3 + .8
	_box(Vector3(kit_width+1.2,.26,depth+1.1), Vector3(0,.02,depth*.5-.4), Color("bcb7a5"))
	for row in row_count:
		var deck := .35 + row * .68
		var z := row * 1.3
		_box(Vector3(kit_width,deck,1.3), Vector3(0,deck*.5,z), Color("727c7e"))
		for side: float in [-1.0, 1.0]:
			var block_width := kit_width*.5-1.15
			var x := side * (kit_width*.25+.45)
			_box(Vector3(block_width,.16,.40), Vector3(x,deck+.47,z-.08), primary_color if row%2==0 else secondary_color)
			_box(Vector3(block_width,.42,.10), Vector3(x,deck+.73,z+.20), primary_color)
		# Central aisle with intermediate steps; no seats across the stair.
		_box(Vector3(1.55,deck-.34 if row>0 else .18,.65), Vector3(0,(deck-.34)*.5,z-.34), Color("969f9d"))
		var columns := maxi(4,int((kit_width-2.6)/.88))
		for column in columns:
			var x := lerpf(-kit_width*.5+.65,kit_width*.5-.65,float(column)/(columns-1))
			if absf(x)<1.05 or _rng.randf()>occupancy:
				continue
			var at := Vector3(x+_rng.randf_range(-.06,.06),deck+.56,z-.08)
			_person(at,true)
	var back := (row_count-1)*1.3+.65
	var top := .35+(row_count-1)*.68+1.8
	for side: float in [-1.0,1.0]:
		var x := side*(kit_width*.5+.12)
		for z: float in [-.65, back]:
			_box(Vector3(.12,top+1.1,.12),Vector3(x,(top+1.1)*.5,z),FRAME)
		for row in row_count:
			var deck := .35+row*.68
			_box(Vector3(.10,.85,.10),Vector3(x,deck+.44,row*1.3),FRAME)
			_box(Vector3(.10,.08,1.35),Vector3(x,deck+.87,row*1.3),FRAME)
	_box(Vector3(kit_width,.10,.10),Vector3(0,top-.15,back),FRAME)
	if roof_enabled:
		var roof_y := top+.8
		# Separate canopy panels and trusses read as assembled race furniture.
		var panels := maxi(3,int(kit_width/3.0))
		for panel in panels:
			var x := lerpf(-kit_width*.5,kit_width*.5,float(panel+.5)/panels)
			_box(Vector3(kit_width/panels-.03,.15,depth+1.5),Vector3(x,roof_y,depth*.5-.5),Color("ece5d1") if panel%3!=0 else primary_color)
		_box(Vector3(kit_width+.7,.32,.20),Vector3(0,roof_y-.1,-1.15),primary_color)
		for x: float in [-kit_width*.5,0.0,kit_width*.5]:
			_box(Vector3(.10,.26,depth+1.0),Vector3(x,roof_y-.24,depth*.5-.5),FRAME)
	# Track-facing fascia and sign. Keep lettering modest and readable nearby.
	_box(Vector3(kit_width,.70,.16),Vector3(0,.5,-.86),primary_color)
	_label(banner_text,Vector3(0,.54,-.965),.012)
	for side: float in [-1.0,1.0]:
		_flag(Vector3(side*(kit_width*.5+.7),top+.4,back),2.4,1.1,primary_color if side<0 else secondary_color)

func _build_standing() -> void:
	row_count = 2
	for row in 2:
		for column in maxi(4,int(kit_width/.85)):
			if _rng.randf()>occupancy:
				continue
			var at := Vector3(-kit_width*.5+column*.85+_rng.randf_range(-.09,.09),0,row*.85+_rng.randf_range(-.1,.1))
			_person(at,false)
	_box(Vector3(kit_width+1.0,.12,.12),Vector3(0,.85,-.65),FRAME)
	for x in range(0,int(kit_width)+1,3):
		_box(Vector3(.10,1.05,.10),Vector3(-kit_width*.5+x,.525,-.65),FRAME)

func _person(at: Vector3, seated: bool) -> void:
	var jersey: Color = primary_color if uniform_shirts else SHIRTS[_rng.randi_range(0,SHIRTS.size()-1)]
	var pants: Color = TROUSERS[_rng.randi_range(0,TROUSERS.size()-1)]
	var scale_factor := _rng.randf_range(.92,1.08)
	var yaw := _rng.randf_range(-.16,.16)
	var actor := Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*scale_factor),at)
	var pelvis := .63 if not seated else .0
	var root_pose := actor.translated_local(Vector3(0,pelvis,0))
	_box(Vector3(.32,.11,.20),Vector3(0,.05,0),pants,root_pose)
	_part("torso",_torso(),root_pose*Transform3D(Basis.IDENTITY,Vector3(0,.12,0)),Color(0,0,0,0),null,jersey)
	_cylinder(.074,.07,Vector3(0,.51,0),SKIN,root_pose)
	_cylinder(.145,.235,Vector3(0,.64,0),SKIN,root_pose)
	_cylinder(.074,.045,Vector3(0,.785,0),SKIN,root_pose)
	# Eyes and a small three-piece smile face -Z, the same as the grandstand.
	for side: float in [-1.0,1.0]:
		_box(Vector3(.026,.033,.015),Vector3(side*.054,.66,-.142),Color("23272b"),root_pose)
		_box(Vector3(.018,.018,.014),Vector3(side*.034,.592,-.141),Color("23272b"),root_pose)
	_box(Vector3(.060,.014,.015),Vector3(0,.581,-.143),Color("23272b"),root_pose)
	var hat := _rng.randi_range(0,4)
	if hat<3:
		var hair_color: Color = [Color("382921"),Color("23272b"),Color("8b6240")][hat]
		_cylinder(.151,.085,Vector3(0,.758,.01),hair_color,root_pose)
	elif hat==3:
		_cylinder(.153,.10,Vector3(0,.79,0),jersey,root_pose)
		_box(Vector3(.27,.035,.18),Vector3(0,.765,-.115),jersey,root_pose)
	for side: float in [-1.0,1.0]:
		if seated:
			_box(Vector3(.13,.15,.29),Vector3(side*.088,-.035,-.12),pants,root_pose)
			_box(Vector3(.13,.36,.14),Vector3(side*.088,-.30,-.23),pants,root_pose)
			_box(Vector3(.15,.10,.23),Vector3(side*.088,-.505,-.27),Color("303439"),root_pose)
		else:
			_box(Vector3(.13,.48,.16),Vector3(side*.088,-.24,0),pants,root_pose)
			_box(Vector3(.15,.13,.24),Vector3(side*.088,-.545,-.04),Color("303439"),root_pose)
	var pose := _rng.randi_range(0,5)
	var phase := _rng.randf()
	for side: float in [-1.0,1.0]:
		var raised := pose==0 or (pose==1 and side<0) or (pose==2 and side>0)
		var angle := side*(2.65 if raised else .17)
		var arm_pose := root_pose*Transform3D(Basis(Vector3.BACK,angle),Vector3(side*.22,.43,0))
		var wave := .16 if raised and animate_crowd else 0.0
		_part("arm",_arm(),arm_pose,Color(phase,wave,0,0),_arm_material,jersey)
	if spectator_count%17==3:
		_flag(actor*Vector3(.39,pelvis+.46,-.02),.85,.38,jersey)
	spectator_count+=1

func _build_fan_zone() -> void:
	# A small event compound around each stand, instead of isolated scenery.
	for side: float in [-1.0,1.0]:
		var x := side*(kit_width*.5+4.1)
		var tint := primary_color if side<0 else secondary_color
		for dx: float in [-2.5,2.5]:
			for z: float in [.7,4.7]:
				_box(Vector3(.10,2.9,.10),Vector3(x+dx,1.45,z),FRAME)
		for half: float in [-1.0,1.0]:
			var pose := Transform3D(Basis(Vector3.RIGHT,half*.18),Vector3(x,3.0,2.7+half*1.1))
			_box(Vector3(5.6,.10,2.35),Vector3.ZERO,Color("e8dfc9"),pose)
		_box(Vector3(5.4,.48,.10),Vector3(x,2.8,.55),tint)
		_box(Vector3(4.6,.95,.65),Vector3(x,.48,1.0),tint)
		_box(Vector3(4.85,.10,.85),Vector3(x,.99,1.0),Color("e9d1a3"))
		for item in 5:
			_cylinder(.09,.23,Vector3(x-1.2+item*.52,1.15,1.0),SHIRTS[item])
		for item in 3:
			_box(Vector3(.55,.55,.55),Vector3(x+side*(1.2+item*.12),.28+item*.55,3.7),Color("ae8050"))
		_cylinder(.30,.85,Vector3(x-side*2.3,.425,-1.0),Color("386e71"))
		_flag(Vector3(x+side*2.5,0,-1.1),4.4,1.35,tint)
		_label("FAN SHOP" if side<0 else "DRINKS",Vector3(x,2.83,.48),.0065)
		# A few standing visitors tie stalls and the seated audience together.
		for visitor in 5:
			_person(Vector3(x-1.8+visitor*.8,0,-1.2-_rng.randf()*.5),false)
	# Crowd barriers and an entry gap align with the central stair.
	for side: float in [-1.0,1.0]:
		var width := kit_width*.5-1.3
		var x := side*(kit_width*.25+.7)
		_box(Vector3(width,.08,.08),Vector3(x,.92,-3.1),FRAME)
		_box(Vector3(width,.07,.07),Vector3(x,.42,-3.1),FRAME)
		for dx: float in [-width*.5,0.0,width*.5]:
			_box(Vector3(.075,1.0,.075),Vector3(x+dx,.5,-3.1),FRAME)
	# Walkway slabs give the frontage a deliberate edge without touching track.
	for tile in 9:
		_box(Vector3(1.25,.045,1.2),Vector3(0,.035,-1.0+tile*.45),Color("b4aa8c"))

func _torso() -> Mesh:
	var key := "torso"
	if _meshes.has(key): return _meshes[key]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vertices := [Vector3(-.15,0,-.11),Vector3(.15,0,-.11),Vector3(.21,.36,-.10),Vector3(-.21,.36,-.10),Vector3(-.15,0,.11),Vector3(.15,0,.11),Vector3(.21,.36,.10),Vector3(-.21,.36,.10)]
	for index in [0,2,1,0,3,2,4,5,6,4,6,7,0,4,7,0,7,3,1,2,6,1,6,5,3,7,6,3,6,2,0,1,5,0,5,4]:
		tool.set_color(Color.WHITE)
		tool.add_vertex(vertices[index])
	tool.generate_normals()
	_meshes[key]=tool.commit()
	return _meshes[key]

func _arm() -> Mesh:
	var key := "arm"
	if _meshes.has(key): return _meshes[key]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sleeve := BoxMesh.new()
	sleeve.size=Vector3(.14,.29,.17)
	_append(tool,sleeve,Transform3D(Basis.IDENTITY,Vector3(0,-.14,0)),Color.WHITE)
	var hand := CylinderMesh.new()
	hand.top_radius=.065; hand.bottom_radius=.065; hand.height=.12; hand.radial_segments=10; hand.rings=1
	# Vertex alpha marks the yellow hand; the shader keeps it independent of
	# the per-instance shirt tint, while all sleeves share one draw batch.
	_append(tool,hand,Transform3D(Basis(Vector3.RIGHT,PI*.5),Vector3(0,-.35,0)),Color(1,1,1,0))
	_meshes[key]=tool.commit()
	return _meshes[key]

func _flag(at: Vector3,height: float,width: float,color: Color) -> void:
	_cylinder(.022,height,at+Vector3.UP*height*.5,FRAME)
	var key := "flag"
	if not _meshes.has(key):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for step in 8:
			var x := float(step)/8.0
			var next := float(step+1)/8.0
			for uv: Vector2 in [Vector2(x,0),Vector2(next,0),Vector2(next,1),Vector2(x,0),Vector2(next,1),Vector2(x,1)]:
				tool.set_normal(Vector3.FORWARD)
				tool.set_color(Color.WHITE)
				tool.set_uv(uv)
				tool.add_vertex(Vector3(uv.x,-uv.y*.55,0))
		_meshes[key]=tool.commit()
	_part(key,_meshes[key],Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*width),at+Vector3.UP*height),Color(_rng.randf(),0,0,0),_flag_material,color)
	flag_count+=1

func _label(text: String,at: Vector3,pixel_size: float) -> void:
	var label := Label3D.new()
	label.text=text; label.font_size=48; label.pixel_size=pixel_size
	label.position=at; label.rotation.y=PI
	label.modulate=Color("f5ebd5"); label.outline_size=0
	label.visibility_range_end=110.0
	add_child(label)

func _build_distance_proxy() -> void:
	# Beyond the detailed crowd, retain a cheap occupied-stand silhouette.
	var proxy := Node3D.new()
	proxy.name="CrowdDistanceProxy"
	add_child(proxy)
	for row in row_count:
		var height := .35+row*.68 if not standing_only else .0
		var spacing := 1.3 if not standing_only else .85
		var meshes: Array[MeshInstance3D] = []
		if not standing_only:
			meshes.append(RacingGeometry.box(proxy,Vector3(kit_width,height,1.3),Vector3(0,height*.5,row*spacing),Color("626e70")))
		meshes.append(RacingGeometry.box(proxy,Vector3(kit_width*.92,.85,.38),Vector3(0,height+.9,row*spacing),primary_color if uniform_shirts else SHIRTS[row%SHIRTS.size()]))
		for mesh: MeshInstance3D in meshes:
			mesh.visibility_range_begin=205.0
			mesh.visibility_range_begin_margin=25.0
			mesh.visibility_range_end=900.0
			mesh.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	if roof_enabled and not standing_only:
		var roof := RacingGeometry.box(proxy,Vector3(kit_width+.5,.15,row_count*1.3+2.0),Vector3(0,.35+(row_count-1)*.68+2.6,row_count*.65-.1),Color("ddd5be"))
		roof.visibility_range_begin=205.0
		roof.visibility_range_begin_margin=25.0
		roof.visibility_range_end=900.0
		roof.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF

func _box(size: Vector3,at: Vector3,color: Color,parent_pose: Transform3D=Transform3D.IDENTITY) -> void:
	var key := "box"
	if not _meshes.has(key):
		var mesh := BoxMesh.new()
		_meshes[key]=_colored(mesh,Color.WHITE)
	_part(key,_meshes[key],parent_pose*Transform3D(Basis.IDENTITY.scaled(size),at),Color(0,0,0,0),null,color)

func _cylinder(radius: float,height: float,at: Vector3,color: Color,parent_pose: Transform3D=Transform3D.IDENTITY) -> void:
	var key := "cylinder"
	if not _meshes.has(key):
		var cylinder := CylinderMesh.new()
		cylinder.top_radius=1; cylinder.bottom_radius=1; cylinder.height=1; cylinder.radial_segments=12; cylinder.rings=1
		_meshes[key]=_colored(cylinder,Color.WHITE)
	_part(key,_meshes[key],parent_pose*Transform3D(Basis.IDENTITY.scaled(Vector3(radius,height,radius)),at),Color(0,0,0,0),null,color)

func _colored(mesh: Mesh,color: Color) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append(tool,mesh,Transform3D.IDENTITY,color)
	return tool.commit()

func _append(tool: SurfaceTool,mesh: Mesh,pose: Transform3D,color: Color) -> void:
	var arrays := mesh.surface_get_arrays(0)
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for index in indices:
		tool.set_color(color)
		tool.set_normal((pose.basis*normals[index]).normalized())
		tool.add_vertex(pose*vertices[index])

func _part(key: String,mesh: Mesh,pose: Transform3D,custom: Color=Color(0,0,0,0),material: Material=null,tint: Color=Color.WHITE) -> void:
	if not _batches.has(key):
		_batches[key]={"mesh":mesh,"poses":[],"custom":[],"colors":[],"material":material if material else _static_material}
	_batches[key].poses.append(pose)
	_batches[key].custom.append(custom)
	_batches[key].colors.append(tint)

func _flush() -> void:
	var geometry := Node3D.new()
	geometry.name="InstancedCrowd"
	add_child(geometry)
	for key: String in _batches:
		var batch: Dictionary = _batches[key]
		var multi := MultiMesh.new()
		multi.transform_format=MultiMesh.TRANSFORM_3D
		multi.use_custom_data=true
		multi.use_colors=true
		multi.mesh=batch.mesh
		multi.instance_count=batch.poses.size()
		for index in multi.instance_count:
			multi.set_instance_transform(index,batch.poses[index])
			multi.set_instance_custom_data(index,batch.custom[index])
			multi.set_instance_color(index,batch.colors[index])
		var node := MultiMeshInstance3D.new()
		node.name=key; node.multimesh=multi; node.material_override=batch.material
		node.visibility_range_end=230.0
		node.visibility_range_end_margin=25.0
		node.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		geometry.add_child(node)
	_batches.clear()
