extends Node3D

const GOLD := Color("d4ac58")
const INK := Color("174f59")
const STONE := Color("ba8851")
const IVORY := Color("efdfb8")
var glyph_cache: Dictionary = {}
var rail_tools: Dictionary = {}
var glyph_count := 0
var fan_count := 0
var fan_index := 0
var protected_indices: Array[int] = []
var rail_body: StaticBody3D
var unit_box := BoxMesh.new()

func setup(track: RacingTrack) -> void:
	name = "EgyptHeritage"
	_start_gate(track)
	_course_symbols(track)
	_pyramid_fans(track)
	_flush_rails()
	set_meta("glyph_count",glyph_count)
	set_meta("fan_count",fan_count)

# Original geometric illustrations of Egyptian motifs, rather than font
# characters: every symbol remains legible on the road and at a distance.
func _stroke(t: SurfaceTool, points: Array, width: float = .085) -> void:
	for i in range(points.size()-1):
		var a: Vector2 = points[i]
		var b: Vector2 = points[i+1]
		var side := (b-a).normalized().orthogonal()*width*.5
		_polygon(t,[a+side,b+side,b-side,a-side])

func _polygon(t: SurfaceTool, points: Array) -> void:
	var polygon := PackedVector2Array(points)
	var indices := Geometry2D.triangulate_polygon(polygon)
	for index in indices:
		t.set_normal(Vector3.BACK)
		t.add_vertex(Vector3(polygon[index].x,polygon[index].y,0))

func _ellipse(t: SurfaceTool, center: Vector2, radius: Vector2, width: float = .08) -> void:
	var points: Array = []
	for i in 41:
		var angle := TAU*i/40.0
		points.append(center+Vector2(cos(angle),sin(angle))*radius)
	_stroke(t,points,width)

func _glyph_mesh(kind: String) -> ArrayMesh:
	if glyph_cache.has(kind): return glyph_cache[kind]
	var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		"ankh":
			_ellipse(t,Vector2(0,.42),Vector2(.30,.43),.10)
			_stroke(t,[Vector2(0,.03),Vector2(0,-.88)],.13)
			_stroke(t,[Vector2(-.57,-.15),Vector2(.57,-.15)],.13)
			_stroke(t,[Vector2(-.21,-.88),Vector2(.21,-.88)],.10)
		"eye":
			_stroke(t,[Vector2(-.94,.05),Vector2(-.55,.34),Vector2(0,.43),Vector2(.53,.29),Vector2(.94,.05)],.09)
			_stroke(t,[Vector2(-.94,.05),Vector2(-.5,-.20),Vector2(.04,-.27),Vector2(.56,-.12),Vector2(.94,.05)],.08)
			_ellipse(t,Vector2(0,.065),Vector2(.21,.27),.10)
			_stroke(t,[Vector2(-.55,.50),Vector2(-.04,.64),Vector2(.58,.49),Vector2(.96,.28)],.08)
			_stroke(t,[Vector2(-.32,-.24),Vector2(-.45,-.72),Vector2(-.12,-.55)],.095)
			_stroke(t,[Vector2(.20,-.24),Vector2(.20,-.54),Vector2(.48,-.70),Vector2(.70,-.64),Vector2(.74,-.45),Vector2(.58,-.40)],.075)
		"scarab":
			_ellipse(t,Vector2(0,-.08),Vector2(.28,.44),.10)
			_stroke(t,[Vector2(0,.29),Vector2(0,-.47)],.06)
			_ellipse(t,Vector2(0,.52),Vector2(.17,.17),.08)
			for sign_value: float in [-1.,1.]:
				_stroke(t,[Vector2(sign_value*.24,.18),Vector2(sign_value*1.25,.62),Vector2(sign_value*.98,-.26),Vector2(sign_value*.30,-.22)],.075)
				for i in 5:
					_stroke(t,[Vector2(sign_value*(.35+i*.14),.22+i*.055),Vector2(sign_value*(.42+i*.13),-.13+i*.03)],.055)
				_stroke(t,[Vector2(sign_value*.17,-.44),Vector2(sign_value*.40,-.66)],.07)
		"lotus":
			for sign_value: float in [-1.,1.]:
				_stroke(t,[Vector2(0,-.30),Vector2(sign_value*.66,.04),Vector2(sign_value*.88,.60),Vector2(sign_value*.30,.35),Vector2(0,-.30)],.085)
			_stroke(t,[Vector2(0,-.30),Vector2(-.28,.37),Vector2(0,.83),Vector2(.28,.37),Vector2(0,-.30)],.09)
			_stroke(t,[Vector2(-.75,-.42),Vector2(.75,-.42)],.09)
			_stroke(t,[Vector2(0,-.42),Vector2(0,-.90)],.10)
		"sun":
			_ellipse(t,Vector2.ZERO,Vector2.ONE*.37,.10)
			for i in 12:
				var angle := TAU*i/12.0
				var ray := Vector2(cos(angle),sin(angle))
				_stroke(t,[ray*.57,ray*.85],.075)
	var mesh := t.commit()
	glyph_cache[kind] = mesh
	return mesh

