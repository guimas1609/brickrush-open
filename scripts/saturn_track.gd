extends RacingTrack

const POINTS := 420
const START := 8

func _ready() -> void:
	generate()

func _build_points() -> void:
	segment_grid_ready = false
	points.clear(); length_m = 0.0; road_width = 16.0
	for i in POINTS:
		var a := TAU * float(i) / POINTS
		var radius := 650.0 + 55.0 * sin(3.0*a)
		var t := float(i) / POINTS
		var climb := smoothstep(0.27, 0.49, t)
		var descent := 1.0 - smoothstep(0.67, 0.90, t)
		var height := 65.0 * climb * descent
		points.append(Vector3(radius * cos(a), height, radius * sin(a)))
	for i in points.size(): length_m += points[i].distance_to(points[(i+1)%points.size()])

func road_transform(index: int) -> Transform3D:
	index = posmod(index, points.size())
	var forward := (points[(index+1)%points.size()] - points[posmod(index-1,points.size())]).normalized()
	return Transform3D(Basis.looking_at(forward,Vector3.UP),points[index]+Vector3.UP*.82)

func spawn_transform() -> Transform3D:
	return road_transform(START)

func nearest_index(at: Vector3) -> int:
	var nearest := 0; var best := INF
	for i in points.size():
		var d := points[i].distance_squared_to(at)
		if d < best: best=d; nearest=i
	return nearest

func generate() -> void:
	_build_points()
	var old := get_node_or_null("Generated")
	if old: old.queue_free()
	var root := Node3D.new(); root.name="Generated"; add_child(root)
	var road := SurfaceTool.new(); road.begin(Mesh.PRIMITIVE_TRIANGLES)
	var border := SurfaceTool.new(); border.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size():
		var j := (i+1)%points.size()
		var t1 := (points[j]-points[posmod(i-1,points.size())]).normalized()
		var t2 := (points[(j+1)%points.size()]-points[i]).normalized()
		var s1 := t1.cross(Vector3.UP).normalized(); var s2 := t2.cross(Vector3.UP).normalized()
		_quad(road,points[i]-s1*8,points[i]+s1*8,points[j]+s2*8,points[j]-s2*8,Color.WHITE,float(i),float(i+1))
		for side in [-1.0,1.0]:
			var a: Vector3=points[i]+s1*side*8.0; var b: Vector3=points[j]+s2*side*8.0
			_quad(border,a+Vector3.UP*.03,a+s1*side*.5+Vector3.UP*.03,b+s2*side*.5+Vector3.UP*.03,b+Vector3.UP*.03,Color.WHITE)
			var wall := RacingGeometry.static_box(root,Vector3(.35,.8,a.distance_to(b)+.4),(a+b)*.5+(s1+s2).normalized()*side*.7+Vector3.UP*.35,Color("365b70"))
			wall.basis=Basis.looking_at((b-a).normalized(),Vector3.UP)
			if i % 5 == 0:
				var beacon := RacingGeometry.box(root,Vector3(.22,.18,.85),Vector3.ZERO,Color("48cbe8")); beacon.global_position=(a+b)*.5+(s1+s2).normalized()*side*.70+Vector3.UP*.85; beacon.basis=wall.basis
				var glow := beacon.material_override as StandardMaterial3D; glow.emission_enabled=true; glow.emission=Color("0985ac"); glow.emission_energy_multiplier=1.4
	_add_strip(root,road,"Asphalt",preload("res://resources/asphalt.tres"))
	var road_mesh := root.get_node("Asphalt").get_child(0) as MeshInstance3D
	var metal := ShaderMaterial.new(); metal.shader=preload("res://assets/shaders/saturn_road.gdshader"); road_mesh.material_override=metal
	_add_strip(root,border,"Curbs",preload("res://resources/curb.tres"))
	var edge := root.get_node("Curbs").get_child(0) as MeshInstance3D
	var edge_mat := StandardMaterial3D.new(); edge_mat.albedo_color=Color("68d7ee"); edge_mat.emission_enabled=true; edge_mat.emission=Color("0e668b"); edge.material_override=edge_mat
	for gate in range(5):
		var index := posmod(START + int(float(gate)*points.size()/5.0),points.size())
		var direction := (points[(index+1)%points.size()]-points[index]).normalized()
		_make_gate(root,gate,points[index]+Vector3.UP*2.0,direction)
	var start := road_transform(START)
	for x in range(12):
		for z in range(2):
			var tile := RacingGeometry.box(root,Vector3(1.30,.03,.7),Vector3.ZERO,Color.WHITE if (x+z)%2==0 else Color("1b2733"))
			tile.global_transform = start * Transform3D(Basis.IDENTITY,Vector3((x-5.5)*1.30,-.78,z*.7))

	# The start gantry is part of the station, separate from timing and collision.
	var gantry := Node3D.new(); gantry.name="SaturnStartGantry"; root.add_child(gantry); gantry.global_transform=start
	for side in [-1.0, 1.0]:
		RacingGeometry.box(gantry,Vector3(.8,7.0,1.0),Vector3(side*9.1,2.7,0),Color("354955"))
		var strip := RacingGeometry.box(gantry,Vector3(.13,5.4,.12),Vector3(side*8.65,2.7,.55),Color("73dbf2"))
		var light := strip.material_override as StandardMaterial3D; light.emission_enabled=true; light.emission=Color("0f9abd"); light.emission_energy_multiplier=1.2
	RacingGeometry.box(gantry,Vector3(19.0,.8,1.1),Vector3(0,6.5,0),Color("263844"))

	# Station frames mark major sectors and add depth without obstructing the road.
	for section in [55, 150, 260, 350]:
		var frame := Node3D.new(); frame.name="OrbitalFrame_%d" % section; root.add_child(frame); frame.global_transform=road_transform(section)
		for side in [-1.0, 1.0]:
			RacingGeometry.box(frame,Vector3(.55,5.2,.65),Vector3(side*8.95,1.85,0),Color("344a59"))
			var lamp := RacingGeometry.box(frame,Vector3(.16,3.5,.12),Vector3(side*8.6,2.0,.36),Color("80dcf1"))
			var mat := lamp.material_override as StandardMaterial3D; mat.emission_enabled=true; mat.emission=Color("147f9c"); mat.emission_energy_multiplier=1.1
		RacingGeometry.box(frame,Vector3(18.0,.38,.65),Vector3(0,4.6,0),Color("344a59"))
	_build_orbital_set(root, start)
	_build_wayfinding(root)
	set_meta("trackside_cantilever", true)
	preload("res://scripts/trackside_crowd_distribution.gd").populate(self, self, 270.0, [Color("83c5d4"), Color("d89d5b"), Color("e8dfc9")])

