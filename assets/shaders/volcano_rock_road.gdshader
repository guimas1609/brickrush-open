shader_type spatial;
render_mode cull_disabled;

uniform sampler2D rock_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_roughness : hint_roughness_r, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz * 0.16;
}

void fragment() {
	vec3 rock = texture(rock_albedo, world_pos).rgb;
	float roughness = texture(rock_roughness, world_pos).r;
	ALBEDO = rock * COLOR.rgb * vec3(0.42, 0.43, 0.44);
	ROUGHNESS = max(roughness, 0.82);
	NORMAL_MAP = texture(rock_normal, world_pos).rgb;
	NORMAL_MAP_DEPTH = 0.28;
}
