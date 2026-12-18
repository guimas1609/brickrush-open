@tool
extends RacingTrack

const Layout = preload("res://scripts/egypt_layout.gd")
const PALM_SCENE = preload("res://palmeira_palha_lp.glb")
const PYRAMID_SCENE = preload("res://piramide-3.glb")
const SPHINX_SCENE = preload("res://the_great_sphinx_of_giza_-_egypt.glb")

# Circuito fechado inspirado no esboço: volta externa veloz e miolo técnico
# contornando as três pirâmides sem transformar os monumentos em obstáculos.
var sides := PackedVector3Array()
var distances := PackedFloat32Array()
const SAND := Color("bd873e")
const STONE := Color("a9793d")
const DARK_STONE := Color("725331")
const START_INDEX := 16

func _ready() -> void:
	# Esta cena já teve um nó Generated salvo pelo @tool. Em execução, sempre
	# recriamos o circuito para não misturar aquela malha provisória à versão
	# atual (inclusive a antiga plateia).
	if Engine.is_editor_hint():
		super._ready()
	else:
		generate()

func _build_points() -> void:
	segment_grid_ready = false
	# A pista jogável usa exatamente a geometria aprovada no wireframe V2.
	# Não há uma segunda lista de pontos que possa divergir do layout validado.
	points = Layout.centerline()
	road_width = Layout.ROAD_WIDTH
	var layout_errors:=Layout.validate(points,road_width)
	assert(layout_errors.is_empty(),"Egypt V2 inválido: "+" | ".join(layout_errors))
	length_m = 0.0
	for i in points.size(): length_m += points[i].distance_to(points[(i+1)%points.size()])
	_build_frames()

func _build_frames() -> void:
	sides.resize(points.size()); distances.resize(points.size())
	var running := 0.0
	for i in points.size():
		distances[i] = running
		running += points[i].distance_to(points[(i+1)%points.size()])
		var tangent := (points[(i+1)%points.size()] - points[posmod(i-1,points.size())]).normalized()
		sides[i] = tangent.cross(Vector3.UP).normalized()

func road_transform(index: int) -> Transform3D:
	index = posmod(index,points.size())
	var forward := (points[(index+1)%points.size()] - points[posmod(index-1,points.size())]).normalized()
	return Transform3D(Basis.looking_at(forward,Vector3.UP),points[index]+Vector3.UP*.82)

func spawn_transform() -> Transform3D: return road_transform(START_INDEX)

func checkpoint_width() -> float:
	return road_width + 16.0

func nearest_index(at: Vector3) -> int:
	var best := INF; var found := 0
	for i in points.size():
		var d := at.distance_squared_to(points[i])
		if d < best: best=d; found=i
	return found

func sector_name(index: int) -> String:
	var fraction := float(index)/float(points.size())
	if fraction < .24: return "SETOR 1  /  DUNAS E ESFINGE"
	if fraction < .60: return "SETOR 2  /  PIRÂMIDES"
	return "SETOR 3  /  VOLTA EXTERNA"

func sector_color(index: int) -> Color:
	return Color("f0c15c") if float(index)/float(points.size()) < .60 else Color("e8893c")

