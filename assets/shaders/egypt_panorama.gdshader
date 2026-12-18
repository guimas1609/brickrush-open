shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;

uniform sampler2D panorama : source_color,filter_linear_mipmap,repeat_disable;

void fragment() {
	vec4 sample_color=texture(panorama,UV);
	ALBEDO=sample_color.rgb;
	ALPHA=sample_color.a*smoothstep(0.01,0.12,UV.y)*0.72;
}
