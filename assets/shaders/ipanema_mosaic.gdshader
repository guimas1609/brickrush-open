shader_type spatial;
render_mode cull_disabled;
uniform float wetness = 0.0;
uniform bool night = false;

void fragment() {
	// Compact Copacabana/Ipanema waves: several readable ribbons across each promenade.
	vec2 p = UV * vec2(3.6, 17.0);
	float wave = sin((p.y + sin(p.x * 6.28318) * .30) * 6.28318);
	float black = smoothstep(-.10, .10, wave);
	float tile_edge = max(smoothstep(.91, .985, abs(fract(p.x * 3.0) * 2.0 - 1.0)), smoothstep(.975, .995, abs(fract(p.y * 1.25) * 2.0 - 1.0)));
	vec3 stone = mix(vec3(.055, .060, .067), vec3(.78, .76, .69), black);
	stone = mix(stone, stone * .72, tile_edge * .18);
	if (night) stone = mix(stone, vec3(.025, .033, .052), .32);
	ALBEDO = mix(stone, stone * .62, wetness);
	ROUGHNESS = mix(.78, .20, wetness);
	SPECULAR = mix(.22, .62, wetness);
	EMISSION = vec3(0.0);
	if (night) EMISSION = mix(vec3(0.0), stone * .07, black);
}