func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, from_m: float = 0.0, to_m: float = 1.0) -> void:
	var vertices: Array[Vector3] = [a,c,b,a,d,c]
	var uvs: Array[Vector2] = [Vector2(0,from_m),Vector2(1,to_m),Vector2(1,from_m),Vector2(0,from_m),Vector2(0,to_m),Vector2(1,to_m)]
	var normal := (c-a).cross(b-a).normalized()
	if normal.y < 0.0: normal = -normal
	for i in range(6):
		tool.set_color(color); tool.set_normal(normal); tool.set_uv(uvs[i]); tool.add_vertex(vertices[i])

func _build_orbital_set(root: Node3D, start: Transform3D) -> void:
	# Transparent upper safety panels have no collision; the existing solid rail remains.
	var mesh := BoxMesh.new(); mesh.size=Vector3(.06,1.35,1.0)
	var glass := StandardMaterial3D.new(); glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; glass.albedo_color=Color(.26,.68,.79,.10); glass.roughness=.15; glass.metallic=.15; glass.cull_mode=BaseMaterial3D.CULL_DISABLED; mesh.material=glass
	var transforms: Array[Transform3D]=[]
	for i in range(0,points.size(),2):
		var j := (i+2)%points.size(); var a: Transform3D=road_transform(i); var b: Transform3D=road_transform(j)
		for side in [-1.0,1.0]:
			var p1: Vector3=points[i]+a.basis.x*side*8.75; var p2: Vector3=points[j]+b.basis.x*side*8.75
			var panel_basis := Basis.looking_at((p2-p1).normalized(),Vector3.UP) * Basis.from_scale(Vector3(1,1,p1.distance_to(p2)))
			transforms.append(Transform3D(panel_basis,(p1+p2)*.5+Vector3.UP*1.30))
	var panels := MultiMesh.new(); panels.transform_format=MultiMesh.TRANSFORM_3D; panels.mesh=mesh; panels.instance_count=transforms.size()
	for i in transforms.size(): panels.set_instance_transform(i,transforms[i])
	var windows := MultiMeshInstance3D.new(); windows.name="SafetyGlass"; windows.multimesh=panels; windows.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(windows)
	# A pit station sits outside the rails at the starting line.
	var station := Node3D.new(); station.name="OrbitalPitStation"; root.add_child(station); station.global_transform=start
	for side in [-1.0,1.0]:
		RacingGeometry.box(station,Vector3(6.0,.65,30.0),Vector3(side*12.8,-1.55,2.0),Color("263d4e"))
		RacingGeometry.box(station,Vector3(2.6,4.0,6.0),Vector3(side*14.4,.65,-4.0),Color("3b5869"))
		RacingGeometry.box(station,Vector3(.10,1.0,4.4),Vector3(side*13.04,1.0,-4.0),Color("86ccda"))
		for i in range(4):
			var lamp := RacingGeometry.box(station,Vector3(.4,.2,.7),Vector3(side*10.9,-.95,-8.0+i*5.0),Color("7bd9e9"))
			var mat := lamp.material_override as StandardMaterial3D; mat.emission_enabled=true; mat.emission=Color("0e8aaa"); mat.emission_energy_multiplier=.8
	# An airy arch tunnel marks a sector; all beams stand outside the drivable lane.
	for index in range(205,220,2):
		var tunnel := Node3D.new(); tunnel.name="RingTransitArch_%d" % index; root.add_child(tunnel); tunnel.global_transform=road_transform(index)
		for side in [-1.0,1.0]:
			RacingGeometry.box(tunnel,Vector3(.4,5.2,.42),Vector3(side*9.1,1.8,0),Color("526d7c"))
			var lamp := RacingGeometry.box(tunnel,Vector3(.12,3.8,.10),Vector3(side*8.86,1.9,.25),Color("9ee8f3"))
			var mat := lamp.material_override as StandardMaterial3D; mat.emission_enabled=true; mat.emission=Color("138aa9"); mat.emission_energy_multiplier=.8
		RacingGeometry.box(tunnel,Vector3(18.5,.38,.42),Vector3(0,4.35,0),Color("526d7c"))
		var top := RacingGeometry.box(tunnel,Vector3(8.0,.08,.14),Vector3(0,4.13,.24),Color("8fdaee"))
		var top_mat := top.material_override as StandardMaterial3D; top_mat.emission_enabled=true; top_mat.emission=Color("138aa9"); top_mat.emission_energy_multiplier=.8