func generate() -> void:
	_build_points()
	var old := get_node_or_null("Generated")
	if old: remove_child(old); old.queue_free()
	var root := Node3D.new(); root.name="Generated"; add_child(root)
	_make_desert(root)
	_make_road(root)
	_sector_three_stone_bridge(root,int(points.size()*.72))
	_add_palms(root)
	_pyramid(root,Vector3(-125,0,-138),84,91)
	_pyramid(root,Vector3(-18,0,66),98,109)
	_pyramid(root,Vector3(-157,0,183),72,79)
	var site: Dictionary=Layout.sphinx_site()
	var toward_road: Vector2=(site.faces-site.at).normalized()
	# The imported statue's face and paws point along local +Z.
	_sphinx(root,Vector3(site.at.x,0,site.at.y),atan2(toward_road.x,toward_road.y))
	_add_race_infrastructure(root)
	var heritage := preload("res://scripts/egypt_heritage.gd").new()
	root.add_child(heritage)
	heritage.setup(self)
	var bridge: Node3D=root.get_node("Sector3StoneBridge")
	for side: float in [-1.,1.]:
		var badge_pose := Transform3D(Basis(Vector3.UP,0 if side>0 else PI),Vector3(0,8.55,side*3.04))
		heritage._glyph(bridge,"scarab",badge_pose,.42,Color("30565a"))
	_clear_sphinx_forecourt(root)
	_make_gates(root)
	set_meta("trackside_ground_y", -0.115)
	preload("res://scripts/trackside_crowd_distribution.gd").populate(self, self, 290.0, [Color("176f7b"), Color("a94731"), Color("315b80"), Color("48765d")])
	if Engine.is_editor_hint(): _set_owners(root,get_tree().edited_scene_root)

func _make_desert(root: Node3D) -> void:
	# Afastado 11,5 cm do asfalto: a separação anterior era pequena demais para
	# a precisão de profundidade em câmera baixa e deixava areia piscar na pista.
	var ground := RacingGeometry.static_box(root,Vector3(720,.45,720),Vector3(0,-.34,0),SAND)
	ground.name="EgyptVisualSand"; ground.set_meta("surface",preload("res://resources/egypt_sand.tres")); ground.set_meta("sand_visual",true)
	# Keep the existing flat contact surface, and render one continuous heightfield.
	(ground.get_child(0) as MeshInstance3D).hide()
	root.add_child(preload("res://scripts/egypt_desert_terrain.gd").build(points, _sand_material(), Layout.monuments()))


func _sector_three_stone_bridge(root: Node3D,index: int) -> void:
	var bridge := preload("res://scripts/egypt_stone_bridge.gd").new()
	root.add_child(bridge)
	var pose := road_transform(index)
	pose.origin.y-=.82
	bridge.setup(pose)

func _add_palms(root: Node3D) -> void:
	# O GLB de palmeira é compartilhado entre instâncias. O espaçamento de dez
	# amostras rende cerca de 75 árvores, mantendo clareza nas curvas.
	var rng:=RandomNumberGenerator.new(); rng.seed=23052
	var grove:=Node3D.new(); grove.name="PalmGroves"; root.add_child(grove)
	var tunnel_index:=int(points.size()*.72)
	var palm_number:=0
	for i in range(8,points.size(),10):
		if abs(i-tunnel_index)<25:
			continue
		var side_sign: float=-1.0 if (i/10)%2==0 else 1.0
		var position:=points[i]+sides[i]*side_sign*(road_width*.5+rng.randf_range(10.0,18.0))
		var safe:=true
		for monument in Layout.monuments():
			if Vector2(position.x,position.z).distance_to(monument.at)<float(monument.radius)+16.0:
				safe=false; break
		if not safe or not _clear_of_other_road_sections(position,i,11.0):
			continue
		var palm:=PALM_SCENE.instantiate() as Node3D
		palm.name="Palm_%03d" % palm_number; palm.position=position; palm.rotation.y=rng.randf_range(-PI,PI)
		var scale:=rng.randf_range(.0125,.0155); palm.scale=Vector3.ONE*scale
		grove.add_child(palm)
		# Keep physics in metres, independent of the GLB's import scale.
		var body := StaticBody3D.new()
		body.name = "PalmCollision_%03d" % palm_number
		body.position = position
		body.collision_layer = 1
		body.collision_mask = 2
		grove.add_child(body)
		var collider := CollisionShape3D.new()
		var trunk := CylinderShape3D.new()
		trunk.radius = .42
		trunk.height = 6.0
		collider.shape = trunk
		collider.position.y = 3.0
		body.add_child(collider)
		palm_number+=1

