shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
void fragment() {
	vec3 paint=vec3(.95,.70,.035);
	if (UV.y>.32 && UV.y<.38) paint=vec3(.015,.21,.065);
	if (UV.y>.40 && UV.y<.455) paint=vec3(.015,.055,.25);
	ALBEDO=paint;
	ROUGHNESS=.28;
	CLEARCOAT=.35;
}
