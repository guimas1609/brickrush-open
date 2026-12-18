extends "res://scripts/technic_f1_model.gd"
var rear_flag: Node3D
var exhaust: Node3D
func _is_l13() -> bool: return identity.prototype_name=="L13"
func _sidepod(side: float) -> void:
	super._sidepod(side)
	var pod: Node3D=exterior.get_node("TechnicSidepodLeft" if side<0 else "TechnicSidepodRight")
	for child in pod.get_children():
		if child is Label3D:
			pod.remove_child(child)
			child.queue_free()
func _ready() -> void:
	super._ready()
	rear_flag=preload("res://scripts/b22_flag.gd").new()
	rear_flag.name="FlexibleRearFlag"
	rear_flag.star_flag=_is_l13()
	rear_flag.position=Vector3(.65,.58,1.90*identity.length_scale)
	add_child(rear_flag)
	box(exterior,Vector3(.65,.57,1.90),Vector3(.16,.10,.18),BLACK)
	for side: float in [-1.0,1.0]:
		label(exterior,"13" if _is_l13() else "B22",Vector3(side*.98,.55,.04),Vector3(0,side*PI/2,0),.0022)
	if _is_l13():
		label(exterior,"13",Vector3(0,.51,-1.97),Vector3(-PI/2-.12,0,0),.0027)
	else:
		for side: float in [-1.0,1.0]:
			var pipe:=CylinderMesh.new()
			pipe.top_radius=.09
			pipe.bottom_radius=.09
			pipe.height=.38
			var tube:=mesh_node(self,pipe,mat(Color("111316"),.35,.55),Vector3(side*.29,.40,2.59))
			tube.name="BlackExhaustLeft" if side<0 else "BlackExhaustRight"
			tube.rotation.x=PI/2
			var rim:=TorusMesh.new()
			rim.inner_radius=.067
			rim.outer_radius=.091
			rim.rings=24
			rim.ring_segments=8
			var tip:=mesh_node(self,rim,mat(Color("313337"),.45,.5),Vector3(side*.29,.40,2.785))
			tip.rotation.x=PI/2
			var bore:=CylinderMesh.new()
			bore.top_radius=.067
			bore.bottom_radius=.067
			bore.height=.005
			var hole:=mesh_node(self,bore,mat(Color("020303")),Vector3(side*.29,.40,2.787))
			hole.rotation.x=PI/2
		exhaust=preload("res://scripts/b22_exhaust.gd").new()
		exhaust.name="TwinExhaustEffects"
		add_child(exhaust)
func _wheel(side: float,z: float,rear: bool) -> void:
	super._wheel(side,z,rear)
	var rotor: Node3D=get_node(("RearWheel" if rear else "FrontWheel")+("Left" if side<0 else "Right"))
	for child in rotor.get_children():
		if child.name!="DetailedRainRubber":
			rotor.remove_child(child)
			child.queue_free()
	var finish:=mat(Color("f6cb24") if _is_l13() else GOLD,0 if _is_l13() else .78,.30)
	for face: float in [-1.0,1.0]:
		var edge: float=(.44 if rear else .36)*.5+.004
		_lathe(rotor,[[edge,.303],[edge+.006,.298],[edge+.006,.279],[edge-.012,.265],[edge-.036,.10],[edge-.024,.06]],face,finish)
		for i in range(10):
			var angle:=TAU*i/10.0
			var a:=Vector3(face*(edge-.005),cos(angle)*.09,sin(angle)*.09)
			var b:=Vector3(face*(edge+.005),cos(angle+.14)*.269,sin(angle+.14)*.269)
			link(rotor,a,b,.018,Color("f6cb24") if _is_l13() else GOLD)
		var nut:=CylinderMesh.new()
		nut.top_radius=.054
		nut.bottom_radius=.054
		nut.height=.025
		nut.radial_segments=6
		var hub:=mesh_node(rotor,nut,mat(BLACK),Vector3(face*(edge+.012),0,0))
		hub.rotation.z=PI/2
func _helmet() -> void:
	super._helmet()
	var helmet: Node3D=get_node("ExternalHelmet")
	var shell: MeshInstance3D=helmet.get_child(0)
	if _is_l13():
		shell.material_override=mat(Color("f3cd22"),0,.28)
		var canvas:=SubViewport.new()
		canvas.name="HelmetNumberArtwork"
		canvas.size=Vector2i(256,160)
		canvas.transparent_bg=true
		canvas.disable_3d=true
		canvas.render_target_update_mode=SubViewport.UPDATE_ONCE
		helmet.add_child(canvas)
		var number:=Label.new()
		number.text="13"
		number.size=Vector2(256,160)
		number.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		number.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		number.add_theme_font_size_override("font_size",128)
		number.add_theme_color_override("font_color",Color("be1024"))
		canvas.add_child(number)
		var decal:=StandardMaterial3D.new()
		decal.albedo_texture=canvas.get_texture()
		decal.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		decal.roughness=.3
		for side: float in [-1.0,1.0]:
			var tool:=SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			for y in range(8):
				for x in range(16):
					for cell: Vector2i in [Vector2i(x,y),Vector2i(x+1,y),Vector2i(x+1,y+1),Vector2i(x,y),Vector2i(x+1,y+1),Vector2i(x,y+1)]:
						var u:=cell.x/16.0
						var v:=cell.y/8.0
						var angle:=side*PI/2+lerpf(-.60,.60,u)
						var height:=lerpf(.117,.018,v)
						var radial:=sqrt(1-pow(height/.16,2))
						tool.set_uv(Vector2(u,v))
						tool.add_vertex(Vector3(sin(angle)*(.145*radial+.0015),height,cos(angle)*(.155*radial+.0015)))
			tool.generate_normals()
			var marking:=mesh_node(helmet,tool.commit(),decal)
			marking.name="CurvedRed13"
	else:
		var paint:=ShaderMaterial.new()
		paint.shader=preload("res://assets/shaders/b22_helmet.gdshader")
		shell.material_override=paint
	var old_stripe:=helmet.get_node_or_null("HelmetRacingStripe")
	if old_stripe:
		helmet.remove_child(old_stripe)
		old_stripe.queue_free()
	for child in helmet.get_children():
		if child is MeshInstance3D and child.mesh is CylinderMesh:
			helmet.remove_child(child)
			child.queue_free()
