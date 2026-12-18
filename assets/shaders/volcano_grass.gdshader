shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(cell);
	float b = hash21(cell + vec2(1.0, 0.0));
	float c = hash21(cell + vec2(0.0, 1.0));
	float d = hash21(cell + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	float fleck = noise2(world_position.xz * 0.025);
	float broad = noise2(world_position.xz * 0.004) * 0.12;
	vec3 grass = mix(vec3(0.045, 0.125, 0.035), vec3(0.105, 0.185, 0.055), fleck);
	ALBEDO = clamp(grass + broad, vec3(0.025), vec3(0.25));
	ROUGHNESS = 0.98;
}
