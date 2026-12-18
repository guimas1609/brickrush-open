shader_type spatial;
render_mode diffuse_burley;

varying vec3 world_position;
uniform sampler2D sand_texture : source_color,filter_linear_mipmap,repeat_enable;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float circle(vec2 point, float radius) {
	return 1.0 - smoothstep(radius - 0.08, radius + 0.08, length(point));
}

void fragment() {
	// Base de areia com detalhe granular, preservando juntas e studs discretos
	// para que o terreno ainda pertença ao universo LEGO.
	vec2 cell = fract(world_position.xz / 8.0) - vec2(0.5);
	float stud = circle(cell, 0.25);
	float seams = max(1.0 - smoothstep(0.44, 0.49, abs(cell.x)), 1.0 - smoothstep(0.44, 0.49, abs(cell.y)));
	vec3 sand = texture(sand_texture, world_position.xz / 42.0).rgb;
	sand = mix(sand, vec3(0.47, 0.23, 0.055), seams * 0.14);
	sand = mix(sand, vec3(1.0, 0.74, 0.30), stud * 0.12);
	ALBEDO = sand;
	ROUGHNESS = 0.72;
	METALLIC = 0.0;
}
