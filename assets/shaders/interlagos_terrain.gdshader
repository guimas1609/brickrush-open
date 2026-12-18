shader_type spatial;
render_mode cull_disabled;
uniform float grass_vibrance : hint_range(0.7, 1.5) = 1.22;

varying vec3 world_position;
varying vec3 world_normal;

float hash(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}

float noise(vec2 p) {
	vec2 cell=floor(p);
	vec2 blend=fract(p);
	blend=blend*blend*(3.0-2.0*blend);
	float a=mix(hash(cell),hash(cell+vec2(1.0,0.0)),blend.x);
	float b=mix(hash(cell+vec2(0.0,1.0)),hash(cell+vec2(1.0,1.0)),blend.x);
	return mix(a,b,blend.y);
}

void vertex() {
	world_position=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

void fragment() {
	vec2 p=world_position.xz;
	float broad=noise(p*.012);
	float patch=noise(p*.055+vec2(18.4,7.2));
	float fine=noise(p*.19+vec2(4.6,31.8));
	float micro=noise(p*.72+vec2(37.1,12.8));
	float slope=1.0-abs(normalize(world_normal).y);
	float moisture=noise(p*.028+vec2(72.0,19.0));
	vec3 grass=mix(vec3(.012,.045,.018),vec3(.065,.155,.038),broad*.58+patch*.42)*grass_vibrance;
	grass*=mix(.72,1.0,moisture);
	grass*=.91+micro*.18;
	grass=mix(grass,grass*vec3(1.12,1.06,.80),smoothstep(.28,.74,fine)*.12);
	vec3 earth=mix(vec3(.16,.115,.065),vec3(.28,.21,.11),broad*.58+patch*.42);
	float exposed=smoothstep(.36,.80,slope)*.25;
	float soil_patch=smoothstep(.52,.78,noise(p*.11+vec2(21.0,53.0)))*.08;
	vec3 turf=mix(mix(grass,earth,soil_patch),earth,exposed);
	ALBEDO=turf;
	ROUGHNESS=.97;
}
