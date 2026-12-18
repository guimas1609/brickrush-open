extends RefCounted
# Shared chamfered ABS bricks; static pieces are merged by material.
var surfaces: Dictionary={}
var brick_count:=0
var stud_count:=0
static var brick_mesh: ArrayMesh
static var stud_mesh: CylinderMesh
static func _polygon(tool: SurfaceTool,points: Array,normal: Vector3) -> void:
	var face:=points.duplicate()
	if (face[1]-face[0]).cross(face[2]-face[0]).dot(normal)>0: face.reverse()
	for i in range(1,face.size()-1):
		for point: Vector3 in [face[0],face[i],face[i+1]]:
			tool.set_normal(normal)
			tool.add_vertex(point)
static func unit_brick() -> ArrayMesh:
	if brick_mesh: return brick_mesh
	var t:=SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h:=.5
	var b:=.035
	for axis in range(3):
		var u:=(axis+1)%3
		var v:=(axis+2)%3
		for side: float in [-1.,1.]:
			var points: Array=[]
			for pair: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
				var p:=Vector3.ZERO
				p[axis]=side*h; p[u]=pair.x*(h-b); p[v]=pair.y*(h-b)
				points.append(p)
			var normal:=Vector3.ZERO; normal[axis]=side
			_polygon(t,points,normal)
		for su: float in [-1.,1.]:
			for sv: float in [-1.,1.]:
				var points: Array=[]
				for pair: Vector2 in [Vector2(-1,0),Vector2(1,0),Vector2(1,1),Vector2(-1,1)]:
					var p:=Vector3.ZERO
					p[axis]=pair.x*(h-b); p[u]=su*(h-b*pair.y); p[v]=sv*(h-b*(1-pair.y))
					points.append(p)
				var normal:=Vector3.ZERO; normal[u]=su; normal[v]=sv
				_polygon(t,points,normal.normalized())
	for sx: float in [-1.,1.]:
		for sy: float in [-1.,1.]:
			for sz: float in [-1.,1.]:
				_polygon(t,[Vector3(sx*h,sy*(h-b),sz*(h-b)),Vector3(sx*(h-b),sy*h,sz*(h-b)),Vector3(sx*(h-b),sy*(h-b),sz*h)],Vector3(sx,sy,sz).normalized())
	# Keep all source meshes indexed when merging them with indexed cylinders.
	t.index()
	brick_mesh=t.commit()
	return brick_mesh
func _surface(color: Color) -> SurfaceTool:
	if not surfaces.has(color):
		var t:=SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); surfaces[color]=t
	return surfaces[color]
func brick(at: Vector3,size: Vector3,color: Color,basis: Basis=Basis.IDENTITY) -> void:
	_surface(color).append_from(unit_brick(),0,Transform3D(basis.scaled_local(size),at))
	brick_count+=1
func stud(at: Vector3,radius: float,height: float,color: Color,axis: Vector3=Vector3.UP) -> void:
	if not stud_mesh:
		stud_mesh=CylinderMesh.new(); stud_mesh.top_radius=.5; stud_mesh.bottom_radius=.5; stud_mesh.height=1
		stud_mesh.radial_segments=16; stud_mesh.rings=1
	var rotation:=Basis(Quaternion(Vector3.UP,axis.normalized()))
	_surface(color).append_from(stud_mesh,0,Transform3D(rotation.scaled_local(Vector3(radius*2,height,radius*2)),at))
	stud_count+=1
func finish(parent: Node3D,label: String,model: Node3D) -> Array[MeshInstance3D]:
	var nodes: Array[MeshInstance3D]=[]
	for color: Color in surfaces:
		var node:=MeshInstance3D.new()
		node.name=label
		node.mesh=surfaces[color].commit()
		node.material_override=model.mat(color)
		node.set_meta("lego_bricks",brick_count)
		node.set_meta("lego_studs",stud_count)
		parent.add_child(node,true)
		nodes.append(node)
	return nodes