func _build_wayfinding(root: Node3D) -> void:
	# Visual navigation pylons stand beyond the safety rail and have no collision.
	var mast_mesh := BoxMesh.new(); mast_mesh.size = Vector3(.22, 2.0, .22)
	var mast_mat := StandardMaterial3D.new(); mast_mat.albedo_color = Color("425766"); mast_mat.metallic = .35; mast_mat.roughness = .65; mast_mesh.material = mast_mat
	var lamp_mesh := BoxMesh.new(); lamp_mesh.size = Vector3(.38, .28, .38)
	var lamp_mat := StandardMaterial3D.new(); lamp_mat.albedo_color = Color("8deaff"); lamp_mat.emission_enabled = true; lamp_mat.emission = Color("23b9e9"); lamp_mat.emission_energy_multiplier = 1.5; lamp_mesh.material = lamp_mat
	var mast := MultiMesh.new(); mast.transform_format = MultiMesh.TRANSFORM_3D; mast.mesh = mast_mesh
	var lamps := MultiMesh.new(); lamps.transform_format = MultiMesh.TRANSFORM_3D; lamps.mesh = lamp_mesh
	var count := ceili(float(points.size()) / 8.0) * 2; mast.instance_count = count; lamps.instance_count = count
	var n := 0
	for index in range(0, points.size(), 8):
		var pose := road_transform(index)
		for side in [-1.0, 1.0]:
			var base: Vector3 = points[index] + pose.basis.x * side * 9.5
			mast.set_instance_transform(n, Transform3D(pose.basis, base + Vector3.UP * 1.0))
			lamps.set_instance_transform(n, Transform3D(pose.basis, base + Vector3.UP * 2.05)); n += 1
	var pylons := MultiMeshInstance3D.new(); pylons.name = "NavigationPylons"; pylons.multimesh = mast; pylons.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(pylons)
	var lights := MultiMeshInstance3D.new(); lights.name = "NavigationLights"; lights.multimesh = lamps; lights.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(lights)