func _clear_of_other_road_sections(at: Vector3, own_index: int, clearance: float) -> bool:
	for i in points.size():
		if abs(i-own_index)<24 or abs(i-own_index)>points.size()-24:
			continue
		if at.distance_to(points[i])<clearance:
			return false
	return true

func _add_race_infrastructure(root: Node3D) -> void:
	# Four collidable grandstands, with the full footprint outside the road.
	var stands := [
		[Vector3(34,0,-250), 1.0, 34.0],
		[Vector3(214,0,-92), -1.0, 28.0],
		[Vector3(78,0,132), -1.0, 30.0],
		[Vector3(-206,0,41), 1.0, 28.0]
	]
	for stand_id in stands.size():
		var data = stands[stand_id]
		var index := nearest_index(data[0])
		var outward := sides[index] * float(data[1])
		var position := points[index] + outward * (road_width * .5 + 13.0)
		_reserve_scenery(root, position, 31.0)
		_grandstand(root, position, atan2(outward.x, outward.z), float(data[2]), stand_id)
	_add_trackside_landmarks(root)

func _reserve_scenery(root: Node3D, position: Vector3, radius: float) -> void:
	var grove := root.get_node_or_null("PalmGroves")
	if grove:
		for palm in grove.get_children():
			if (palm as Node3D).position.distance_to(position) < radius:
				palm.queue_free()

func _add_trackside_landmarks(root: Node3D) -> void:
	var props := Node3D.new()
	props.name = "DesertTracksideLandmarks"
	root.add_child(props)
	var palette := [Color("d53c2e"), Color("f2bd43"), Color("295269"), Color("efe2bd")]
	for i in range(4, points.size(), 22):
		if abs(i - START_INDEX) < 26 or abs(i - int(points.size() * .72)) < 28:
			continue
		var outward := sides[i] * (-1.0 if (i / 22) % 2 == 0 else 1.0)
		var at := points[i] + outward * (road_width * .5 + 10.5)
		if not _clear_of_other_road_sections(at, i, 10.0):
			continue
		var near_fan_zone := false
		for child in root.get_children():
			if child.name.begins_with("DesertGrandstand_") and at.distance_to(child.position) < child.width_override*.5+12.0:
				near_fan_zone = true
				break
		if near_fan_zone:
			continue
		var landmark := Node3D.new()
		landmark.name = "Landmark_%03d" % i
		landmark.position = at
		landmark.rotation.y = atan2(outward.x, outward.z)
		props.add_child(landmark)
		var color: Color = palette[(i / 22) % palette.size()]
		RacingGeometry.static_box(landmark, Vector3(.18, 4.3, .18), Vector3(-1.35, 2.15, 0), Color("574735"))
		RacingGeometry.static_box(landmark, Vector3(.18, 4.3, .18), Vector3(1.35, 2.15, 0), Color("574735"))
		RacingGeometry.box(landmark, Vector3(3.25, .18, .18), Vector3(0, 4.18, 0), Color("574735"))
		RacingGeometry.box(landmark, Vector3(2.45, 1.05, .10), Vector3(0, 3.56, .13), color)
		RacingGeometry.static_box(landmark, Vector3(.72, .72, .72), Vector3(-2.1, .36, .7), Color("b17a36"))
		RacingGeometry.static_box(landmark, Vector3(.72, .72, .72), Vector3(2.1, .36, .7), Color("9b6131"))

