extends SceneTree
var failures:=0
func _initialize(): call_deferred("run")
func check(ok: bool,label: String):
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures+=1
func run():
	if DisplayServer.get_name()=="headless":
		print("RIO_ENVIRONMENT requires a renderer to read back MultiMesh transforms")
		quit(2)
		return
	var session=load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session)
	session.start_session(0,0)
	var scenery=session.track.art.scenery
	var terrain: MeshInstance3D=session.track.find_child("NaturalTerrain",true,false)
	var arrays: Array=terrain.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var winding_ok:=true
	var samples_ok:=true
	for i in range(0,indices.size(),3):
		var a: Vector3=vertices[indices[i]]
		var b: Vector3=vertices[indices[i+1]]
		var c: Vector3=vertices[indices[i+2]]
		# Clockwise front faces point opposite the mathematical cross product.
		if (b-a).cross(c-a).dot(normals[indices[i]])>=0: winding_ok=false
		var at: Vector3=(a+b+c)/3.0
		if absf(scenery.rendered_height(at.x,at.z)-at.y)>.005: samples_ok=false
	check(winding_ok,"todas as faces do terreno orientadas para o céu")
	check(samples_ok,"altura amostrada coincide com o interior dos triângulos renderizados")
	var rooted:=true
	var clear:=true
	var trees:=0
	for group: MultiMeshInstance3D in session.track.find_children("NaturalTreeBranches*","MultiMeshInstance3D",true,false):
		for i in range(group.multimesh.instance_count):
			var pose: Transform3D=group.global_transform*group.multimesh.get_instance_transform(i)
			trees+=1
			var ground_delta: float=pose.origin.y-scenery.rendered_height(pose.origin.x,pose.origin.z)
			if ground_delta>.03 or ground_delta<-.25: rooted=false
			for point: Vector3 in session.track.points:
				if Vector2(point.x-pose.origin.x,point.z-pose.origin.z).length()<19.99: clear=false
	check(rooted and trees>0,"vegetação em contato com o mesmo terreno renderizado")
	check(clear,"vegetação mantém vinte metros de distância horizontal de todos os níveis da pista")
	var water: MeshInstance3D=session.track.find_child("GuanabaraWater",true,false)
	var height_texture: Texture2D=water.material_override.get_shader_parameter("terrain_height")
	var depth_image:=height_texture.get_image()
	var water_ok:=true
	for z in range(depth_image.get_height()):
		for x in range(depth_image.get_width()):
			if absf(depth_image.get_pixel(x,z).r-scenery.height_samples[z*depth_image.get_width()+x])>.001: water_ok=false
	check(water_ok,"profundidade da água deriva da mesma malha do terreno")
	print("RIO_ENVIRONMENT failures=",failures," vegetation=",trees," terrain_triangles=",indices.size()/3)
	quit(1 if failures else 0)
