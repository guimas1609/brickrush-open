shader_type spatial;
render_mode cull_disabled, alpha_to_coverage;
void fragment() {
	vec2 grid = UV*7.0;
	float distance_to_wire = min(abs(fract(grid.x+grid.y)-.5),abs(fract(grid.x-grid.y)-.5));
	float width = clamp(fwidth(grid.x)+fwidth(grid.y),.025,.22);
	float wire = 1.0-smoothstep(.025,.025+width,distance_to_wire);
	ALBEDO = vec3(.17,.19,.19);
	METALLIC = .55;
	ROUGHNESS = .68;
	ALPHA = wire;
	ALPHA_SCISSOR_THRESHOLD = .40;
	ALPHA_ANTIALIASING_EDGE = .35;
}
