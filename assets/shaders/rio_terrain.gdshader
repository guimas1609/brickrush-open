shader_type spatial;
render_mode cull_disabled;
uniform sampler2D rock_texture : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rock_normal : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rock_roughness : filter_linear_mipmap_anisotropic,repeat_enable;
uniform float wetness = 0.;
varying vec3 world;
varying vec3 world_normal;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p), f=fract(p); f=f*f*(3.-2.*f); return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);}
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1)).xyz;world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){
 vec3 wn=normalize(world_normal);
 float n=noise(world.xz*.055)*.7+noise(world.xz*.27)*.3;
 float macro=noise(world.xz*.022);
 float rock=(1.-smoothstep(.64,.89,wn.y))*smoothstep(.13,.48,n);
 vec3 grass=mix(vec3(.035,.063,.024),vec3(.085,.12,.042),n);
 grass=mix(grass,vec3(.105,.078,.046),smoothstep(.60,.83,macro)*.45);
 vec3 weights=pow(abs(wn),vec3(4.)); weights/=max(dot(weights,vec3(1.)),.001);
 vec3 p=world*.22;
 vec3 stone=texture(rock_texture,p.zy).rgb*weights.x+texture(rock_texture,p.xz).rgb*weights.y+texture(rock_texture,p.xy).rgb*weights.z;
 stone*=mix(.66,.96,macro);
 float beach=(1.-smoothstep(6.,9.,world.y))*smoothstep(-4.,-2.5,world.y);
 vec3 sand=mix(vec3(.30,.25,.17),vec3(.55,.46,.31),smoothstep(-2.6,1.8,world.y));
 sand*=.94+n*.12;
 vec3 color=mix(mix(grass,stone,rock),sand,beach);
 float shoreline_wet=(1.-smoothstep(-2.8,.3,world.y))*beach;
 float damp=max(wetness,shoreline_wet*.85);
 ALBEDO=color*mix(1.,.70,damp);
 float rock_rough=texture(rock_roughness,p.xz).r;
 ROUGHNESS=mix(mix(.98,clamp(rock_rough,.65,.95),rock),mix(.76,.47,shoreline_wet),damp);
 SPECULAR=mix(.22,.38,shoreline_wet);
 vec3 nx=texture(rock_normal,p.zy).xyz*2.-1.;
 vec3 ny=texture(rock_normal,p.xz).xyz*2.-1.;
 vec3 nz=texture(rock_normal,p.xy).xyz*2.-1.;
 vec3 rn=normalize(vec3(nx.z*sign(wn.x),nx.y,nx.x)*weights.x+vec3(ny.x,ny.z,ny.y)*weights.y+vec3(nz.x,nz.y,nz.z*sign(wn.z))*weights.z);
 NORMAL=normalize(mat3(VIEW_MATRIX)*normalize(mix(wn,rn,rock*.45)));
}