func _make_road(root: Node3D) -> void:
	var road := SurfaceTool.new(); road.begin(Mesh.PRIMITIVE_TRIANGLES)
	var curb := SurfaceTool.new(); curb.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_width := road_width * .5
	for i in points.size():
		var j := (i+1)%points.size(); var a:=points[i]; var b:=points[j]; var sa:=sides[i]; var sb:=sides[j]
		_quad(road,a-sa*half_width,a+sa*half_width,b+sb*half_width,b-sb*half_width,Color.WHITE,distances[i],distances[i]+a.distance_to(b))
		for sign_value: float in [-1.0,1.0]:
			var edge_a:=a+sa*half_width*sign_value; var edge_b:=b+sb*half_width*sign_value
			var curb_a:=edge_a+sa*sign_value*.95; var curb_b:=edge_b+sb*sign_value*.95
			_quad(curb,edge_a+Vector3.UP*.026,curb_a+Vector3.UP*.026,curb_b+Vector3.UP*.026,edge_b+Vector3.UP*.026,Color("d94d3e") if i%2==0 else Color("f3ead7"))
			# O deserto-base já começa no fim da zebra. Uma segunda faixa de areia
			# acompanhando as curvas se sobrepunha em retornos próximos e piscava.
	_add_strip(root,road,"Asphalt",preload("res://resources/asphalt.tres"))
	# Softer aggregate for the desert's low chase camera. Keep other circuits'
	# art direction while sharing the mipmapped source textures.
	var asphalt: MeshInstance3D = root.get_node("Asphalt").get_child(0)
	asphalt.material_override.set_shader_parameter("aggregate_strength", .58)
	asphalt.material_override.set_shader_parameter("asphalt_relief", .12)
	asphalt.material_override.set_shader_parameter("dry_specular", .32)
	_add_strip(root,curb,"Curbs",preload("res://resources/curb.tres"))
	_make_start_finish(root,START_INDEX)

func _make_start_finish(root: Node3D,index: int) -> void:
	var forward:=(points[(index+1)%points.size()]-points[posmod(index-1,points.size())]).normalized()
	var basis:=Basis.looking_at(forward,Vector3.UP)
	for across in range(12):
		for row in range(2):
			var tile:=RacingGeometry.box(root,Vector3(road_width/12.0,.025,.78),points[index]+sides[index]*(float(across)-5.5)*(road_width/12.0)+forward*(float(row)*.78)+Vector3.UP*.035,Color("f2eee2") if (across+row)%2==0 else Color("1b2025"))
			tile.basis=basis

func _make_gates(root: Node3D) -> void:
	for item in [[0,START_INDEX],[1,int(points.size()*.22)],[2,int(points.size()*.46)],[3,int(points.size()*.68)],[4,int(points.size()*.84)]]:
		var i:int=item[1]; _make_gate(root,item[0],points[i]+Vector3.UP*2,(points[(i+1)%points.size()]-points[i]).normalized())

func _pyramid(root: Node3D,at: Vector3,base: float,height: float) -> void:
	var monument:=StaticBody3D.new(); monument.name="Pyramid"; monument.position=at; monument.collision_layer=1; root.add_child(monument)
	# Modelo detalhado fornecido para o projeto. A escala deriva da base segura
	# definida no layout; a colisão continua deliberadamente simples e estável.
	var pyramid:=PYRAMID_SCENE.instantiate() as Node3D
	pyramid.name="PyramidGLB"; pyramid.scale=Vector3.ONE*(base/58.0); monument.add_child(pyramid)
	var collision:=CollisionShape3D.new(); var shape:=BoxShape3D.new(); shape.size=Vector3(base,height,base); collision.shape=shape; collision.position.y=height*.5; monument.add_child(collision)

func _sphinx(root: Node3D,at: Vector3,yaw: float) -> void:
	var statue:=StaticBody3D.new(); statue.name="Sphinx"; statue.position=at; statue.rotation.y=yaw; root.add_child(statue)
	# Modelo GLB fornecido para o projeto. A malha mede aproximadamente 1 m no
	# arquivo; com escala 25 ela se torna um marco legível, assentado no solo.
	var sphinx:=SPHINX_SCENE.instantiate() as Node3D
	# O GLB já contém o deslocamento vertical no nó raiz; elevar novamente pela
	# caixa da malha o deixava no ar.
	sphinx.name="SphinxGLB"; sphinx.scale=Vector3.ONE*25.0
	statue.add_child(sphinx)
	# Match the grounded GLB bounds: 25.77 wide, 21.59 high, 47.48 long.
	var collider:=CollisionShape3D.new(); var shape:=BoxShape3D.new(); shape.size=Vector3(25.8,21.6,47.5); collider.shape=shape; collider.position.y=10.8; statue.add_child(collider)

