extends "res://scripts/prototype_duel.gd"

var refined: bool = true
var asphalt: MeshInstance3D
var baseline_material: ShaderMaterial
var refined_material: ShaderMaterial
var lab_label: Label
var lab_banner: Label

func _ready() -> void:
	super._ready()
	DisplayServer.window_set_title("Laboratório — pista molhada / etapa 1")
	# Reuse the same vehicle/multiplayer selection instead of another game loop.
	var banner := Label.new()
	lab_banner = banner
	banner.text = "LABORATÓRIO · ETAPA 1 — ASFALTO\nReta de largada e entrada da primeira curva · B compara o piso"
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	banner.offset_top = 30
	menu.add_child(banner)

func start_session(player_name: String, two_players: bool = false) -> void:
	if started:
		return
	super.start_session(player_name, two_players)
	for visual: Node in track.get_node("Generated/Asphalt").get_children():
		if visual is MeshInstance3D:
			asphalt = visual
			break
	baseline_material = asphalt.material_override
	refined_material = ShaderMaterial.new()
	refined_material.shader = preload("res://assets/shaders/wet_asphalt_lab.gdshader")
	for parameter: String in ["asphalt_albedo", "asphalt_normal", "wetness"]:
		refined_material.set_shader_parameter(parameter, baseline_material.get_shader_parameter(parameter))
	var canvas := CanvasLayer.new()
	canvas.layer = 5
	add_child(canvas)
	lab_label = Label.new()
	lab_label.position = Vector2(22, 52)
	lab_label.add_theme_font_size_override("font_size", 15)
	lab_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	lab_label.add_theme_constant_override("shadow_offset_x", 1)
	lab_label.add_theme_constant_override("shadow_offset_y", 1)
	canvas.add_child(lab_label)
	set_refined(true)
	DisplayServer.window_set_title("Laboratório — pista molhada / etapa 1")

func set_refined(enabled: bool) -> void:
	refined = enabled
	if is_instance_valid(asphalt):
		asphalt.material_override = refined_material if refined else baseline_material
	if is_instance_valid(lab_label):
		lab_label.text = "B: comparar piso · %s\nTrecho: largada → entrada da primeira curva" % ("NOVO — poças irregulares" if refined else "ANTERIOR — referência")

func _unhandled_key_input(event: InputEvent) -> void:
	if started and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_B:
		set_refined(not refined)
		get_viewport().set_input_as_handled()