func _glyph(parent: Node3D,kind: String,pose: Transform3D,size: float,color: Color = GOLD,paint: bool = false) -> void:
	var glyph := MeshInstance3D.new()
	glyph.name = "EgyptianSymbol_"+kind
	glyph.mesh = _glyph_mesh(kind)
	glyph.transform = pose.scaled_local(Vector3.ONE*size)
	var material := RacingGeometry.material(color)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if paint: material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glyph.material_override = material
	glyph.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glyph.set_meta("road_paint",paint)
	parent.add_child(glyph)
	glyph_count += 1

func _label(parent: Node3D,value: String,at: Vector3,size: float,color: Color) -> void:
	var label := Label3D.new()
	label.text=value; label.position=at; label.pixel_size=size; label.font_size=64
	label.modulate=color; label.outline_size=0
	label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(label)

func _start_gate(track: RacingTrack) -> void:
	var gate := Node3D.new(); gate.name="EgyptianStartGantry"
	gate.transform=track.road_transform(16); gate.position.y-=.82
	add_child(gate)
	for sign_value: float in [-1.,1.]:
		var x := sign_value*(track.road_width*.5+2.4)
		RacingGeometry.static_box(gate,Vector3(1.65,7.2,1.5),Vector3(x,3.6,0),STONE)
		RacingGeometry.box(gate,Vector3(1.95,.35,1.8),Vector3(x,.20,0),INK)
		RacingGeometry.box(gate,Vector3(1.85,.28,1.7),Vector3(x,5.4,0),GOLD)
		RacingGeometry.box(gate,Vector3(1.92,.30,1.8),Vector3(x,7.2,0),GOLD)
		RacingGeometry.box(gate,Vector3(1.16,4.5,.06),Vector3(x,2.9,.79),INK)
		for i in 3:
			_glyph(gate,["ankh","eye","lotus"][i],Transform3D(Basis.IDENTITY,Vector3(x,1.4+i*1.40,.84)),.56)
	RacingGeometry.box(gate,Vector3(19.5,2.35,1.15),Vector3(0,7.65,0),INK)
	for y: float in [6.44,8.86]: RacingGeometry.box(gate,Vector3(19.9,.16,1.25),Vector3(0,y,0),GOLD)
	_glyph(gate,"scarab",Transform3D(Basis.IDENTITY,Vector3(0,7.52,.65)),.67)
	for x: float in [-7.7,-5.4,5.4,7.7]:
		_glyph(gate,"eye" if absf(x)<6 else "ankh",Transform3D(Basis.IDENTITY,Vector3(x,7.55,.65)),.70)
	# Paint lies above asphalt but has no collision or changes to tire grip.
	for distance in [5,11,17]:
		for x: float in [-3.5,0,3.5]:
			var pose := Transform3D(Basis(Vector3.RIGHT,-PI*.5),Vector3(x,.065,float(distance)))
			_glyph(gate,["ankh","eye","scarab"][distance/6],pose,1.30,GOLD,true)
	for x: float in [-5.25,5.25]:
		RacingGeometry.box(gate,Vector3(.12,.018,20),Vector3(x,.048,11),GOLD).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _course_symbols(track: RacingTrack) -> void:
	var symbols := ["eye","ankh","scarab","lotus","sun"]
	for i in range(72,track.points.size(),55):
		var frame: Transform3D=track.road_transform(i)
		frame.origin.y=.066
		for side: float in [-1.,1.]:
			var pose := frame*Transform3D(Basis(Vector3.RIGHT,-PI*.5),Vector3(side*4.1,0,0))
			_glyph(self,symbols[(i/55)%symbols.size()],pose,1.25,GOLD,true)
		# Small enamel signs sit outside the curb on their own physical posts.
		var side: float=-1.0 if (i/55)%2==0 else 1.0
		var at: Vector3=track.points[i]+track.sides[i]*side*(track.road_width*.5+3.5)
		var sign_node := Node3D.new(); sign_node.name="HieroglyphCurveSign"
		sign_node.transform=Transform3D(frame.basis,at); add_child(sign_node)
		RacingGeometry.static_box(sign_node,Vector3(.13,2.7,.13),Vector3(0,1.35,0),STONE)
		RacingGeometry.box(sign_node,Vector3(1.8,2.1,.15),Vector3(0,2.5,0),INK)
		_glyph(sign_node,symbols[(i/55)%symbols.size()],Transform3D(Basis.IDENTITY,Vector3(0,2.5,.09)),.80)

