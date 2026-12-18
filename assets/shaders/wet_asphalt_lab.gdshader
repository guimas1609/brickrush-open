shader_type spatial;
render_mode cull_disabled;

// Asphalt-only laboratory. The original scene/material remains untouched.
uniform float wetness : hint_range(0.0, 1.0) = 0.95;
uniform sampler2D asphalt_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// World-space XZ bounds: start straight and entry into the north bend.
uniform vec4 lab_bounds = vec4(-52.0, -111.0, -23.0, 30.0);
uniform float boundary_fade = 5.0;
uniform float ripple_strength : hint_range(0.0, 1.0) = 0.45;
// Opt-in for stage 2; stage 1 keeps exactly its previous response.
uniform bool stable_reflections = false;
varying vec3 world_position;

float hash(vec2 p) {
	if (stable_reflections) {
		// Integer avalanche: neighboring cells share exactly the same corner
		// values. The old sin(dot()) hash amplified floating-point/FMA rounding
		// into discontinuities along cell boundaries on the target GPU.
		ivec2 cell = ivec2(floor(p));
		uint h = uint(cell.x) * 1597334677u ^ uint(cell.y) * 3812015801u;
		h = (h ^ (h >> 16u)) * 2246822519u;
		h = (h ^ (h >> 13u)) * 3266489917u;
		h = h ^ (h >> 16u);
		return float(h & 16777215u) / 16777215.0;
	}
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
// Each cell has its own impact position, phase and rate. Waves fade before
// restarting and remain inside their cells, rather than a synchronized grid.
vec2 impact(vec2 q, float offset) {
	vec2 cell = floor(q);
	vec2 center = vec2(hash(cell + offset), hash(cell + offset + 19.7)) * 0.40 + 0.30;
	vec2 delta = fract(q) - center;
	float distance_to_drop = length(delta);
	float seed = hash(cell + offset + 43.1);
	float age = fract(TIME * (0.43 + seed * 0.37) + seed * 17.0);
	float radius = age * 0.27;
	float width = max(0.012, fwidth(distance_to_drop) * 1.3);
	float front = (distance_to_drop - radius) / width;
	float wave = front * exp(-front * front * 0.65);
	float envelope = smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(0.55, 1.0, age));
	return delta / max(distance_to_drop, 0.001) * wave * envelope;
}
void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	vec2 p = world_position.xz;
	float broad = noise(p * 0.33);
	float grain = noise(p * 35.0);
	vec3 aggregate = texture(asphalt_albedo, p / 4.0).rgb;
	vec3 color = mix(vec3(0.09, 0.095, 0.095), clamp(aggregate, vec3(0.065), vec3(0.25)), 0.65) * (0.9 + broad * 0.12);
	float rubber = exp(-pow((UV.x - 0.30) * 19.0, 2.0)) + exp(-pow((UV.x - 0.70) * 19.0, 2.0));
	float braking = smoothstep(40.0, 95.0, abs(p.y));
	color *= 1.0 - rubber * (0.09 + braking * 0.23) * (0.5 + noise(vec2(UV.x * 160.0, UV.y * 0.7)) * 0.5);
	float edge = 1.0 - smoothstep(0.014, 0.021, min(UV.x, 1.0 - UV.x));
	color = mix(color, vec3(0.73, 0.72, 0.65) * (0.87 + grain * 0.13), edge);
	vec2 flow = p + vec2(noise(p * 0.09), noise(p * 0.13 + 7.3)) * 1.8;
	float old_pool = noise(flow * 0.14) * 0.65 + noise(flow * 0.43) * 0.35;
	float old_puddle = smoothstep(0.49, 0.68, old_pool);
	ALBEDO = color * mix(1.0, mix(0.75, 0.48, old_puddle), wetness);
	ROUGHNESS = mix(0.94, mix(0.32, 0.065, old_puddle), wetness);
	SPECULAR = 0.65;
	NORMAL_MAP = texture(asphalt_normal, p / 4.0).rgb;
	vec2 old_drops = fract(p * 2.1) - 0.5;
	float old_ring = sin(length(old_drops) * 60.0 - TIME * 19.0) * exp(-length(old_drops) * 6.0);
	NORMAL_MAP.xy += normalize(old_drops + vec2(0.001)) * old_ring * 0.015 * wetness;
	NORMAL_MAP_DEPTH = 0.12 * mix(1.0, 0.3, wetness * old_puddle);

	vec2 inside = min(p - lab_bounds.xy, lab_bounds.zw - p);
	float region = smoothstep(0.0, boundary_fade, min(inside.x, inside.y));
	if (region > 0.0) {
		// Static masks in meters: broad drainage, medium puddles, broken edges.
		// Only the small impact normals animate; puddles never slide with time.
		float drainage = noise(p * 0.045 + vec2(28.3, 4.7));
		float medium = noise(flow * 0.23 + 53.2);
		float broken_edge = noise(p * 1.15 + 8.6);
		float basin = drainage * 0.48 + medium * 0.38 + broken_edge * 0.14;
		float puddle = smoothstep(0.42, 0.58, basin) * smoothstep(0.3, 0.9, wetness);
		float damp = smoothstep(0.22, 0.66, drainage * 0.65 + medium * 0.35);
		float film = mix(0.45, 0.95, damp) * wetness;
		vec3 wet_color = color * mix(1.0, mix(0.76, 0.50, puddle), film);
		float damp_roughness = mix(0.62, 0.30, film);
		float wet_roughness = mix(damp_roughness, 0.11 + broken_edge * 0.045, puddle);
		vec3 relief = texture(asphalt_normal, p / 4.0).rgb;
		// Flatten aggregate underneath standing water without metalness or an
		// overlapping transparent plane (no z-fighting or extra draw call).
		relief = mix(relief, vec3(0.5, 0.5, 1.0), puddle * 0.88);
		float nearby = 1.0 - smoothstep(8.0, 28.0, distance(CAMERA_POSITION_WORLD, world_position));
		vec2 rings = impact(p * 1.7, 3.2) + impact(p * 2.9 + 12.7, 71.4) * 0.55;
		relief.xy += rings * 0.12 * ripple_strength * puddle * nearby * wetness;
		ALBEDO = mix(ALBEDO, wet_color, region);
		ROUGHNESS = mix(ROUGHNESS, wet_roughness, region);
		SPECULAR = mix(SPECULAR, 0.5, region);
		NORMAL_MAP = mix(NORMAL_MAP, relief, region);
		NORMAL_MAP_DEPTH = mix(NORMAL_MAP_DEPTH, 0.20, region);
	}
	if (stable_reflections) {
		// Keep wet variation, but avoid near-mirror highlights that magnify
		// low-resolution environment captures and screen-space edge failures.
		ROUGHNESS = clamp(ROUGHNESS, 0.22, 0.60);
	}
}
