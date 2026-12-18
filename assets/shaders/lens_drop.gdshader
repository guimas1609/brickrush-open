shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float opacity = 0.0;
uniform float bend = 2.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	p.x *= 1.0 + 0.12 * p.y;
	float r = length(p);
	float mask = 1.0 - smoothstep(0.78, 1.0, r);
	vec2 shift = p * sqrt(max(0.0, 1.0 - r * r)) * SCREEN_PIXEL_SIZE * bend;
	vec3 background = textureLod(screen_texture, clamp(SCREEN_UV + shift, vec2(0.001), vec2(0.999)), 0.0).rgb;
	float rim = smoothstep(0.60, 0.83, r) * (1.0 - smoothstep(0.83, 0.98, r));
	float highlight = pow(max(0.0, dot(normalize(p + vec2(0.0001)), normalize(vec2(-0.6, -0.8)))), 12.0);
	vec3 water = background * (1.0 - rim * 0.18) + vec3(0.24) * rim * highlight;
	COLOR = vec4(water, mask * opacity);
}
