shader_type spatial;
render_mode cull_disabled;

uniform vec3 base_tint : source_color = vec3(.60,.60,.55);
uniform float wetness = .95;
varying vec3 world_position;

float hash(vec2 p) {
	ivec2 cell = ivec2(floor(p));
	uint h = uint(cell.x)*1597334677u ^ uint(cell.y)*3812015801u;
	h = (h^(h>>16u))*2246822519u;
	h = (h^(h>>13u))*3266489917u;
	return float((h^(h>>16u))&16777215u)/16777215.0;
}
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void vertex() {
	world_position = (MODEL_MATRIX*vec4(VERTEX,1)).xyz;
}
void fragment() {
	vec2 p = vec2(world_position.x+world_position.z,world_position.y);
	float broad = noise(p*.45);
	float runoff = noise(vec2(p.x*2.0,p.y*.16));
	float fine_visibility = 1.0-smoothstep(.04,.15,length(fwidth(p)));
	float grain = mix(.5,noise(p*18.0),fine_visibility);
	float joint = 1.0-smoothstep(.008,.022,abs(fract(p.x/3.0)-.5));
	float grime = 1.0-smoothstep(0,.55,world_position.y);
	ALBEDO = base_tint*(.78+broad*.12+grain*.10)*(1.0-joint*.24);
	ALBEDO *= 1.0-grime*.20-(1.0-runoff)*wetness*.08;
	ROUGHNESS = mix(.93,.73,wetness);
	SPECULAR = .35;
	NORMAL_MAP = vec3(.5+(grain-.5)*.045,.5+(grain-.5)*.045,1);
	NORMAL_MAP_DEPTH = .18;
}
