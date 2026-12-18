shader_type spatial;
uniform float tire_width = .36;
varying vec3 local_point;
float grooves(vec2 p) {
	float u = p.x-.5;
	float channels = abs(fract((u+.24)/.16+.5)-.5)*.16;
	float longitudinal = 1.0-smoothstep(.008,.018,channels);
	float cross_cut = abs(fract(p.y*44.0+abs(u)*5.0)-.5);
	float diagonal = 1.0-smoothstep(.035,.095,cross_cut);
	float tread = 1.0-smoothstep(.32,.46,abs(u));
	return max(longitudinal,diagonal*.90)*tread;
}
void vertex() { local_point = VERTEX; }
void fragment() {
	float u = local_point.x/tire_width+.5;
	float angle = atan(local_point.z,local_point.y)/6.2831853;
	vec2 p = vec2(u,angle);
	float cut = grooves(p);
	float grain = sin(local_point.x*2711.0+sin(angle*701.0))*sin(angle*3107.0);
	float visibility = 1.0-smoothstep(.0002,.0010,length(fwidth(p)));
	grain *= visibility;
	ALBEDO = vec3(.016,.018,.020)*(1.0-cut*.55)+grain*.0018;
	ROUGHNESS = clamp(.79+grain*.035-cut*.12,.62,.88);
	SPECULAR = .35;
	float dx = grooves(p+vec2(.001,0))-grooves(p-vec2(.001,0));
	float dy = grooves(p+vec2(0,.0004))-grooves(p-vec2(0,.0004));
	float radius = length(local_point.yz);
	float sidewall = smoothstep(.43,.49,abs(u-.5));
	float molded = sin(radius*510.0)*.008*sidewall;
	NORMAL_MAP = vec3(.5+dx*.32,.5+dy*.30+molded,1.0);
	NORMAL_MAP_DEPTH = .65;
}