func _clear_sphinx_forecourt(root: Node3D) -> void:
	var statue: Node3D=root.get_node("Sphinx")
	var landmarks: Node=root.get_node_or_null("DesertTracksideLandmarks")
	if landmarks:
		for landmark: Node3D in landmarks.get_children():
			var local := statue.transform.affine_inverse()*landmark.position
			if absf(local.x)<18 and local.z> -28 and local.z<39:
				landmark.queue_free()
	var heritage: Node=root.get_node_or_null("EgyptHeritage")
	if heritage:
		for sign_node: Node3D in heritage.find_children("HieroglyphCurveSign*","Node3D",false,false):
			var local := statue.transform.affine_inverse()*sign_node.position
			if absf(local.x)<15 and local.z>20 and local.z<40:
				sign_node.queue_free()

func _grandstand(root: Node3D,at: Vector3,yaw: float,width: float,stand_id: int = 0) -> void:
	var stand := preload("res://scenes/crowd_grandstand.tscn").instantiate()
	stand.name="DesertGrandstand_%d" % stand_id
	stand.position=at
	stand.rotation.y=yaw
	stand.width_override=width
	stand.size_preset="L" if stand_id==0 else "M"
	stand.crowd_seed=23052+stand_id*137
	stand.primary_color=[Color("176f7b"),Color("a94731"),Color("315b80"),Color("48765d")][stand_id%4]
	stand.banner_text=""
	stand.fan_zone_enabled=true
	stand.collision_enabled=true
	root.add_child(stand)

func _city_horizon(root: Node3D) -> void:
	var city:=Node3D.new(); city.name="DistantEgyptCity"; root.add_child(city)
	var rng:=RandomNumberGenerator.new(); rng.seed=882
	for i in range(58):
		var angle:=lerpf(-.35,.70,float(i)/57.0); var radius:=rng.randf_range(410,530); var h:=rng.randf_range(9,42)
		var building:=RacingGeometry.box(city,Vector3(rng.randf_range(7,19),h,rng.randf_range(7,19)),Vector3(cos(angle)*radius,h*.5,sin(angle)*radius),Color("b99767"))
		building.material_override=_stone_material(Color("9b7043"))

func _sand_material() -> ShaderMaterial:
	var material:=ShaderMaterial.new()
	material.shader=preload("res://assets/shaders/egypt_sand.gdshader")
	material.set_shader_parameter("sand_texture",preload("res://assets/textures/egypt/sand_ripples_generated_v1.png"))
	material.set_shader_parameter("rock_texture",preload("res://assets/textures/rock/rock_01_diff_1k.jpg"))
	var noise := FastNoiseLite.new(); noise.seed=2894; noise.frequency=.012; noise.fractal_octaves=4
	var texture := NoiseTexture2D.new(); texture.width=512; texture.height=512; texture.seamless=true; texture.noise=noise
	material.set_shader_parameter("terrain_noise",texture)
	return material

func _stone_material(color: Color) -> StandardMaterial3D:
	var material:=RacingGeometry.material(color)
	material.albedo_texture=preload("res://assets/textures/rock/rock_01_diff_1k.jpg")
	material.normal_enabled=true
	material.normal_texture=preload("res://assets/textures/rock/rock_01_nor_gl_1k.jpg")
	material.normal_scale=.75
	material.roughness_texture=preload("res://assets/textures/rock/rock_01_rough_1k.jpg")
	material.roughness=.92
	return material

