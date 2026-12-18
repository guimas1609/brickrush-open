extends Node3D

var identity: PrototypeIdentity
var flames: Array[MeshInstance3D] = []
var elapsed := 0.0

func _ready() -> void:
	if not identity: return
	if identity.garage_fire:
		for side in [-1.0, 1.0]:
			for z in [-1.5, -.5, .5, 1.5]:
				var flame := MeshInstance3D.new()
				var mesh := CylinderMesh.new(); mesh.top_radius=0.0; mesh.bottom_radius=.18; mesh.height=.7; flame.mesh=mesh
				var material := StandardMaterial3D.new(); material.albedo_color=Color("ff661d"); material.emission_enabled=true; material.emission=Color("ff4c0a"); material.emission_energy_multiplier=1.5; flame.material_override=material
				flame.position=Vector3(side * 1.05, .4, z); flame.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(flame); flames.append(flame)
				var core := MeshInstance3D.new(); var core_mesh := CylinderMesh.new(); core_mesh.top_radius=0.0; core_mesh.bottom_radius=.10; core_mesh.height=.42; core.mesh=core_mesh
				var core_mat := StandardMaterial3D.new(); core_mat.albedo_color=Color("ffd347"); core_mat.emission_enabled=true; core_mat.emission=Color("ffad25"); core_mat.emission_energy_multiplier=1.4; core.material_override=core_mat; core.position=Vector3(0,-.13,.08); core.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; flame.add_child(core)
	set_process(not flames.is_empty())

func _process(delta: float) -> void:
	elapsed += delta
	for i in flames.size(): flames[i].scale.y = .7 + .3 * sin(elapsed * 12.0 + i * 2.1)
