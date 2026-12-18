extends Node3D

const INNER_RADIUS := 9.8
const ARCH_RISE := 6.8
const SPRING_HEIGHT := 1.1
const OUTER_RADIUS := 11.15
const OUTER_RISE := 8.0
const DECK_TOP := 9.65
const DEPTH := 6.2
const PALETTE := [Color("cab18a"),Color("d6bf98"),Color("bca17a"),Color("cdb68e"),Color("d9c59e")]
var spectator_count := 0
var _stone_tool := SurfaceTool.new()
var _mortar_tool := SurfaceTool.new()
var _rng := RandomNumberGenerator.new()

func arch_height_at(x: float) -> float:
	return SPRING_HEIGHT+ARCH_RISE*sqrt(maxf(0,1-pow(x/INNER_RADIUS,2)))

func setup(pose: Transform3D) -> void:
	name="Sector3StoneBridge"
	transform=pose
	_rng.seed=72163
	_stone_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_mortar_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_arch()
	_abutments()
	_deck_and_parapets()
	_stairs()
	_finish()
	_crowd()
	add_to_group("egypt_stone_bridge")
	set_meta("spectator_count",spectator_count)
	set_meta("deck_height",DECK_TOP)

func _triangle(tool: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,normal: Vector3,color: Color) -> void:
	var points: Array[Vector3]=[a,b,c]
	if (b-a).cross(c-a).dot(normal)>0: points.reverse()
	for point: Vector3 in points:
		tool.set_normal(normal); tool.set_color(color)
		tool.set_uv(Vector2(point.x,point.y))
		tool.add_vertex(point)

func _stone(polygon: PackedVector2Array,depth: float,z: float,color: Color,mortar: bool=false) -> void:
	if polygon.size()<3: return
	var tool := _mortar_tool if mortar else _stone_tool
	var poly := polygon.duplicate()
	var area := 0.0
	for i in poly.size(): area+=poly[i].cross(poly[(i+1)%poly.size()])
	if area<0: poly.reverse()
	var indices := Geometry2D.triangulate_polygon(poly)
	for offset in range(0,indices.size(),3):
		for sign_value: float in [-1.,1.]:
			var a: Vector2=poly[indices[offset]]; var b: Vector2=poly[indices[offset+1]]; var c: Vector2=poly[indices[offset+2]]
			_triangle(tool,Vector3(a.x,a.y,z+sign_value*depth*.5),Vector3(b.x,b.y,z+sign_value*depth*.5),Vector3(c.x,c.y,z+sign_value*depth*.5),Vector3.BACK*sign_value,color)
	for i in poly.size():
		var a := poly[i]; var b := poly[(i+1)%poly.size()]
		var side := (b-a).normalized()
		var normal := Vector3(side.y,-side.x,0)
		var an := Vector3(a.x,a.y,z-depth*.5); var af := Vector3(a.x,a.y,z+depth*.5)
		var bn := Vector3(b.x,b.y,z-depth*.5); var bf := Vector3(b.x,b.y,z+depth*.5)
		_triangle(tool,an,af,bf,normal,color); _triangle(tool,an,bf,bn,normal,color)

func _box(at: Vector3,size: Vector3,color: Color) -> void:
	_stone(PackedVector2Array([Vector2(at.x-size.x*.5,at.y-size.y*.5),Vector2(at.x+size.x*.5,at.y-size.y*.5),Vector2(at.x+size.x*.5,at.y+size.y*.5),Vector2(at.x-size.x*.5,at.y+size.y*.5)]),size.z,at.z,color)

func _tint() -> Color: return PALETTE[_rng.randi_range(0,PALETTE.size()-1)]

func _arch() -> void:
	var segments := 31
	for i in segments:
		var a := PI*i/segments
		var b := PI*(i+1)/segments
		var inner_a := Vector2(INNER_RADIUS*cos(a),SPRING_HEIGHT+ARCH_RISE*sin(a))
		var inner_b := Vector2(INNER_RADIUS*cos(b),SPRING_HEIGHT+ARCH_RISE*sin(b))
		var outer_a := Vector2(OUTER_RADIUS*cos(a),SPRING_HEIGHT+OUTER_RISE*sin(a))
		var outer_b := Vector2(OUTER_RADIUS*cos(b),SPRING_HEIGHT+OUTER_RISE*sin(b))
		_stone(PackedVector2Array([inner_a,outer_a,outer_b,inner_b]),5.74,0,Color("81725b"),true)
		var gap := .003
		var aa := a+gap; var bb := b-gap
		_stone(PackedVector2Array([Vector2(INNER_RADIUS*cos(aa),SPRING_HEIGHT+ARCH_RISE*sin(aa)),Vector2(OUTER_RADIUS*cos(aa),SPRING_HEIGHT+OUTER_RISE*sin(aa)),Vector2(OUTER_RADIUS*cos(bb),SPRING_HEIGHT+OUTER_RISE*sin(bb)),Vector2(INNER_RADIUS*cos(bb),SPRING_HEIGHT+ARCH_RISE*sin(bb))]),6.0,0,Color("dfc59a") if i==segments/2 else _tint())
	# A closed stone spandrel joins the arch ring to a level walking deck.
	var spandrel := PackedVector2Array([Vector2(-OUTER_RADIUS,9.4),Vector2(OUTER_RADIUS,9.4)])
	for i in 63:
		var angle := PI*i/62.0
		spandrel.append(Vector2(OUTER_RADIUS*cos(angle),SPRING_HEIGHT+OUTER_RISE*sin(angle)))
	_stone(spandrel,5.7,0,Color("948064"),true)
	for row in 15:
		var y0 := SPRING_HEIGHT+row*.555+.018
		var y1 := minf(9.4,y0+.52)
		for column in 22:
			var x0 := -12.0+column*1.15+(row%2)*.575+.025
			var x1 := x0+1.10
			var cell := PackedVector2Array([Vector2(x0,y0),Vector2(x1,y0),Vector2(x1,y1),Vector2(x0,y1)])
			for clipped: PackedVector2Array in Geometry2D.intersect_polygons(cell,spandrel):
				for z: float in [-2.93,2.93]: _stone(clipped,.24,z,_tint())

