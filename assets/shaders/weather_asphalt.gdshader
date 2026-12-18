shader_type spatial;
render_mode cull_disabled;

uniform float wetness : hint_range(0.0,1.0) = 0.95;
uniform float puddle_roughness = 0.14;
uniform sampler2D asphalt_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 world_position;

float hash(vec2 p) {
	ivec2 cell = ivec2(floor(p));
	uint h = uint(cell.x)*1597334677u ^ uint(cell.y)*3812015801u;
	h = (h^(h>>16u))*2246822519u;
	h = (h^(h>>13u))*3266489917u;
	h = h^(h>>16u);
	return float(h&16777215u)/16777215.0;
}
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void vertex() {
	world_position = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	TANGENT = vec3(1,0,0);
	BINORMAL = vec3(0,0,1);
}
void fragment() {
	vec2 p = world_position.xz;
	float broad = noise(p*.075+vec2(19.3,4.8));
	float medium = noise(p*.32+vec2(37.1,16.2));
	float fine = noise(p*1.2+9.1);
	vec3 aggregate = texture(asphalt_albedo,p/3.0).rgb;
	vec3 base = mix(vec3(.055,.058,.060),clamp(aggregate,vec3(.025),vec3(.15)),.55);
	base *= .85+.22*medium;
	float rubber = exp(-pow((UV.x-.30)*18.0,2.0))+exp(-pow((UV.x-.70)*18.0,2.0));
	base *= 1.0-rubber*(.10+.10*medium);
	float line = 1.0-smoothstep(.012,.020,min(UV.x,1.0-UV.x));
	base = mix(base,vec3(.67,.67,.60),line);
	float basin = broad*.55+medium*.35+fine*.10;
	float pool = smoothstep(.36,.56,basin)*wetness;
	float damp = smoothstep(.20,.68,broad*.65+medium*.35)*wetness;
	float film = wetness*mix(.65,1.0,damp);
	ALBEDO = base*mix(1.0,.68,film)*mix(1.0,.78,pool);
	ROUGHNESS = mix(.89,.30,film);
	ROUGHNESS = mix(ROUGHNESS,puddle_roughness+fine*.035,pool);
	SPECULAR = .5;
	METALLIC = 0.0;
	vec3 relief = texture(asphalt_normal,p/3.0).rgb;
	vec2 cell = floor(p*1.4);
	vec2 center = vec2(hash(cell),hash(cell+19.7))*.5+.25;
	vec2 d = fract(p*1.4)-center;
	float age = fract(TIME*(.55+hash(cell+37.0)*.2)+hash(cell+57.0)*13.0);
	float radius = age*.28;
	float width = max(.015,fwidth(length(d))*1.4);
	float front = (length(d)-radius)/width;
	float wave = front*exp(-front*front*.65)*smoothstep(0.0,.12,age)*(1.0-smoothstep(.5,1.0,age));
	vec2 water = normalize(d+vec2(.0001))*wave*.006;
	water += vec2(sin(p.x*1.4+TIME*.7),cos(p.y*1.1-TIME*.5))*.003;
	relief.xy = mix(relief.xy,vec2(.5)+water,pool*.93);
	NORMAL_MAP = relief;
	NORMAL_MAP_DEPTH = mix(.22,.07,pool);
}
