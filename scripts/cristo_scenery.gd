extends RefCounted
var hills: Array[Dictionary] = []
var terrain_material: ShaderMaterial
var panorama_material: ShaderMaterial
var water_material: ShaderMaterial
var noise := FastNoiseLite.new()
var foliage_material: ShaderMaterial
var height_samples:=PackedFloat32Array()
const GRID_SIZE:=256
const GRID_STEP:=6.5
func rendered_height(x: float,z: float) -> float:
	var gx:=clampf((x+832)/GRID_STEP,0,float(GRID_SIZE)-.001)
	var gz:=clampf((z+650)/GRID_STEP,0,float(GRID_SIZE)-.001)
	var ix:=int(gx)
	var iz:=int(gz)
	var u:=gx-ix
	var v:=gz-iz
	var a:=height_samples[iz*(GRID_SIZE+1)+ix]
	var b:=height_samples[iz*(GRID_SIZE+1)+ix+1]
	var c:=height_samples[(iz+1)*(GRID_SIZE+1)+ix]
	var d:=height_samples[(iz+1)*(GRID_SIZE+1)+ix+1]
	return a+(b-a)*u+(c-a)*v if u+v<=1 else d+(c-d)*(1-u)+(b-d)*(1-v)

func _setup() -> void:
	noise.seed = 4163
	noise.frequency = .014
	noise.fractal_octaves = 4
	hills = [
		{"at":Vector2(-12,0),"r":Vector2(105,91),"h":70.0},
		{"at":Vector2(-355,-245),"r":Vector2(188,150),"h":94.0},
		{"at":Vector2(275,-330),"r":Vector2(182,152),"h":105.0},
		{"at":Vector2(-435,185),"r":Vector2(184,145),"h":88.0},
		{"at":Vector2(350,355),"r":Vector2(190,145),"h":86.0}]

func height_at(track: RacingTrack,x: float,z: float) -> float:
	# A curved coastal shelf gives the beach real depth beneath the elevated road.
	var shore := 240.0+55.0*sin(x*.0035)-.00022*x*x+10.0*sin(x*.017)
	var inland := shore-z
	var inland_blend := smoothstep(45.0,170.0,inland)
	var ridges := noise.get_noise_2d(x*.34,z*.34)
	var coastal_ground := 12.0+noise.get_noise_2d(x*.6,z*.6)*5.0+inland_blend*(6.0+ridges*15.0)
	var height := -3.0-45.0*smoothstep(0.0,240.0,-inland)
	if inland>=0:
		height = -3.0+minf(inland,65.0)*.12
		if inland>65: height = lerpf(4.8,coastal_ground,smoothstep(65.0,140.0,inland))
	for hill: Dictionary in hills:
		var warp := Vector2(noise.get_noise_2d(x*.7,z*.7),noise.get_noise_2d(x*.7+243,z*.7-71))*12.0
		var local: Vector2 = (Vector2(x,z)+warp-hill.at)/hill.r
		var r := local.length()
		if r<1:
			# Smooth foothills, with broad asymmetric ridges rather than circular rims.
			height = maxf(height,-7+(float(hill.h)+7)*pow(1-r*r,1.35)+noise.get_noise_2d(x,z)*5.0*(1-r))
	for point: Vector3 in track.points:
		var distance := Vector2(point.x-x,point.z-z).length()
		if distance<32:
			var clearance := lerpf(point.y-7,height,smoothstep(17.0,32.0,distance))
			height = minf(height,clearance)
	return height

