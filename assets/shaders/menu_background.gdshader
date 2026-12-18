shader_type canvas_item;

float hash21(vec2 p) {
 return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
void fragment() {
 vec2 p = UV * vec2(13.0, 12.0);
 float row = floor(p.y);
 p.x += mod(row, 2.0) * 0.5;
 vec2 cell = floor(p);
 vec2 brick = fract(p);
 float mortar = smoothstep(0.01, 0.035, min(min(brick.x, 1.0-brick.x), min(brick.y, 1.0-brick.y)));
 float noise = hash21(floor(UV * vec2(850.0, 650.0))) - 0.5;
 float variation = (hash21(cell) - 0.5) * 0.075;
 vec3 paint = vec3(0.88, 0.87, 0.80) + variation + noise * 0.035;
 vec3 grout = vec3(0.49, 0.50, 0.48);
 vec3 color = mix(grout, paint, mortar);
 float glow = exp(-distance(UV, vec2(0.12, 0.28)) * 4.0);
 color += vec3(0.035, 0.025, 0.0) * glow;
 float stroke = smoothstep(0.022, 0.005, abs(UV.y - (0.75 - UV.x * 0.16 + 0.008 * sin(UV.x * 90.0)))) * (1.0 - smoothstep(0.20, 0.29, UV.x));
 float fleck = 0.7 + 0.3 * hash21(floor(UV * vec2(250.0, 170.0)));
 color = mix(color, vec3(0.10, 0.43, 0.65), stroke * fleck * 0.55);
 COLOR = vec4(color, 1.0);
}
