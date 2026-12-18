extends SceneTree

const Layout=preload("res://scripts/egypt_layout.gd")

func _initialize() -> void:
	call_deferred("review")

func review() -> void:
	root.size=Vector2i(1280,720)
	var points:=Layout.centerline()
	var errors:=Layout.validate(points)
	if not errors.is_empty():
		push_error("EGYPT_LAYOUT_INVALID: "+" | ".join(errors))
		quit(1)
		return
	_build_world(points)
	for frame in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	print("EGYPT_LAYOUT_VALID points=",points.size()," error=",image.save_png("res://build/egypt/layout_v2_review.png"))
	quit()

func _build_world(points: PackedVector3Array) -> void:
	var world:=Node3D.new(); root.add_child(world)
	var environment:=WorldEnvironment.new(); var settings:=Environment.new()
	settings.background_mode=Environment.BG_COLOR; settings.background_color=Color("b8d9e5")
	settings.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; settings.ambient_light_color=Color.WHITE; settings.ambient_light_energy=.7
	environment.environment=settings; world.add_child(environment)
	var light:=DirectionalLight3D.new(); light.rotation_degrees=Vector3(-58,-32,0); light.light_energy=1.2; world.add_child(light)
	_box(world,Vector3(620,.3,620),Vector3(0,-.2,0),Color("d9af62"))
	_strip(world,points,Layout.ROAD_WIDTH,Color("25313b"),.01)
	_strip(world,points,.48,Color("f5f0dc"),.03)
	for index in Layout.anchors().size():
		var marker:=MeshInstance3D.new(); var mesh:=SphereMesh.new(); mesh.radius=1.8; mesh.height=3.6; marker.mesh=mesh
		marker.position=Layout.anchors()[index]+Vector3.UP*1.8; marker.material_override=_material(Color("33c8e6")); world.add_child(marker)
		var label:=Label3D.new(); label.text=str(index+1); label.font_size=48; label.pixel_size=.18; label.outline_size=6; label.position=marker.position+Vector3.UP*3.0; label.modulate=Color("12313a"); world.add_child(label)
	for monument in Layout.monuments():
		var disk:=MeshInstance3D.new(); var mesh:=CylinderMesh.new(); mesh.top_radius=monument.radius; mesh.bottom_radius=monument.radius; mesh.height=.08; mesh.radial_segments=48; disk.mesh=mesh
		disk.position=Vector3(monument.at.x,.06,monument.at.y); disk.material_override=_material(Color("d84b42")); world.add_child(disk)
		var label:=Label3D.new(); label.text=monument.name; label.font_size=50; label.pixel_size=.16; label.outline_size=7; label.position=disk.position+Vector3.UP*1.5; label.modulate=Color("691d1b"); world.add_child(label)
	var start:=Layout.anchors()[Layout.START_ANCHOR]
	var start_marker:=Label3D.new(); start_marker.text="LARGADA"; start_marker.font_size=62; start_marker.pixel_size=.16; start_marker.outline_size=8; start_marker.position=start+Vector3.UP*2.0; start_marker.modulate=Color("113c47"); world.add_child(start_marker)
	var camera:=Camera3D.new(); camera.projection=Camera3D.PROJECTION_ORTHOGONAL; camera.size=620; camera.position=Vector3(0,460,0); camera.rotation_degrees=Vector3(-90,0,0); world.add_child(camera); camera.make_current()

func _strip(parent: Node3D,points: PackedVector3Array,width: float,color: Color,height: float) -> void:
	var tool:=SurfaceTool.new(); tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size():
		var j:=(i+1)%points.size(); var tangent:=(points[j]-points[posmod(i-1,points.size())]).normalized(); var next_tangent:=(points[(j+1)%points.size()]-points[i]).normalized()
		var side:=tangent.cross(Vector3.UP)*width*.5; var next_side:=next_tangent.cross(Vector3.UP)*width*.5
		for vertex in [points[i]-side,points[j]+next_side,points[i]+side,points[i]-side,points[j]-next_side,points[j]+next_side]:
			tool.set_normal(Vector3.UP); tool.add_vertex(vertex+Vector3.UP*height)
	var visual:=MeshInstance3D.new(); visual.mesh=tool.commit(); visual.material_override=_material(color); parent.add_child(visual)

func _box(parent: Node3D,size: Vector3,position: Vector3,color: Color) -> void:
	var mesh:=BoxMesh.new(); mesh.size=size; var visual:=MeshInstance3D.new(); visual.mesh=mesh; visual.position=position; visual.material_override=_material(color); parent.add_child(visual)

func _material(color: Color) -> StandardMaterial3D:
	var result:=StandardMaterial3D.new(); result.albedo_color=color; result.roughness=.85; return result
