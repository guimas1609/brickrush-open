extends "res://scripts/p164_technic_model.gd"
const Geometry=preload("res://scripts/lego_geometry.gd")
const PITCH:=.16
var lego_piece_count:=0
var lego_stud_count:=0

func _emissive_material(color: Color, energy: float) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.metallic = 0.0
	result.roughness = .28
	result.emission_enabled = true
	result.emission = color
	result.emission_energy_multiplier = energy
	return result

func _round_lamp(parent: Node3D, at: Vector3, color: Color, energy: float, lamp_name: String) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = .026
	mesh.bottom_radius = .026
	mesh.height = .026
	mesh.radial_segments = 16
	var lamp := mesh_node(parent, mesh, _emissive_material(color, energy), at)
	lamp.name = lamp_name
	# A real round LEGO-like lens faces out of the nose or diffuser.
	lamp.rotation.x = PI * .5

func _build_race_lights() -> void:
	var lights := Node3D.new()
	lights.name = "LegoRaceLights"
	exterior.add_child(lights)
	# Nine small red lenses imitate the square F1 rain light at the diffuser.
	for row in range(3):
		for column in range(3):
			_round_lamp(lights, Vector3((column - 1) * .070, .335 + row * .070, 2.455), Color("ff181b"), 7.5, "RearRainLight")
	# Four pale lenses sit under the front nose, separated from the red bodywork.
	for side: float in [-1.0, 1.0]:
		for z_offset: float in [0.0, .105]:
			_round_lamp(lights, Vector3(side * .19, .285, -2.905 + z_offset), Color("cde8ff"), 5.0, "NoseRunningLight")
	var beam := SpotLight3D.new()
	beam.name = "NoseRoadBeam"
	beam.position = Vector3(0, .30, -2.88)
	beam.light_color = Color("cde8ff")
	beam.light_energy = 2.4
	beam.spot_range = 11.0
	beam.spot_angle = 25.0
	beam.shadow_enabled = false
	lights.add_child(beam)

func _ready() -> void:
	super._ready()
	_build_race_lights()
	_build_assembly_details()

func _build_assembly_details() -> void:
	var g := Geometry.new()
	for side: float in [-1.,1.]:
		# Inset cooling slats and removable panel fasteners break up the large
		# brick fields while preserving the established silhouette.
		for i in 6:
			g.brick(Vector3(side*(.73-i*.027),.775-i*.037,.00+i*.14),Vector3(.18,.018,.052),BLACK,Basis(Vector3.UP,side*.22))
		for z: float in [-.39,.13,.63]:
			g.stud(Vector3(side*.94,.48,z),.024,.012,Color("5d6871"),Vector3(side,0,0))
		g.brick(Vector3(side*.49,.337,.48),Vector3(.13,.018,.72),GOLD)
	var details := Node3D.new(); details.name="RefinedLegoPanelDetails"; exterior.add_child(details)
	g.finish(details,"CoolingTilesAndFasteners",self)
	if not identity.prototype_name.begins_with("C19"):
		var badge := Label3D.new(); badge.name="LegoRaceNumber"; badge.text="16"
		badge.font_size=72; badge.pixel_size=.0011; badge.outline_size=0
		badge.position=Vector3(0,.584,-1.55); badge.rotation.x=-PI*.5-.12
		badge.modulate=Color("efe7ce"); badge.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		exterior.add_child(badge)

func _section_at(sections: Array,z: float) -> Array:
	for i in range(sections.size()-1):
		if z<=float(sections[i+1][0]):
			var t:=clampf((z-float(sections[i][0]))/maxf(float(sections[i+1][0])-float(sections[i][0]),.0001),0,1)
			var result: Array=[]
			for k in range(5): result.append(lerpf(float(sections[i][k]),float(sections[i+1][k]),t))
			return result
	return sections.back()
