shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled, vertex_lighting;

uniform bool mist = false;
uniform float opacity_scale = 1.0;
uniform sampler2D breakup : filter_linear_mipmap, repeat_enable;
varying vec3 particle_center;
varying float particle_phase;

void vertex() {
	particle_center = MODEL_MATRIX[3].xyz;
	particle_phase = INSTANCE_CUSTOM.z;
	// Face each rendering camera independently, including both split views.
	vec3 scale = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX *= mat4(vec4(scale.x, 0.0, 0.0, 0.0), vec4(0.0, scale.y, 0.0, 0.0), vec4(0.0, 0.0, scale.z, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	vec2 centered = UV * 2.0 - 1.0;
	float radial = dot(centered, centered);
	float soft_edge = 1.0 - smoothstep(0.15, 1.0, radial);
	float camera_distance = distance(CAMERA_POSITION_WORLD, particle_center);
	float near_fade = smoothstep(1.0, 3.0, camera_distance);
	float far_fade = 1.0 - smoothstep(55.0, 80.0, camera_distance);
	float ground_fade = smoothstep(0.005, 0.07, particle_center.y);
	float texture_mask = mix(0.35, 1.0, texture(breakup, UV * 1.5 + particle_phase).r);
	float alpha = COLOR.a * soft_edge * near_fade * far_fade * ground_fade * opacity_scale;
	if (mist) {
		alpha *= texture_mask * 0.10;
	} else {
		// A broken mask keeps overlapping droplet cards from reading as a
		// single white cloud when a wheel crosses a deep pool.
		alpha *= mix(0.12, 0.72, texture_mask) * 0.22;
	}
	if (alpha < 0.002) {
		discard;
	}
	ALBEDO = vec3(0.57, 0.64, 0.68) * COLOR.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	ALPHA = alpha;
}
