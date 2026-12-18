extends RefCounted

var perforated: ArrayMesh
var cylinder: CylinderMesh
var scenery := preload("res://scripts/cristo_scenery.gd").new()
const GOLD := Color("b19b61")
const STEEL := Color("263a4c")

func _batch(track: RacingTrack, shape: String, mesh: Mesh, color: Color, transform: Transform3D) -> void:
	var key := shape+str(color)
	if not track.batches.has(key):
		track.batches[key] = {"color":color,"mesh":mesh,"transforms":[]}
	track.batches[key].transforms.append(transform)

func pin(track: RacingTrack, at: Vector3, axis: Vector3, radius: float, length: float, color: Color) -> void:
	if not cylinder:
		cylinder = CylinderMesh.new()
		cylinder.top_radius = 1
		cylinder.bottom_radius = 1
		cylinder.height = 1
		cylinder.radial_segments = 12
	var direction := axis.normalized()
	var rotation := Basis(Quaternion(Vector3.UP,direction))
	_batch(track,"pin",cylinder,color,Transform3D(rotation.scaled_local(Vector3(radius,length,radius)),at))

func _quad(tool: SurfaceTool, a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	var normal := (b-a).cross(c-a).normalized()
	for vertex: Vector3 in [a,b,c,a,c,d]:
		tool.set_normal(normal)
		tool.add_vertex(vertex)

func hole_mesh() -> ArrayMesh:
	if perforated: return perforated
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# An extruded square cell with an actual circular opening through X.
	for i in range(24):
		var angle_a := TAU*float(i)/24
		var angle_b := TAU*float(i+1)/24
		var circle_a := Vector2(cos(angle_a),sin(angle_a))
		var circle_b := Vector2(cos(angle_b),sin(angle_b))
		var outer_a := circle_a*.5/maxf(absf(circle_a.x),absf(circle_a.y))
		var outer_b := circle_b*.5/maxf(absf(circle_b.x),absf(circle_b.y))
		var inner_a := circle_a*Vector2(.29,.25)
		var inner_b := circle_b*Vector2(.29,.25)
		for sign_value: float in [-1.0,1.0]:
			var a := Vector3(sign_value*.5,outer_a.x,outer_a.y)
			var b := Vector3(sign_value*.5,outer_b.x,outer_b.y)
			var c := Vector3(sign_value*.5,inner_b.x,inner_b.y)
			var d := Vector3(sign_value*.5,inner_a.x,inner_a.y)
			if sign_value>0: _quad(tool,a,b,c,d)
			else: _quad(tool,d,c,b,a)
		_quad(tool,Vector3(-.5,inner_a.x,inner_a.y),Vector3(.5,inner_a.x,inner_a.y),Vector3(.5,inner_b.x,inner_b.y),Vector3(-.5,inner_b.x,inner_b.y))
		_quad(tool,Vector3(-.5,outer_b.x,outer_b.y),Vector3(.5,outer_b.x,outer_b.y),Vector3(.5,outer_a.x,outer_a.y),Vector3(-.5,outer_a.x,outer_a.y))
	perforated = tool.commit()
	return perforated

func rail(track: RacingTrack, a: Vector3,b: Vector3,index: int) -> void:
	var count := maxi(1,ceili(a.distance_to(b)/1.55))
	var basis := Basis.looking_at((b-a).normalized())
	for i in range(count):
		var at := a.lerp(b,(i+.5)/count)+Vector3.UP*.6
		_batch(track,"technic",hole_mesh(),GOLD,Transform3D(basis.scaled_local(Vector3(.65,1.2,a.distance_to(b)/count+.015)),at))
	# Smooth top cap and lower truss chord connect the perforated cells.
	track.beam(track,a+Vector3.UP*1.18,b+Vector3.UP*1.18,.14,GOLD)
	if index%4==0:
		track.beam(track,a-Vector3.UP*2.6,b-Vector3.UP*2.6,.3,STEEL)

func support(track: RacingTrack, top: Vector3,side: Vector3,tangent: Vector3) -> void:
	# Open ladder towers, with diagonal braces and round blue axle heads.
	for y in range(10,int(top.y),8):
		var at := Vector3(top.x,y,top.z)
		track.beam(track,at-tangent*2,at+tangent*2,.5,STEEL)
		track.beam(track,at-tangent*2,at+tangent*2+Vector3.UP*minf(7,top.y-y),.32,STEEL)
		pin(track,at+side*.95,side,.3,.3,Color("41566a"))
	track.beam(track,Vector3(top.x,-4,top.z)-tangent*2,top-tangent*2,.65,STEEL)
	track.beam(track,Vector3(top.x,-4,top.z)+tangent*2,top+tangent*2,.65,STEEL)

func road_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/shaders/cristo_road.gdshader")
	material.set_shader_parameter("asphalt_albedo",preload("res://assets/textures/asphalt_diff.jpg"))
	material.set_shader_parameter("asphalt_normal",preload("res://assets/textures/asphalt_normal.jpg"))
	return material

func landscape(track: RacingTrack,root: Node3D) -> void:
	scenery.landscape(track,root)

func monument_details(_track: RacingTrack,_root: Node3D) -> void:
	pass

func signage(track: RacingTrack,root: Node3D) -> void:
	var start: Vector3 = track.points[12]
	var tangent := (track.points[13]-start).normalized()
	var side := tangent.cross(Vector3.UP).normalized()
	for sign_value: float in [-1.0,1.0]:
		track.beam(root,start+side*9*sign_value,start+side*9*sign_value+Vector3.UP*7,.6,STEEL)
	track.beam(root,start-side*9+Vector3.UP*7,start+side*9+Vector3.UP*7,.8,GOLD)
	var entry_distance: float = track.distances[track.spiral_entry]
	var exit_distance: float = track.distances[track.spiral_exit]
	var return_index: int = track.nearest_index(Vector3(-125,48,245))
	for sign_data: Array in [
		[100.0,"SUBIDA\nCRISTO À FRENTE",Color("368bd6")],
		[entry_distance-100,"ESPIRAL 360°\n100 m",Color("36bc99")],
		[entry_distance-50,"ESPIRAL 360°\n50 m",Color("36bc99")],
		[exit_distance+25,"DESCIDA\nVISTA DA BAÍA",Color("f0a544")],
		[float(track.distances[return_index])-100,"CURVA À DIREITA\n100 m",Color("f0a544")],
		[float(track.distances[return_index])-50,"CURVA À DIREITA\n50 m",Color("f0a544")],
		[track.length_m-150,"PONTE\nLARGADA À FRENTE",Color("368bd6")]]:
		var index: int = track.index_at_distance(sign_data[0])
		var at: Vector3 = track.points[index]
		var forward := (track.points[(index+1)%track.points.size()]-at).normalized()
		var outward := forward.cross(Vector3.UP).normalized()
		var location := at+outward*12+Vector3.UP*3.2
		var panel := RacingGeometry.box(root,Vector3(6,2.5,.2),location,Color("17323e"))
		panel.basis = Basis.looking_at(forward)
		track.beam(root,location-Vector3.UP*3,location-Vector3.UP*1,.16,STEEL)
		_label(root,sign_data[1],location-forward*.14,Basis.looking_at(forward),.012,sign_data[2])
	# Chevron boards on the outside of the closing right-hand curve.
	for distance in range(0,60,10):
		var index: int = track.index_at_distance(track.distances[return_index]-25+distance)
		var at: Vector3 = track.points[index]
		var forward := (track.points[(index+1)%track.points.size()]-at).normalized()
		var outer: Vector3 = -track.road_sides[index]
		var location := at+outer*9.4+Vector3.UP*1.7
		var panel := RacingGeometry.box(root,Vector3(1.8,1.1,.12),location,Color("17323e"))
		panel.basis = Basis.looking_at(forward)
		_label(root,"❯",location-forward*.1,Basis.looking_at(forward),.018,Color("f8ca40"))

func _label(root: Node3D,text: String,at: Vector3,basis: Basis,pixel: float,color: Color = Color.WHITE) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 64
	label.pixel_size = pixel
	label.position = at
	label.basis = basis
	label.modulate = color
	label.outline_size = 5
	root.add_child(label)