func moulded(parent: Node3D,piece_name: String,sections: Array,color: Color=RED) -> MeshInstance3D:
	var g:=Geometry.new()
	var first: float=sections.front()[0]
	var last: float=sections.back()[0]
	var slices:=maxi(1,ceili((last-first)/PITCH))
	var depth:=maxf((last-first)/slices,.008)
	for slice in range(slices):
		var z: float=first+(slice+.5)*depth
		var s:=_section_at(sections,z)
		var width: float=s[1]
		var low: float=s[2]
		var high: float=s[3]
		var stud_h: float=minf(.010,(high-low)*.25)
		var layers:=maxi(1,ceili((high-low-stud_h)/.096))
		var layer_h: float=maxf((high-low-stud_h)/layers,.004)
		for layer in range(layers):
			var left: float=float(s[4])-width
			var right: float=float(s[4])+width
			var x: float=left
			var n:=0
			while x<right-.003:
				# Mix 1x1 and 1x2 bricks with offset seams instead of a uniform
				# grid of tiny cubes, keeping the original contour at each slice.
				var cell_w:=minf(PITCH*(.5 if layer%2==1 and n==0 else (2.0 if n%3!=0 else 1.0)),right-x)
				var center:=Vector3(x+cell_w*.5,low+(layer+.5)*layer_h,z)
				g.brick(center,Vector3(maxf(cell_w-.003,.003),maxf(layer_h-.003,.003),maxf(depth-.003,.005)),color)
				if layer==layers-1 and cell_w>.052 and depth>.052:
					if cell_w>PITCH*1.6:
						for sign_value: float in [-1.,1.]:
							g.stud(Vector3(center.x+sign_value*PITCH*.5,high-stud_h*.5,z),.027,stud_h,color)
					else:
						g.stud(Vector3(center.x,high-stud_h*.5,z),minf(.027,minf(cell_w,depth)*.23),stud_h,color)
				x+=cell_w; n+=1
	lego_piece_count+=g.brick_count; lego_stud_count+=g.stud_count
	var node:=g.finish(parent,piece_name,self)[0]
	node.set_meta("lego_bodywork",true)
	var finish:=mat(color).duplicate() as StandardMaterial3D
	finish.set_meta("mould_variation",float(abs_panels.size()%3-1)*.012)
	_finish(finish); abs_panels.append(finish); node.material_override=finish
	if color == RED and identity.garage_gradient_enabled:
		var gradient := ShaderMaterial.new(); gradient.shader = preload("res://assets/shaders/garage_gradient.gdshader")
		gradient.set_shader_parameter("front_color", identity.primary); gradient.set_shader_parameter("rear_color", identity.garage_gradient_end)
		node.material_override = gradient
	return node
func loft(parent: Node3D,piece_name: String,sections: Array,color: Color,trough: float=0,foil: bool=false) -> MeshInstance3D:
	if piece_name=="CockpitCoaming": return moulded(parent,piece_name,sections,color)
	return super.loft(parent,piece_name,sections,color,trough,foil)
func halo_height() -> float: return 1.23

func _halo() -> void:
	var halo:=Node3D.new(); halo.name="RaisedHalo"; exterior.add_child(halo)
	var height := halo_height()
	halo.set_meta("halo_height",height)
	var g:=Geometry.new()
	var previous:=Vector3(-.42,height,.58)
	for i in range(1,33):
		var angle: float=-PI/2+PI*i/32.0
		var p:=Vector3(.42*sin(angle),height+.018*cos(angle),.58-1.36*cos(angle))
		var direction: Vector3=p-previous
		g.brick((p+previous)*.5,Vector3(.060,.055,direction.length()*.97),BLACK,Basis.looking_at(direction.normalized()))
		if i%2==0: g.stud((p+previous)*.5+Vector3.UP*.033,.020,.012,RED)
		previous=p
	for side: float in [-1.,1.]:
		var rows := ceili((height-.64)/.08)
		for i in rows:
			g.brick(Vector3(side*.42,.64+(i+.5)*(height-.64)/rows,.58),Vector3(.066,(height-.64)/rows-.003,.074),BLACK)
		g.brick(Vector3(side*.42,.67,.58),Vector3(.11,.09,.15),RED)
		g.stud(Vector3(side*.461,.70,.58),.024,.018,GOLD,Vector3(side,0,0))
	var front_rows := ceili((height+.018-.63)/.08)
	for i in front_rows:
		g.brick(Vector3(0,.63+(i+.5)*(height+.018-.63)/front_rows,-.78),Vector3(.037,(height+.018-.63)/front_rows-.003,.048),BLACK)
	g.finish(halo,"LegoHaloAssembly",self)
func _wheel(side: float,z: float,rear: bool) -> void:
	super._wheel(side,z,rear)
	var rotor: Node3D=get_node(("RearWheel" if rear else "FrontWheel")+("Left" if side<0 else "Right"))
	var core: MeshInstance3D=rotor.get_child(0)
	core.scale=Vector3(1,.94,.94)
	var width:=.44 if rear else .36
	var g:=Geometry.new()
	for row in range(4):
		for i in range(48):
			var angle: float=TAU*(i+(row%2)*.18)/48.0
			var radial:=Vector3(0,cos(angle),sin(angle))
			g.brick(Vector3((row-1.5)*width*.18,0,0)+radial*.414,Vector3(width*.174,.030,.053),identity.garage_tire_color.darkened(.12),Basis(Vector3.RIGHT,angle))
	for face: float in [-1.,1.]:
		for i in range(8):
			var angle: float=TAU*i/8.0
			g.stud(Vector3(face*width*.49,cos(angle)*.15,sin(angle)*.15),.024,.016,Color("303640"),Vector3(face,0,0))
	g.finish(rotor,"LegoRubberTreadAndHubPins",self)
