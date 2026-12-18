shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
uniform sampler2D panorama : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float repeats = 8.0;
void fragment() {
	vec2 uv = vec2(fract(UV.x*repeats),UV.y);
	vec4 image = texture(panorama,uv);
	// A shared centre sample makes the two ends agree, without editing alpha.
	float seam = 1.0-smoothstep(0.0,0.035,min(uv.x,1.0-uv.x));
	image = mix(image,texture(panorama,vec2(fract(uv.x+0.5),uv.y)),seam);
	ALBEDO = image.rgb*0.82;
	ALPHA = image.a*(1.0-smoothstep(0.88,1.0,UV.y));
	ALPHA_SCISSOR_THRESHOLD = 0.25;
	ROUGHNESS = 1.0;
}
