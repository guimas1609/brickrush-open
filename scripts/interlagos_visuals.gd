extends RefCounted

static func apply(session: Node, quality: int) -> void:
	RenderingServer.directional_shadow_atlas_set_size(4096 if quality >= 2 else 2048, false)
	var filter := RenderingServer.SHADOW_QUALITY_SOFT_HIGH if quality >= 2 else (RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM if quality == 1 else RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	RenderingServer.directional_soft_shadow_filter_set_quality(filter)
	for light: DirectionalLight3D in session.find_children("*", "DirectionalLight3D", false, false):
		light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		light.directional_shadow_max_distance = 100.0
		light.directional_shadow_split_1 = 0.15
		light.directional_shadow_split_2 = 0.28
		light.directional_shadow_split_3 = 0.52
		light.directional_shadow_blend_splits = true
		light.shadow_bias = 0.025
		light.shadow_normal_bias = 0.16

static func restore(lightweight: bool) -> void:
	GameSelection.apply_shadow_quality(lightweight)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
