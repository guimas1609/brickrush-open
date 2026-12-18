extends RefCounted

var environment: Environment
var original_texture: Texture
var original_saturation: float
var original_enabled: bool
var texture: GradientTexture1D

func configure(session: Node3D) -> void:
	environment = session.find_children("*", "WorldEnvironment", false, false)[0].environment
	original_texture = environment.adjustment_color_correction
	original_saturation = environment.adjustment_saturation
	original_enabled = environment.adjustment_enabled
	var gradient := Gradient.new()
	# Neutral blacks; a small amber lift in midtones, restrained white highlights.
	gradient.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	gradient.colors = PackedColorArray([Color.BLACK, Color(0.265,0.254,0.243), Color(0.525,0.505,0.48), Color(0.77,0.754,0.724), Color(1.0,0.995,0.975)])
	texture = GradientTexture1D.new()
	texture.width = 256
	texture.gradient = gradient

func apply(enabled: bool) -> void:
	environment.adjustment_enabled = true if enabled else original_enabled
	environment.adjustment_color_correction = texture if enabled else original_texture
	environment.adjustment_saturation = original_saturation * 1.07 if enabled else original_saturation