func _pyramid_fans(track: RacingTrack) -> void:
	fan_index=track.nearest_index(Vector3(-150,0,260))
	var first := fan_index-38
	var last := fan_index+38
	rail_body=StaticBody3D.new(); rail_body.name="PyramidGuardRails"
	rail_body.collision_layer=1; rail_body.collision_mask=2; add_child(rail_body)
	for i in range(first,last):
		protected_indices.append(i)
		for sign_value: float in [-1.,1.]:
			var a: Vector3=track.points[i]+track.sides[i]*sign_value*(track.road_width*.5+1.45)
			var b: Vector3=track.points[i+1]+track.sides[i+1]*sign_value*(track.road_width*.5+1.45)
			var basis := Basis.looking_at((b-a).normalized(),Vector3.UP)
			for height: float in [.48,.94]:
				_rail_piece((a+b)*.5+Vector3.UP*height,Vector3(.15,.24,a.distance_to(b)+.04),basis,Color("849397"),true)
			if i%3==0:
				_rail_piece(a+Vector3.UP*.53,Vector3(.15,1.06,.17),basis,INK,false)
				_rail_piece(a+Vector3.UP*.93,Vector3(.18,.14,.055),basis,GOLD,false)
	for i in range(first+4,last-3,9):
		var toward_pyramid := (Vector3(-157,0,183)-track.points[i]).normalized()
		var sign_value: float=signf(track.sides[i].dot(toward_pyramid))
		var outward: Vector3=track.sides[i]*sign_value
		var at: Vector3=track.points[i]+outward*(track.road_width*.5+5.7)
		# Clear the old decorative props from each occupied audience bay.
		track._reserve_scenery(get_parent(),at,10)
		var landmarks: Node=get_parent().get_node_or_null("DesertTracksideLandmarks")
		if landmarks:
			for landmark: Node3D in landmarks.get_children():
				if landmark.position.distance_to(at)<10: landmark.queue_free()
		var crowd := preload("res://scenes/crowd_grandstand.tscn").instantiate()
		crowd.name="PyramidSpectators_%d" % i
		crowd.position=at; crowd.basis=Basis.looking_at(-outward,Vector3.UP)
		crowd.size_preset="S"; crowd.width_override=12; crowd.standing_only=true
		crowd.roof_enabled=false; crowd.collision_enabled=true; crowd.occupancy=.97
		crowd.primary_color=INK; crowd.secondary_color=GOLD; crowd.crowd_seed=8600+i
		add_child(crowd)
		fan_count+=crowd.spectator_count

func _rail_piece(at: Vector3,size: Vector3,basis: Basis,color: Color,collision: bool) -> void:
	if not rail_tools.has(color):
		var tool := SurfaceTool.new(); tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		rail_tools[color]=tool
	var pose := Transform3D(basis.scaled_local(size),at)
	rail_tools[color].append_from(unit_box,0,pose)
	if collision:
		var shape := BoxShape3D.new(); shape.size=size
		var collider := CollisionShape3D.new(); collider.shape=shape
		collider.transform=Transform3D(basis,at); rail_body.add_child(collider)

func _flush_rails() -> void:
	for color: Color in rail_tools:
		var mesh := MeshInstance3D.new(); mesh.name="MergedPyramidGuardRail"
		mesh.mesh=rail_tools[color].commit(); mesh.material_override=RacingGeometry.material(color)
		add_child(mesh)
