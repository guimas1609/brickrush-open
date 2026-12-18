@tool
extends RacingTrack

var batches: Dictionary = {}
var road_sides := PackedVector3Array()
var road_banks := PackedFloat32Array()
var distances := PackedFloat32Array()
var spiral_entry := 0
var spiral_exit := 0
var art := preload("res://scripts/cristo_art.gd").new()
const STEEL = Color("253c4c")
const GOLD = Color("a18c58")

func _build_points() -> void:
	segment_grid_ready = false
	# The final approach points toward the monument before turning into the ring.
	var anchors: Array[Vector3] = [Vector3(-230,42,20),Vector3(-230,42,-110),Vector3(-150,64,-210),Vector3(-65,80,-200),Vector3(-5,87,-155),Vector3(8,87,-100),Vector3(72,84,-55)]
	for i in range(33):
		var angle := TAU*float(i)/32.0
		anchors.append(Vector3(85*cos(angle),80+16*float(i)/32.0,85*sin(angle)))
	anchors.append_array([Vector3(85,92,110),Vector3(20,72,240),Vector3(-125,48,245),Vector3(-230,42,150)])
	var curve := Curve3D.new()
	curve.bake_interval = 4.0
	for i in range(anchors.size()):
		var tangent := (anchors[(i+1)%anchors.size()]-anchors[posmod(i-1,anchors.size())])/6.0
		curve.add_point(anchors[i],-tangent,tangent)
	var first_tangent := (anchors[1]-anchors[-1])/6.0
	curve.add_point(anchors[0],-first_tangent,first_tangent)
	points = curve.get_baked_points()
	points.resize(points.size()-1)
	# Ease vertical curvature without changing the horizontal route or crossover.
	for pass_index in range(3):
		var softened := points.duplicate()
		for i in range(points.size()):
			var previous_point := points[posmod(i-1,points.size())]
			var next_point := points[(i+1)%points.size()]
			var before := Vector2(points[i].x-previous_point.x,points[i].z-previous_point.z).length()
			var after := Vector2(next_point.x-points[i].x,next_point.z-points[i].z).length()
			var eased := lerpf(previous_point.y,next_point.y,before/maxf(before+after,.001))
			softened[i].y = lerpf(points[i].y,eased,.35)
		points = softened
	length_m = curve.get_baked_length()
	road_width = 16.0
	_build_road_frames()

func nearest_index(at: Vector3) -> int:
	var best := INF
	var index := 0
	for i in range(points.size()):
		var distance := at.distance_squared_to(points[i])
		if distance<best:
			best = distance
			index = i
	return index

func _build_road_frames() -> void:
	spiral_entry = nearest_index(Vector3(85,80,0))
	spiral_exit = nearest_index(Vector3(85,96,0))
	road_banks.resize(points.size())
	distances.resize(points.size())
	var distance := 0.0
	for i in range(points.size()):
		distances[i] = distance
		distance += points[i].distance_to(points[(i+1)%points.size()])
	for i in range(points.size()):
		var entry_ease := smoothstep(0.0,40.0,distances[i]-distances[spiral_entry])
		var exit_ease := 1.0-smoothstep(0.0,40.0,distances[i]-distances[spiral_exit]+40)
		road_banks[i] = -deg_to_rad(5)*entry_ease*exit_ease
	length_m = distance
	road_sides.resize(points.size())
	for i in range(points.size()):
		var tangent := (points[(i+1)%points.size()]-points[posmod(i-1,points.size())]).normalized()
		var flat_side := tangent.cross(Vector3.UP).normalized()
		var up := flat_side.cross(tangent).normalized()
		road_sides[i] = flat_side*cos(road_banks[i])+up*sin(road_banks[i])

func road_transform(index: int) -> Transform3D:
	index = posmod(index,points.size())
	var tangent := (points[(index+1)%points.size()]-points[posmod(index-1,points.size())]).normalized()
	var up := road_sides[index].cross(tangent).normalized()
	return Transform3D(Basis.looking_at(tangent,up),points[index]+up*.82)

func index_at_distance(distance: float) -> int:
	distance = fposmod(distance,length_m)
	for i in range(distances.size()-1):
		if distances[i+1]>=distance: return i
	return points.size()-1

func sector_name(index: int) -> String:
	if index<spiral_entry: return "SUBIDA · CRISTO À FRENTE"
	if index<=spiral_exit: return "ESPIRAL 360° · CRISTO"
	if index<points.size()-70: return "DESCIDA · VISTA DA BAÍA"
	return "PONTE · RETORNO À LARGADA"

func sector_color(index: int) -> Color:
	if index<spiral_entry: return Color("368bd6")
	if index<=spiral_exit: return Color("36bc99")
	if index<points.size()-70: return Color("f0a544")
	return Color("368bd6")

func support_is_clear(top: Vector3) -> bool:
	# Upper-deck towers must not pass through the lower driving lane.
	for point in points:
		if point.y<top.y-4 and Vector2(point.x-top.x,point.z-top.z).length()<road_width*.5+3:
			return false
	return true

func _quad(tool: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,color: Color,from_m: float = 0.0,to_m: float = 1.0) -> void:
	var normal := (b-a).cross(d-a).normalized()
	var vertices: Array[Vector3] = [a,c,b,a,d,c]
	var uvs: Array[Vector2] = [Vector2(0,from_m),Vector2(1,to_m),Vector2(1,from_m),Vector2(0,from_m),Vector2(0,to_m),Vector2(1,to_m)]
	for i in range(6):
		tool.set_color(color)
		tool.set_normal(normal)
		tool.set_uv(uvs[i])
		tool.add_vertex(vertices[i])

