extends RefCounted
# Christ the Redeemer by Parlin Sitorus / MWP, CC BY 4.0.
# Full source, license and modifications: assets/models/cristo/parlin_sitorus/CREDITS.txt.
const SCULPTURE := preload("res://assets/models/cristo/parlin_sitorus/christ_the_redeemer.glb")
var material: ShaderMaterial

func build(track: RacingTrack,root: Node3D)->void:
	material=ShaderMaterial.new()
	material.shader=preload("res://assets/shaders/cristo_panels.gdshader")
	var monument:=Node3D.new()
	monument.name="CristoPanelSculpture"
	root.add_child(monument)
	var source: Node3D=SCULPTURE.instantiate()
	source.name="ParlinSitorusChrist"
	monument.add_child(source)
	var bounds:=AABB()
	var first:=true
	for node: MeshInstance3D in source.find_children("*","MeshInstance3D",true,false):
		var relative: Transform3D=source.global_transform.affine_inverse()*node.global_transform
		var local_bounds: AABB=relative*node.get_aabb()
		bounds=local_bounds if first else bounds.merge(local_bounds)
		first=false
		node.material_override=material
	# The source includes its own pedestal. Place it on the existing foundation.
	var factor: float=56.6/bounds.size.y
	source.scale*=factor
	source.position=Vector3(-bounds.get_center().x*factor,69.9-bounds.position.y*factor,-bounds.get_center().z*factor)
	# Present the face to cars arriving from the negative-Z approach.
	monument.rotation.y=PI
	track.brick(root,Vector3(0,67.5,0),Vector3(42,4.8,42),Color("777e72"))
	_build_night_floodlights(root)

func _build_night_floodlights(root: Node3D) -> void:
	# Fixed warm/cool projectors make the monument readable as an illuminated
	# landmark from the climb and the spiral, only enabled by the night profile.
	for data: Array in [[Vector3(-34,75,-24),Color("ffe1b6"),12.0],[Vector3(34,78,-18),Color("d6e4ff"),10.0],[Vector3(0,77,34),Color("fff0cc"),9.0]]:
		var light := SpotLight3D.new()
		light.name = "CristoFloodlight%02d" % root.find_children("CristoFloodlight*", "Light3D", true, false).size()
		light.position = data[0]
		light.light_color = data[1]
		light.light_energy = data[2]
		light.spot_range = 82.0
		light.spot_angle = 34.0
		light.spot_attenuation = 1.35
		light.shadow_enabled = false
		light.visible = false
		root.add_child(light)
		light.basis = Basis.looking_at(Vector3(0,98,0)-light.position,Vector3.UP)
