shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D clouds : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 sun_direction = vec3(0.6,0.5,0.4);
void fragment() {
 vec3 light_view=normalize((VIEW_MATRIX * vec4(sun_direction,0.0)).xyz);
 float sunlight=dot(normalize(NORMAL),light_view);
 float day=smoothstep(-0.20,0.55,sunlight);
 vec3 base=texture(clouds,UV).rgb;
 vec3 seam_color = 0.5 * (texture(clouds,vec2(.001,UV.y)).rgb + texture(clouds,vec2(.999,UV.y)).rgb);
 float seam_weight = 1.0 - smoothstep(0.0,0.035,min(UV.x,1.0-UV.x));
 base = mix(base, seam_color, seam_weight);
 float rim=pow(1.0-clamp(dot(normalize(NORMAL),normalize(VIEW)),0.0,1.0),4.0);
 ALBEDO=base*(0.12+0.62*day)+vec3(0.06,0.045,0.025)*rim*day;
}