func _abutments() -> void:
	for sign_value: float in [-1.,1.]:
		for row in 16:
			for column in 3:
				var x := sign_value*(10.4+column*1.17)
				_box(Vector3(x,-.12+(row+.5)*.595,0),Vector3(1.145,.57,6.0),_tint())
		_box(Vector3(sign_value*11.6,.12,0),Vector3(4.15,.42,6.5),Color("ac936b"))
		_box(Vector3(sign_value*11.6,9.28,0),Vector3(4.3,.26,6.55),Color("ddc69b"))

func _deck_and_parapets() -> void:
	# Continuous floor supports every spectator; all masonry has real collision.
	_box(Vector3(0,9.48,0),Vector3(28,.34,6.6),Color("e0cba5"))
	for z: float in [-3.12,3.12]:
		for i in 28:
			_box(Vector3(-13.5+i,DECK_TOP+.17,z),Vector3(.97,.34,.46),_tint())
			_box(Vector3(-13.5+i,DECK_TOP+1.02,z),Vector3(.98,.16,.52),Color("dfc8a0"))
		for i in 15:
			_box(Vector3(-13.65+i*1.95,DECK_TOP+.65,z),Vector3(.27,.76,.38),_tint())
	for x: float in [-13.7,13.7]:
		for z: float in [-3.12,3.12]:
			_box(Vector3(x,DECK_TOP+.6,z),Vector3(.65,1.2,.65),Color("c2a67e"))
			_box(Vector3(x,DECK_TOP+1.25,z),Vector3(.82,.15,.82),Color("dfc8a0"))

func _stairs() -> void:
	for sign_value: float in [-1.,1.]:
		for step in 25:
			var height := DECK_TOP*(step+1)/25.0
			var x := sign_value*(28.2-step*.58)
			_box(Vector3(x,height*.5-.04,0),Vector3(.60,height+.08,4.8),_tint())
			# Stepped coping on either side of the broad pedestrian approach.
			for z: float in [-2.62,2.62]:
				_box(Vector3(x,height*.5+.32,z),Vector3(.59,height+.64,.38),_tint())

func _finish() -> void:
	var body := StaticBody3D.new(); body.name="StoneBridgeCollision"; body.collision_layer=1; body.collision_mask=2; add_child(body)
	for pair: Array in [[_stone_tool,"SandstoneMasonry"],[_mortar_tool,"ArchMortarAndSpandrel"]]:
		var mesh: ArrayMesh=pair[0].commit()
		var node := MeshInstance3D.new(); node.name=pair[1]; node.mesh=mesh
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo=true; material.vertex_color_is_srgb=true
		material.roughness=.94
		var noise := FastNoiseLite.new(); noise.seed=7216; noise.frequency=.045; noise.fractal_octaves=3
		var grain := NoiseTexture2D.new(); grain.width=256; grain.height=256; grain.noise=noise; grain.seamless=true
		var palette := Gradient.new(); palette.set_color(0,Color(.84,.82,.78)); palette.set_color(1,Color(1,.99,.96)); grain.color_ramp=palette
		material.albedo_texture=grain
		material.uv1_triplanar=true; material.uv1_scale=Vector3.ONE*.40
		material.normal_enabled=true; material.normal_texture=preload("res://assets/textures/rock/rock_01_nor_gl_1k.jpg"); material.normal_scale=.08
		node.material_override=material; add_child(node)
		var shape := CollisionShape3D.new(); shape.shape=mesh.create_trimesh_shape(); body.add_child(shape)

func _crowd() -> void:
	for side: float in [-1.,1.]:
		var fans := preload("res://scripts/bridge_crowd.gd").new()
		fans.name="BridgeFansFront" if side>0 else "BridgeFansBack"
		fans.standing_only=true; fans.width_override=24.0; fans.occupancy=.98
		fans.position=Vector3(0,DECK_TOP,side*2.15)
		fans.rotation.y=PI if side>0 else 0.0
		fans.crowd_seed=7216+int(side)
		fans.primary_color=Color("175c65"); fans.secondary_color=Color("d6aa45")
		add_child(fans)
		spectator_count+=fans.spectator_count
