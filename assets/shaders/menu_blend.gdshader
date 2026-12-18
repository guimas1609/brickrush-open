shader_type canvas_item;
void fragment() {
 float a = 1.0 - smoothstep(0.0, 1.0, UV.x);
 COLOR = vec4(0.87, 0.86, 0.79, a);
}
