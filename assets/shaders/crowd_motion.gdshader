shader_type spatial;
render_mode cull_disabled;

uniform bool fabric = false;
uniform bool motion_enabled = true;

void vertex() {
	if (fabric && motion_enabled) {
		float free_edge = UV.x * UV.x;
		VERTEX.z += sin(TIME * 2.5 + UV.x * 5.0 + INSTANCE_CUSTOM.r * 6.283) * 0.08 * free_edge;
	} else if (!fabric && motion_enabled) {
		// Each arm mesh includes its hand and pivots at the shoulder.
		float angle = sin(TIME * 2.1 + INSTANCE_CUSTOM.r * 6.283) * INSTANCE_CUSTOM.g;
		VERTEX.xy = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle))) * VERTEX.xy;
		NORMAL.xy = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle))) * NORMAL.xy;
	}
}

void fragment() {
	// Mesh vertex palettes are authored in sRGB, like the car identities.
	vec3 palette = fabric ? COLOR.rgb : mix(vec3(0.9647, 0.7765, 0.2667), COLOR.rgb, step(0.5, COLOR.a));
	ALBEDO = mix(palette / 12.92, pow((palette + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), palette));
	ROUGHNESS = fabric ? 0.9 : 0.48;
	SPECULAR = 0.35;
}
