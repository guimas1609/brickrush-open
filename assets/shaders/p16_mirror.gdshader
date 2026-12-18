shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D rear_view : source_color, filter_linear;
void fragment() {
	vec2 uv=vec2(1.0-UV.x,UV.y);
	vec3 view=texture(rear_view,uv).rgb;
	float edge=smoothstep(0.0,0.10,uv.x)*smoothstep(0.0,0.10,1.0-uv.x)*smoothstep(0.0,0.12,uv.y)*smoothstep(0.0,0.12,1.0-uv.y);
	ALBEDO=mix(view*.55,view*.96,edge);
}
