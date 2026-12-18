shader_type spatial;
render_mode diffuse_burley;
varying vec3 world_position;
void vertex(){ world_position=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec2 p=world_position.xz;
	float a=p.x*2.2+p.y*0.7+TIME*0.6;
	float b=p.y*3.4-p.x*0.6-TIME*0.4;
	vec2 gradient=vec2(cos(a)*0.022-cos(b)*0.012,cos(a)*0.007+cos(b)*0.034);
	vec3 ripple=(VIEW_MATRIX*vec4(gradient.x,0.0,gradient.y,0.0)).xyz;
	NORMAL=normalize(NORMAL-ripple);
	ALBEDO=vec3(0.018,0.10,0.095);
	ROUGHNESS=0.32; SPECULAR=0.3;
}
