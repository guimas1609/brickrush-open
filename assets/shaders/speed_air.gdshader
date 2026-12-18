shader_type canvas_item;
uniform float strength = 0.0;
uniform bool motion_enabled = true;
uniform float flow_time = 0.0;
void fragment() {
	vec2 p = UV-vec2(0.5);
	float edge = smoothstep(0.30,0.65,length(p));
	float angle = atan(p.y,p.x);
	float streak = pow(max(0.0,sin(angle*103.0+sin(angle*19.0)*4.0)),28.0);
	float travel = pow(max(0.0,sin(length(p)*37.0-flow_time*(18.0+strength*25.0)+angle*11.0)),12.0);
	float alpha = edge*streak*travel*strength*0.070*(motion_enabled ? 1.0:0.0);
	COLOR = vec4(0.75,0.83,0.88,alpha);
}
