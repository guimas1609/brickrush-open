shader_type spatial;
render_mode diffuse_burley, cull_disabled;

varying vec3 world_position;
uniform sampler2D sand_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 grain = texture(sand_texture, world_position.xz / 2.8).rgb;
	vec3 gravel = texture(rock_texture, world_position.xz / 1.9).rgb;
	float grit = texture(sand_texture, world_position.xz / 0.72).r;
	vec3 light_earth = mix(vec3(0.34, 0.31, 0.25), vec3(0.49, 0.44, 0.35), grain.r);
	light_earth = mix(light_earth, gravel * vec3(0.84, 0.79, 0.70), 0.12);
	vec3 short_grass = mix(vec3(0.035, 0.13, 0.045), vec3(0.09, 0.22, 0.065), grit);
	float grass_blend = smoothstep(0.52, 0.96, UV.x);
	float damp_patch = texture(sand_texture, world_position.xz / 7.0).g;
	short_grass *= mix(0.84, 1.04, damp_patch);
	ALBEDO = mix(light_earth, short_grass, grass_blend);
	ROUGHNESS = 0.94;
}
