shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_image : hint_screen_texture, repeat_disable, filter_linear;
uniform float strength=0.0;
uniform float flow_time=0.0;
uniform int tap_count=13;
uniform bool edge_blend_only=false;
uniform vec4 mirror_left=vec4(-2.0);
uniform vec4 mirror_right=vec4(-2.0);
float inside_box(vec2 p,vec4 box) {
	return step(box.x,p.x)*step(box.y,p.y)*step(p.x,box.z)*step(p.y,box.w);
}
void fragment() {
	vec2 p=SCREEN_UV-vec2(.5,.48);
	float edge=smoothstep(.25,.68,length(p));
	float protected_area=max(inside_box(SCREEN_UV,mirror_left),inside_box(SCREEN_UV,mirror_right));
	float weight=edge*strength*(1.0-protected_area);
	// A wider radial trail sells high speed at the screen edges. The center
	// and mirror rectangles remain protected for cockpit readability.
	vec2 offset=normalize(p+vec2(.0001))*SCREEN_PIXEL_SIZE*26.0*weight;
	vec3 color=texture(screen_image,SCREEN_UV).rgb;
	int taps=max(tap_count,1);
	for(int i=1;i<13;i++) {
		if(i<taps) color+=texture(screen_image,clamp(SCREEN_UV-offset*float(i)/float(taps-1),vec2(.001),vec2(.999))).rgb;
	}
	color/=float(taps);
	float angle=atan(p.y,p.x);
	float streak=pow(max(0.0,sin(angle*103.0+sin(angle*19.0)*4.0)),28.0);
	float travel=pow(max(0.0,sin(length(p)*37.0-flow_time*(18.0+strength*25.0)+angle*11.0)),12.0);
	color+=vec3(.64,.73,.8)*streak*travel*weight*.028;
	float output_alpha=edge_blend_only ? clamp(weight*.72,0.0,.72) : 1.0;
	COLOR=vec4(color,output_alpha);
}
