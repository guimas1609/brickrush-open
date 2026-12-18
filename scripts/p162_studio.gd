extends "res://scripts/p161_studio.gd"

var profile: PrototypeIdentity = preload("res://resources/p162_identity.tres")
var previous_generation := false
var variant_hint: Label

func create_model() -> Node3D:
	var source: Script = preload("res://scripts/p161_model.gd") if previous_generation else profile.model_script
	var result: Node3D = source.new()
	result.identity = (preload("res://resources/p161_identity.tres") if profile.prototype_name == "P16.2" else preload("res://resources/c191_identity.tres")) if previous_generation else profile
	return result

func _ready() -> void:
	super._ready()
	var world: WorldEnvironment = find_children("*", "WorldEnvironment", false, false)[0]
	var sky := Sky.new()
	var panorama := PanoramaSkyMaterial.new()
	panorama.panorama = preload("res://assets/textures/overcast_sky.hdr")
	sky.sky_material = panorama
	world.environment.sky = sky
	world.environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# Neutral studio background retained; the same HDRI lights both generations.
	var canvas := CanvasLayer.new()
	add_child(canvas)
	variant_hint = Label.new()
	variant_hint.position = Vector2(30,55)
	variant_hint.text = "Tab: P16.2 / C19.2  ·  V: comparar versão .1 / .2  ·  1–5: vistas"
	variant_hint.add_theme_color_override("font_color", Color("343844"))
	canvas.add_child(variant_hint)
	set_view(0)
	DisplayServer.window_set_title("P16.2 / C19.2 — Estúdio de design")

func set_view(index: int) -> void:
	super.set_view(index)
	caption.text = model.identity.prototype_name + "  /  ESTUDO 3D — " + views[index]
	var helmet := model.get_node_or_null("ExternalHelmet")
	if helmet:
		helmet.visible = index != 4

func rebuild() -> void:
	remove_child(model)
	model.queue_free()
	model = create_model()
	add_child(model)
	set_view(view_index)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_TAB:
			profile = preload("res://resources/c192_identity.tres") if profile.prototype_name == "P16.2" else preload("res://resources/p162_identity.tres")
			rebuild()
			return
		if event.physical_keycode == KEY_V:
			previous_generation = not previous_generation
			rebuild()
			return
	super._unhandled_input(event)
