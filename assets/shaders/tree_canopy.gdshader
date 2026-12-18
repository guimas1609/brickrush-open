shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D foliage : source_color, filter_linear_mipmap_anisotropic;
void vertex() {
	vec3 right = normalize(cross(vec3(0.0,1.0,0.0),INV_VIEW_MATRIX[2].xyz));
	vec3 front = normalize(cross(right,vec3(0.0,1.0,0.0)));
	mat4 facing = mat4(vec4(right*length(MODEL_MATRIX[0].xyz),0.0),vec4(0.0,length(MODEL_MATRIX[1].xyz),0.0,0.0),vec4(front,0.0),MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * facing;
}
void fragment() {
	vec4 leaf = texture(foliage,UV);
	ALBEDO = leaf.rgb*0.8;
	ALPHA = leaf.a*(1.0-smoothstep(0.56,0.70,UV.y));
	ALPHA_SCISSOR_THRESHOLD = 0.22;
}