func landscape(track: RacingTrack,root: Node3D) -> void:
	_setup()
	var terrain := SurfaceTool.new()
	terrain.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Continuous indexed terrain; all vegetation sits on this same height field.
	var size := GRID_SIZE
	var step := GRID_STEP
	height_samples.clear()
	for iz in range(size+1):
		for ix in range(size+1): height_samples.append(height_at(track,-832+ix*step,-650+iz*step))
	for iz in range(size+1):
		for ix in range(size+1):
			var x := -832+ix*step
			var z := -650+iz*step
			var y := height_samples[iz*(GRID_SIZE+1)+ix]
			var normal := Vector3(height_samples[iz*(GRID_SIZE+1)+maxi(0,ix-1)]-height_samples[iz*(GRID_SIZE+1)+mini(size,ix+1)],2*step,height_samples[maxi(0,iz-1)*(GRID_SIZE+1)+ix]-height_samples[mini(size,iz+1)*(GRID_SIZE+1)+ix]).normalized()
			terrain.set_normal(normal)
			terrain.set_uv(Vector2(x,z)*.035)
			terrain.add_vertex(Vector3(x,y,z))
	for iz in range(size):
		for ix in range(size):
			var a := iz*(size+1)+ix
			# Godot uses clockwise front faces; keep the visible side facing the sky.
			for vertex: int in [a,a+1,a+size+1,a+1,a+size+2,a+size+1]: terrain.add_index(vertex)
	var land := MeshInstance3D.new()
	land.name = "NaturalTerrain"
	land.mesh = terrain.commit()
	terrain_material = ShaderMaterial.new()
	terrain_material.shader = preload("res://assets/shaders/rio_terrain.gdshader")
	terrain_material.set_shader_parameter("rock_texture",preload("res://assets/textures/rock/rock_01_diff_1k.jpg"))
	terrain_material.set_shader_parameter("rock_normal",preload("res://assets/textures/rock/rock_01_nor_gl_1k.jpg"))
	terrain_material.set_shader_parameter("rock_roughness",preload("res://assets/textures/rock/rock_01_rough_1k.jpg"))
	land.material_override = terrain_material
	root.add_child(land)
	var ocean := MeshInstance3D.new()
	ocean.name = "GuanabaraWater"
	var plane := PlaneMesh.new()
	plane.size = Vector2(9000,9000)
	ocean.mesh = plane
	ocean.position.y = -3
	water_material = ShaderMaterial.new()
	water_material.shader = preload("res://assets/shaders/cristo_water.gdshader")
	# The water reads the rendered terrain, so the shallows follow every headland.
	var depth_image := Image.create_from_data(GRID_SIZE+1,GRID_SIZE+1,false,Image.FORMAT_RF,height_samples.to_byte_array())
	water_material.set_shader_parameter("terrain_height",ImageTexture.create_from_image(depth_image))
	water_material.set_shader_parameter("terrain_grid_size",float(GRID_SIZE))
	ocean.material_override = water_material
	root.add_child(ocean)
	_forest(track,root)
	_panorama(root)

func _forest(track: RacingTrack,root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 54163
	var chunks := {}
	var road_columns := {}
	for point: Vector3 in track.points:
		var cell := Vector2i(floori(point.x/32),floori(point.z/32))
		if not road_columns.has(cell): road_columns[cell]=[]
		road_columns[cell].append(Vector2(point.x,point.z))
	for i in range(19000):
		var x := rng.randf_range(-660,600)
		var z := rng.randf_range(-490,450)
		var y := rendered_height(x,z)
		if y<9.0: continue
		# Correlated density produces groves and clearings instead of evenly scattered trees.
		var density := smoothstep(-.55,.45,noise.get_noise_2d(x*.38+700,z*.38))
		if rng.randf()>.28+density*.70: continue
		var slope := Vector2(rendered_height(x+3,z)-rendered_height(x-3,z),rendered_height(x,z+3)-rendered_height(x,z-3)).length()/6.0
		if slope>1.7: continue
		var tree_cell := Vector2i(floori(x/32),floori(z/32))
		var clear := true
		for dx in range(-1,2):
			for dz in range(-1,2):
				for point: Vector2 in road_columns.get(tree_cell+Vector2i(dx,dz),[]):
					if point.distance_squared_to(Vector2(x,z))<400: clear=false
		if not clear or Vector2(x,z).length()<29: continue
		var understory := rng.randf()<.18
		var scale_value := rng.randf_range(.40,.85) if understory else rng.randf_range(1.9,3.8)
		var key := Vector2i(floori(x/55),floori(z/55))
		if not chunks.has(key): chunks[key] = {"poses":[],"colors":[]}
		var proportions := Vector3(rng.randf_range(.85,1.24),rng.randf_range(.80,1.12),rng.randf_range(.85,1.24))
		chunks[key].poses.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled_local(proportions*scale_value),Vector3(x,y-.12,z)))
		var tint := rng.randf()
		chunks[key].colors.append(Color(.78+tint*.22,.86+tint*.14,.70+tint*.20))
	var billboard := QuadMesh.new()
	billboard.size = Vector2(4.7,4.7)
	foliage_material = ShaderMaterial.new()
	foliage_material.shader = preload("res://assets/shaders/rio_foliage.gdshader")
	foliage_material.set_shader_parameter("foliage",preload("res://assets/textures/rio/atlantic_tree.png"))
	var branches := _colored_tree(preload("res://assets/models/tree_low.res"))
	var canopy := _colored_tree(preload("res://assets/models/tree_canopy_lod.res"))
	for key: Vector2i in chunks:
		var positions: Array = chunks[key].poses
		var colors: Array = chunks[key].colors
		var center := Vector3(key.x*55+27.5,35,key.y*55+27.5)
		_tree_batch(root,positions,colors,center,branches,"NaturalTreeBranches",0,125,true)
		_tree_batch(root,positions,colors,center,canopy,"AtlanticNearLeaves",0,65,true)
		var far := _tree_batch(root,positions,colors,center,billboard,"AtlanticCanopy",45,1500,false,true)
		far.material_override=foliage_material

