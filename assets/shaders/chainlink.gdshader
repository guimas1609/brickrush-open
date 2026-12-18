shader_type spatial;
render_mode cull_disabled;
void fragment() {
	vec2 grid = UV * 7.0;
	float a = abs(fract(grid.x + grid.y) - 0.5);
	float b = abs(fract(grid.x - grid.y) - 0.5);
	float wire_distance = min(a, b);
	float pixel_width = max(fwidth(grid.x) + fwidth(grid.y), 0.0001);
	float wire = 1.0 - smoothstep(max(0.012, pixel_width * 0.45), max(0.045, pixel_width * 1.15), wire_distance);
	float screen_coverage = clamp(0.48 / max(pixel_width, 0.001), 0.0, 1.0);
	ALBEDO = vec3(0.32, 0.34, 0.33);
	METALLIC = 0.65;
	ROUGHNESS = 0.72;
	ALPHA = wire * screen_coverage;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
}
