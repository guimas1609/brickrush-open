extends Node3D
# A light spring mast and a constrained cloth grid; no force feeds into the car.
const COLS := 16
const ROWS := 6
var car: RacingCar
var cloth: MeshInstance3D
var points := PackedVector3Array()
var velocities := PackedVector3Array()
var rests := PackedVector3Array()
var phase := 0.0
var bend := Vector2.ZERO
var bend_velocity := Vector2.ZERO
var material: StandardMaterial3D
var pole: MeshInstance3D
var previous_velocity := Vector3.ZERO
var star_flag := false

func _ready() -> void:
	var ancestor := get_parent()
	while ancestor:
		if ancestor is RacingCar:
			car = ancestor
			car.repositioned.connect(reset_motion)
			break
		ancestor = ancestor.get_parent()
	var rod := CylinderMesh.new()
	rod.top_radius=.008
	rod.bottom_radius=.012
	rod.height=1.05
	pole=MeshInstance3D.new()
	pole.name="FlexibleMast"
	pole.mesh=rod
	pole.position.y=.525
	var black:=StandardMaterial3D.new()
	black.albedo_color=Color("22292b")
	black.metallic=.4
	pole.material_override=black
	add_child(pole)
	# Render the lettering on the fabric itself so it bends with the cloth.
	var canvas:=SubViewport.new()
	canvas.name="FlagArtwork"
	canvas.size=Vector2i(768,320)
	canvas.disable_3d=true
	canvas.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(canvas)
	var bg:=ColorRect.new()
	bg.size=Vector2(768,320)
	bg.color=Color("ac1727") if star_flag else Color("125b32")
	canvas.add_child(bg)
	var diamond:=Polygon2D.new()
	diamond.polygon=PackedVector2Array([Vector2(384,18),Vector2(720,160),Vector2(384,302),Vector2(48,160)])
	diamond.color=Color("e5bb28")
	canvas.add_child(diamond)
	var disc:=Polygon2D.new()
	var outline:=PackedVector2Array()
	for i in range(64): outline.append(Vector2(384,160)+Vector2(cos(TAU*i/64.0)*173,sin(TAU*i/64.0)*112))
	disc.polygon=outline
	disc.color=Color("15365e")
	canvas.add_child(disc)
	var text_label:=Label.new()
	text_label.name="FlagText"
	text_label.text="bolsonaro22"
	text_label.position=Vector2(24,108)
	text_label.size=Vector2(720,100)
	text_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	text_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	text_label.add_theme_font_size_override("font_size",82)
	text_label.add_theme_color_override("font_color",Color("fff5cf"))
	text_label.add_theme_color_override("font_outline_color",Color("10221b"))
	text_label.add_theme_constant_override("outline_size",9)
	canvas.add_child(text_label)
	if star_flag:
		diamond.hide()
		disc.hide()
		text_label.hide()
		var star:=Polygon2D.new()
		var star_points:=PackedVector2Array()
		for i in range(10):
			var angle: float=-PI/2+TAU*i/10.0
			var radius: float=126.0 if i%2==0 else 52.0
			star_points.append(Vector2(384,160)+Vector2(cos(angle),sin(angle))*radius)
		star.polygon=star_points
		star.color=Color.WHITE
		canvas.add_child(star)
	material=StandardMaterial3D.new()
	material.albedo_texture=canvas.get_texture()
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	material.roughness=.93
	cloth=MeshInstance3D.new()
	cloth.name="SpringCloth"
	cloth.material_override=material
	add_child(cloth)
	for y in range(ROWS+1):
		for x in range(COLS+1):
			var at:=Vector3(x/float(COLS)*.65,1.05-y/float(ROWS)*.29,x/float(COLS)*.15)
			rests.append(at)
			points.append(at)
			velocities.append(Vector3.ZERO)
	_redraw()

func reset_motion() -> void:
	points=rests.duplicate()
	velocities.fill(Vector3.ZERO)
	bend=Vector2.ZERO
	bend_velocity=Vector2.ZERO
	previous_velocity=Vector3.ZERO if not is_instance_valid(car) else car.linear_velocity

func _physics_process(delta: float) -> void:
	var dt:=minf(delta,1.0/30.0)
	phase=fmod(phase+dt,1000.0)
	var speed:=0.0
	var acceleration:=Vector3.ZERO
	if is_instance_valid(car):
		speed=minf(car.linear_velocity.length(),65)
		acceleration=car.global_basis.inverse()*((car.linear_velocity-previous_velocity)/maxf(dt,.001)).limit_length(25)
		previous_velocity=car.linear_velocity
	var target:=Vector2(-acceleration.x*.0016,clampf(speed*.0012+acceleration.z*.001,-.04,.09))
	bend_velocity+=(target-bend)*65*dt-bend_velocity*12*dt
	bend+=bend_velocity*dt
	pole.quaternion=Quaternion(Vector3.UP,Vector3(bend.x,1.05,bend.y).normalized())
	for y in range(ROWS+1):
		for x in range(COLS+1):
			var i:=y*(COLS+1)+x
			var u:=x/float(COLS)
			var pin:=Vector3(bend.x,0,bend.y)
			if x==0:
				points[i]=rests[i]+pin
				velocities[i]=Vector3.ZERO
				continue
			var wave:=sin(phase*(5+speed*.12)-u*8+y*.2)*(.016+speed*.001)*u
			var angle:=atan2(.15,.65)+minf(speed*.012,.78)
			var span:=Vector3(cos(angle),0,sin(angle))*Vector2(.65,.15).length()*u
			var goal:=Vector3(span.x,rests[i].y,span.z)+pin+Vector3(wave,-u*.015,sin(phase*3-u*6)*.012*u)
			velocities[i]+=(goal-points[i])*95*dt-velocities[i]*8*dt
			points[i]+=velocities[i]*dt
	# Keep neighboring fabric points connected even under abrupt acceleration.
	for iteration in range(3):
		for y in range(ROWS+1):
			for x in range(1,COLS+1):
				var i:=y*(COLS+1)+x
				_constrain(i,i-1,x==1)
				if y>0: _constrain(i,i-COLS-1,false)
	_redraw()

func _constrain(a: int,b: int,pinned: bool) -> void:
	var offset:=points[a]-points[b]
	var rest_length:=rests[a].distance_to(rests[b])
	var correction:=offset*(1-rest_length/maxf(offset.length(),.0001))
	points[a]-=correction*(1.0 if pinned else .5)
	if not pinned: points[b]+=correction*.5

func _redraw() -> void:
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in range(ROWS):
		for x in range(COLS):
			for cell: Vector2i in [Vector2i(x,y),Vector2i(x+1,y),Vector2i(x+1,y+1),Vector2i(x,y),Vector2i(x+1,y+1),Vector2i(x,y+1)]:
				tool.set_uv(Vector2(cell.x/float(COLS),cell.y/float(ROWS)))
				tool.add_vertex(points[cell.y*(COLS+1)+cell.x])
	tool.generate_normals()
	cloth.mesh=tool.commit()