func spawn_transform() -> Transform3D:
	return road_transform(0)

func is_on_circuit(at: Vector3) -> bool:
	for i: int in _candidate_segments(at):
		var closest := Geometry3D.get_closest_point_to_segment(at,points[i],points[(i+1)%points.size()])
		if absf(at.y-closest.y)<4 and Vector2(at.x-closest.x,at.z-closest.z).length()<road_width*.5+.8:
			return true
	return false

func brick(parent: Node3D, at: Vector3, size: Vector3, color: Color, yaw: float = 0.0) -> void:
	var key := str(color)
	if not batches.has(key):
		batches[key] = {"color":color,"transforms":[]}
	batches[key].transforms.append(Transform3D(Basis(Vector3.UP,yaw).scaled_local(size),at))

func beam(parent: Node3D, a: Vector3, b: Vector3, thickness: float, color: Color) -> void:
	var delta := b-a
	var basis := Basis.looking_at(delta.normalized(),Vector3.FORWARD if absf(delta.normalized().dot(Vector3.UP))>.99 else Vector3.UP)
	var key := str(color)
	if not batches.has(key): batches[key] = {"color":color,"transforms":[]}
	batches[key].transforms.append(Transform3D(basis.scaled_local(Vector3(thickness,thickness,delta.length())),(a+b)*.5))

func generate() -> void:
	_build_points()
	batches.clear()
	var previous := get_node_or_null("Generated")
	if previous:
		remove_child(previous)
		previous.queue_free()
	var root := Node3D.new()
	root.name = "Generated"
	add_child(root)
	var road := SurfaceTool.new()
	road.begin(Mesh.PRIMITIVE_TRIANGLES)
	var distance := 0.0
	for i in range(points.size()):
		var j := (i+1)%points.size()
		var a := points[i]
		var b := points[j]
		var tangent := (b-a).normalized()
		var side_a := road_sides[i]
		var side_b := road_sides[j]
		_quad(road,a-side_a*8,a+side_a*8,b+side_b*8,b-side_b*8,sector_color(i),distance,distance+a.distance_to(b))
		distance += a.distance_to(b)
		# Continuous collision on both edges; the upper rail stays below the view.
		for sign_value: float in [-1.0,1.0]:
			var edge_a := a+side_a*8.5*sign_value
			var edge_b := b+side_b*8.5*sign_value
			var body := RacingGeometry.static_box(root,Vector3(.6,1.2,a.distance_to(b)+.4),(edge_a+edge_b)*.5+Vector3.UP*.6,GOLD)
			body.basis = Basis.looking_at(tangent)
			body.get_child(0).hide()
			art.rail(self,edge_a,edge_b,i)
			beam(root,edge_a-Vector3.UP*1.8,edge_b-Vector3.UP*1.8,.65,STEEL)
			if i%3==0:
				beam(root,edge_a-Vector3.UP*1.8,edge_b,.32,STEEL)
				art.pin(self,edge_a+Vector3.UP*.6,side_a*sign_value,.23,.9,Color("41566a"))
		if i%6==0:
			beam(root,a-side_a*9-Vector3.UP*1.5,a+side_a*9-Vector3.UP*1.5,.7,STEEL)
		if i%18==0:
			for sign_value: float in [-1.0,1.0]:
				var top := a+side_a*7*sign_value-Vector3.UP*2
				if not support_is_clear(top): continue
				beam(root,Vector3(top.x,-4,top.z),top,1.8,STEEL)
				art.support(self,top,side_a,tangent)
				art.scenery.bridge_details(self,root,top,side_a,tangent)
	_add_strip(root,road,"Asphalt",preload("res://resources/asphalt.tres"))
	var road_visual := root.get_node("Asphalt").get_child(0) as MeshInstance3D
	road_visual.material_override = art.road_material()
	for k in range(5):
		var index := (12+int(float(k)*points.size()/5.0))%points.size()
		_make_gate(root,k,points[index]+Vector3.UP*2,(points[(index+1)%points.size()]-points[index]).normalized())
	# Start grid on the straight, just before the timing gate.
	for row in range(2):
		for col in range(16):
			brick(root,points[12]+Vector3(col-7.5,.025,row*.8),Vector3(.98,.035,.78),Color.WHITE if (col+row)%2==0 else Color("17222d"))
	art.landscape(self,root)
	_christ(root)
	art.monument_details(self,root)
	art.signage(self,root)
	_flush(root)

func _christ(root: Node3D) -> void:
	preload("res://scripts/cristo_monument.gd").new().build(self,root)

func _flush(root: Node3D) -> void:
	for key in batches:
		var batch: Dictionary = batches[key]
		var node := MultiMeshInstance3D.new()
		var mesh := BoxMesh.new()
		var selected: Mesh = batch.get("mesh",mesh)
		selected = selected.duplicate()
		var material := RacingGeometry.material(batch.color)
		material.roughness = .36
		if key.begins_with("technic"):
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
			material.clearcoat_enabled = true
			material.clearcoat = .22
			material.clearcoat_roughness = .28
		if batch.color==Color("a9b7bc"):
			material.metallic = .35
			material.roughness = .3
		if batch.color==Color("d4d7d4"):
			material.roughness = .48
		selected.surface_set_material(0,material)
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = selected
		multi.instance_count = batch.transforms.size()
		for i in range(multi.instance_count): multi.set_instance_transform(i,batch.transforms[i])
		node.multimesh = multi
		root.add_child(node)









