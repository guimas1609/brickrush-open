shader_type spatial;
uniform vec4 front_color : source_color = vec4(0.7,0.0,0.04,1.0);
uniform vec4 rear_color : source_color = vec4(0.0,0.2,0.8,1.0);
varying float longitudinal;
void vertex() { longitudinal = VERTEX.z; }
void fragment() {
 float t = smoothstep(-2.7, 2.7, longitudinal);
 ALBEDO = mix(front_color.rgb, rear_color.rgb, t);
 ROUGHNESS = 0.34;
 METALLIC = 0.0;
 CLEARCOAT = 0.18;
}