func _colored_tree(source: ArrayMesh) -> ArrayMesh:
	var mesh := source.duplicate() as ArrayMesh
	for surface in range(mesh.get_surface_count()):
		var material := mesh.surface_get_material(surface).duplicate() as StandardMaterial3D
		material.vertex_color_use_as_albedo=true
		mesh.surface_set_material(surface,material)
	return mesh

func _tree_batch(root: Node3D,positions: Array,colors: Array,center: Vector3,mesh: Mesh,label: String,begin: float,end: float,shadows: bool,billboard: bool=false) -> MultiMeshInstance3D:
	var group := MultiMeshInstance3D.new()
	group.name=label
	group.position=center
	var multi := MultiMesh.new()
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.use_colors=true
	multi.mesh=mesh
	multi.instance_count=positions.size()
	for i in range(positions.size()):
		var pose: Transform3D=positions[i]
		if billboard: pose.origin.y+=2.30*pose.basis.get_scale().y
		pose.origin-=center
		multi.set_instance_transform(i,pose)
		multi.set_instance_color(i,colors[i])
	group.multimesh=multi
	group.visibility_range_begin=begin
	group.visibility_range_begin_margin=10 if begin>0 else 0
	group.visibility_range_end=end
	group.visibility_range_end_margin=12
	group.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(group,true)
	return group

func _panorama(root: Node3D) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(64):
		var u0 := float(i)/64
		var u1 := float(i+1)/64
		var a0 := lerpf(-1.75,1.75,u0)
		var a1 := lerpf(-1.75,1.75,u1)
		var a := Vector3(sin(a0)*1500,-215,cos(a0)*1500)
		var b := Vector3(sin(a1)*1500,-215,cos(a1)*1500)
		var c := b+Vector3.UP*900
		var d := a+Vector3.UP*900
		for item: Array in [[a,Vector2(u0,1)],[b,Vector2(u1,1)],[c,Vector2(u1,0)],[a,Vector2(u0,1)],[c,Vector2(u1,0)],[d,Vector2(u0,0)]]:
			tool.set_uv(item[1])
			tool.add_vertex(item[0])
	var node := MeshInstance3D.new()
	node.name = "RioDistantPanorama"
	node.mesh = tool.commit()
	panorama_material = ShaderMaterial.new()
	panorama_material.shader = preload("res://assets/shaders/rio_panorama.gdshader")
	panorama_material.set_shader_parameter("panorama",preload("res://assets/textures/rio/rio_panorama.png"))
	node.material_override = panorama_material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)

func set_wetness(wetness: float) -> void:
	for material: ShaderMaterial in [terrain_material,panorama_material,water_material,foliage_material]:
		if material: material.set_shader_parameter("wetness",wetness)

func set_night_mode(enabled: bool) -> void:
	if panorama_material:
		panorama_material.set_shader_parameter("panorama",preload("res://assets/textures/weather/rio_night_sky.png") if enabled else preload("res://assets/textures/rio/rio_panorama.png"))
		panorama_material.set_shader_parameter("night",enabled)
	if water_material:
		water_material.set_shader_parameter("night",enabled)

func bridge_details(track: RacingTrack,root: Node3D,top: Vector3,side: Vector3,tangent: Vector3) -> void:
	var base := Vector3(top.x,-2,top.z)
	track.brick(root,base,Vector3(9,1.8,9),Color("77817b"))
	track.beam(root,top-side*1.4,top+side*1.4,.8,Color("626e73"))
	for sign_value: float in [-1.0,1.0]:
		track.art.pin(track,top+side*sign_value,side*sign_value,.48,.3,Color("a9b7bc"))



