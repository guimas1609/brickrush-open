shader_type sky;
render_mode use_debanding;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
void sky() {
 vec3 d=normalize(EYEDIR);
 vec3 color=vec3(0.0025,0.0035,0.008) + vec3(0.003,0.004,0.009)*max(d.y,0.0);
 vec2 p=SKY_COORDS*vec2(1800.0,900.0);
 vec2 cell=floor(p);
 vec2 center=vec2(hash(cell+17.0),hash(cell+43.0))*0.5+0.25;
 float radius=length(fract(p)-center);
 float star=step(0.997,hash(cell))*smoothstep(0.18,0.01,radius);
 color+=vec3(0.72,0.81,1.0)*star*mix(0.22,0.8,hash(cell+31.0));
 COLOR=color;
}
