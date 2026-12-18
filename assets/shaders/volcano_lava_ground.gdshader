shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform float animation_time = 0.0;
varying vec3 world_position;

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

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_position.xz * 0.042;
	float plates = noise2(p * 2.1);
	float cracks = abs(noise2(p * 0.78 + vec2(animation_time * 0.025, -animation_time * 0.018)) - 0.5);
	float channels = 1.0 - smoothstep(0.035, 0.095, cracks + plates * 0.035);
	vec3 basalt = mix(vec3(0.025, 0.032, 0.04), vec3(0.12, 0.105, 0.095), smoothstep(0.28, 0.78, plates));
	vec3 molten = vec3(1.0, 0.12 + plates * 0.12, 0.012);
	ALBEDO = mix(basalt, molten * (0.65 + 0.22 * sin(animation_time * 1.4 + plates * 8.0)), channels * 0.92);
	EMISSION = molten * channels * 1.35;
	ROUGHNESS = mix(0.96, 0.42, channels);
}
