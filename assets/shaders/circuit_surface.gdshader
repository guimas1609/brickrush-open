shader_type spatial;
render_mode cull_disabled;

uniform int surface_kind = 0; // asphalt, grass, gravel, concrete, painted curb
uniform float wetness : hint_range(0.0,1.0) = 0.0;
uniform float aggregate_strength : hint_range(0.0,1.0) = 0.65;
uniform float asphalt_relief : hint_range(0.0,1.0) = 0.12;
uniform float dry_specular : hint_range(0.0,1.0) = 0.65;
uniform bool distance_fade_asphalt = false;
uniform bool shared_puddle_mask = false;
uniform sampler2D puddle_mask : filter_linear, repeat_disable;
uniform vec4 puddle_mask_bounds = vec4(0.0,0.0,1.0,1.0);
uniform vec3 base_tint : source_color = vec3(0.60, 0.60, 0.55);
uniform sampler2D asphalt_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 world_position;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (surface_kind != 3) {
		TANGENT = vec3(1.0,0.0,0.0);
		BINORMAL = vec3(0.0,0.0,1.0);
	}
}
void fragment() {
	vec2 p = world_position.xz;
	if (surface_kind == 3) { p = vec2(world_position.x + world_position.z, world_position.y); }
	float broad = noise(p * 0.33);
	// Fade procedural frequencies when they fall below the screen footprint.
	float footprint = max(length(dFdx(p)), length(dFdy(p)));
	float grain = mix(0.5, noise(p * 35.0), 1.0 - smoothstep(0.012, 0.04, footprint));
	float detail = mix(0.5, noise(p * 80.0), 1.0 - smoothstep(0.005, 0.018, footprint));
	float grain_visibility = 1.0;
	if (distance_fade_asphalt && surface_kind == 0) {
		grain_visibility = 1.0 - smoothstep(34.0, 118.0, length(CAMERA_POSITION_WORLD - world_position));
		grain = mix(0.5, grain, grain_visibility);
		detail = mix(0.5, detail, grain_visibility);
	}
	vec3 color;
	if (surface_kind == 0) {
		vec3 aggregate = texture(asphalt_albedo, p / 4.0).rgb;
		aggregate = mix(aggregate,vec3(0.135,0.14,0.14),1.0-grain_visibility);
		color = mix(vec3(0.09, 0.095, 0.095), clamp(aggregate, vec3(0.065), vec3(0.25)), aggregate_strength) * (0.9 + broad * 0.12);
		float rubber = exp(-pow((UV.x - 0.30) * 19.0, 2.0)) + exp(-pow((UV.x - 0.70) * 19.0, 2.0));
		float braking = smoothstep(40.0, 95.0, abs(p.y));
		color *= 1.0 - rubber * (0.09 + braking * 0.23) * (0.5 + noise(vec2(UV.x * 160.0, UV.y * 0.7)) * 0.5);
		float edge = 1.0 - smoothstep(0.014, 0.021, min(UV.x, 1.0 - UV.x));
		color = mix(color, vec3(0.73, 0.72, 0.65) * (0.87 + grain * 0.13), edge);
		ROUGHNESS = 0.94;
	} else if (surface_kind == 1) {
		float patch = noise(p * 0.07) * 0.55 + noise(p * 1.7) * 0.45;
		color = mix(vec3(0.13, 0.18, 0.065), vec3(0.30, 0.32, 0.13), patch);
		color *= 0.72 + grain * 0.38;
		ROUGHNESS = 1.0;
	} else if (surface_kind == 2) {
		color = mix(vec3(0.37, 0.33, 0.26), vec3(0.60, 0.54, 0.42), grain);
		color *= 0.85 + broad * 0.25;
		ROUGHNESS = 1.0;
	} else {
		color = (surface_kind == 4 ? COLOR.rgb : base_tint) * (0.78 + broad * 0.16 + grain * 0.12);
		float grime = 1.0 - smoothstep(0.0, 0.45, world_position.y);
		color *= 1.0 - grime * 0.18;
		if (surface_kind == 3) {
			float joint = 1.0-smoothstep(0.008,0.022,abs(fract(p.x/3.0)-0.5));
			float runoff = noise(vec2(p.x*1.9,p.y*0.12));
			color *= (1.0-joint*0.30)*(0.82+runoff*0.18);
		}
		ROUGHNESS = 0.90;
	}
	ALBEDO = color;
	vec2 flow = p+vec2(noise(p*0.09),noise(p*0.13+7.3))*1.8;
	float pooling = noise(flow*0.14)*0.65+noise(flow*0.43)*0.35;
	if (shared_puddle_mask && surface_kind == 0) {
		vec2 mask_uv = clamp((p-puddle_mask_bounds.xy)/puddle_mask_bounds.zw,vec2(0.0),vec2(1.0));
		pooling = texture(puddle_mask,mask_uv).r;
	}
	float puddle = smoothstep(0.49,0.68,pooling);
	if (surface_kind == 0 || surface_kind == 4) {
		ALBEDO *= mix(1.0,mix(0.75,0.48,puddle),wetness);
		ROUGHNESS = mix(ROUGHNESS,mix(0.32,0.065,puddle),wetness);
		SPECULAR = mix(dry_specular,0.65,wetness);
	}
	// Fine aggregate relief without changing driving collision.
	NORMAL_MAP = vec3(0.5 + (grain - 0.5) * 0.12, 0.5 + (detail - 0.5) * 0.12, 1.0);
	if (surface_kind == 0) {
		vec3 aggregate_normal = texture(asphalt_normal, p / 4.0).rgb;
		NORMAL_MAP = mix(aggregate_normal,vec3(0.5,0.5,1.0),1.0-grain_visibility);
	}
	if (surface_kind == 3) { NORMAL_MAP = vec3(0.5+(grain-0.5)*0.08, 0.5+(detail-0.5)*0.08, 1.0); }
	NORMAL_MAP_DEPTH = surface_kind == 0 ? asphalt_relief : 0.3;
	if (surface_kind == 0) {
		vec2 drops = fract(p*2.1)-0.5;
		float ring = sin(length(drops)*60.0-TIME*19.0)*exp(-length(drops)*6.0);
		NORMAL_MAP.xy += normalize(drops+vec2(0.001))*ring*0.015*wetness*grain_visibility;
		NORMAL_MAP_DEPTH *= mix(1.0,0.3,wetness*puddle);
	}
}
