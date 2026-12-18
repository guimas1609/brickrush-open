shader_type spatial;
render_mode diffuse_burley, cull_disabled;
varying vec3 world_position;
uniform sampler2D sand_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D terrain_noise : filter_linear_mipmap, repeat_enable;
void vertex(){ world_position=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
vec3 sand(vec2 p){
 vec3 a=texture(sand_texture,p/3.2).rgb;
 vec2 q=mat2(vec2(.8,.6),vec2(-.6,.8))*p;
 vec3 b=texture(sand_texture,q/4.7+vec2(.31,.17)).rgb;
 float mask=texture(terrain_noise,p/43.0).r;
 return mix(a,b,smoothstep(.28,.72,mask));
}
void fragment(){
 vec2 p=world_position.xz;
 float distance_to_eye=length(VERTEX);
 vec3 fine=sand(p);
 vec3 broad=texture(sand_texture,p/42.0+vec2(.37,.58)).rgb;
 float macro=texture(terrain_noise,p/170.0).r;
 vec3 mineral=texture(rock_texture,p/2.6).rgb;
 float gravel=smoothstep(.62,.80,texture(terrain_noise,p/17.0).r)*.24;
 vec3 color=mix(fine,broad,smoothstep(45.0,180.0,distance_to_eye)*.65);
 color=mix(color,mineral,gravel);
 color=mix(color,vec3(dot(color,vec3(.2126,.7152,.0722))),.16);
 ALBEDO=color*vec3(.80,.91,1.20)*mix(.82,1.12,macro);
 float h=dot(fine,vec3(.3333));
 float hx=dot(sand(p+vec2(.012,0)),vec3(.3333));
 float hz=dot(sand(p+vec2(0,.012)),vec3(.3333));
 float fade=1.0-smoothstep(8.0,35.0,distance_to_eye);
 vec3 gradient=(VIEW_MATRIX*vec4((hx-h)*.9,0,(hz-h)*.9,0)).xyz;
 NORMAL=normalize(NORMAL-gradient*fade);
 ROUGHNESS=mix(.94,.84,gravel); SPECULAR=.2;
}
