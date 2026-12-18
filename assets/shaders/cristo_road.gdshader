shader_type spatial;
render_mode cull_disabled;
uniform sampler2D asphalt_albedo : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D asphalt_normal : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform float wetness=0.;
uniform bool night=false;
uniform bool volcanic_edges=false;
uniform bool jump_fire = false;
varying vec2 world;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);}
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1)).xz;}
void fragment(){
 vec3 aggregate=texture(asphalt_albedo,world*.25).rgb;
 float grain=dot(aggregate,vec3(.2126,.7152,.0722));
 vec3 color=mix(vec3(.075,.080,.083),clamp(aggregate,vec3(.035),vec3(.18)),.55);
 // Continuous Portuguese pavement replaces the former thin white edge line.
 float promenade=max(1.-step(.105,UV.x),step(.895,UV.x));
 float across=clamp(min(UV.x,1.-UV.x)/.105,0.,1.);
 float wave=sin(UV.y*1.85+sin(across*6.28318)*2.25);
 float mosaic_white=smoothstep(-.08,.08,wave);
 vec3 mosaic=mix(vec3(.035,.042,.052),vec3(.78,.76,.69),mosaic_white);
 float joints=max(smoothstep(.94,.99,abs(fract(UV.y*.65)*2.-1.)),smoothstep(.94,.99,abs(fract(across*5.)*2.-1.)));
 mosaic=mix(mosaic,mosaic*.72,joints*.18);
 float dash=step(.492,UV.x)*step(UV.x,.508)*step(.4,fract(UV.y/12.));
 float paint=dash;
 color=mix(color,vec3(.66,.65,.59),paint);
 vec2 volcanic_uv=world*.12;
 float cracks=noise(volcanic_uv*2.2+noise(volcanic_uv)*3.0);
 float fissure=1.0-smoothstep(.035,.105,abs(cracks-.5));
 vec3 basalt=vec3(.095,.105,.112)*(0.72+noise(volcanic_uv*.65)*.55);
 vec3 lava=vec3(1.0,.16,.025)*(0.45+noise(volcanic_uv*1.6)*.9);
 vec3 volcanic_edge=mix(basalt,lava,fissure*.72);
 color=mix(color,mix(mosaic,volcanic_edge,float(volcanic_edges)),promenade);
 float patches=noise(world*.10)*.65+noise(world*.033+31.)*.35;
 float wheel_tracks=exp(-pow((UV.x-.28)*18.,2.))+exp(-pow((UV.x-.72)*18.,2.));
 float puddles=smoothstep(.54,.72,patches)*(1.-wheel_tracks*.55);
 float water=wetness*puddles;
 ALBEDO=color*mix(1.,.66,wetness)*mix(1.,.82,water);
 if(night) ALBEDO*=mix(.58,.72,promenade);
 float dry_rough=clamp(.88+grain*.12,.86,.96);
 float damp_rough=mix(.49,.14,puddles);
 float promenade_rough=mix(.75,.18,wetness);
 ROUGHNESS=mix(mix(dry_rough,.68,paint),damp_rough,wetness);
 ROUGHNESS=mix(ROUGHNESS,promenade_rough,promenade);
 SPECULAR=mix(.35,.5,wetness);
 EMISSION=night ? mix(mosaic,volcanic_edge,float(volcanic_edges))*promenade*.025 : volcanic_edge*fissure*promenade*float(volcanic_edges)*.32;
 if (jump_fire) {
  float coverage = smoothstep(-244.0, -232.0, world.x)
    * (1.0 - smoothstep(0.0, 12.0, world.x))
    * (1.0 - smoothstep(12.0, 14.0, abs(world.y - 216.0)));
  float fracture = abs(noise(world * 0.55 + noise(world * 0.19) * 2.0) - 0.5);
  float glow = 1.0 - smoothstep(0.014, 0.049 + min(fwidth(fracture), 0.04), fracture);
  vec3 crust = mix(vec3(0.033, 0.013, 0.009), vec3(0.14, 0.073, 0.043), noise(world * 1.4));
  vec3 molten = vec3(1.0, 0.158, 0.012);
  float stripe = (1.0 - smoothstep(0.08, 0.14, abs(world.y - 216.0))) * step(0.4, fract(world.x / 12.0));
  ALBEDO = mix(ALBEDO, mix(mix(crust, molten * 0.64, glow), vec3(0.68, 0.65, 0.58), stripe), coverage);
  EMISSION = mix(EMISSION, molten * glow * 0.45 * (1.0 - stripe), coverage);
 }
 NORMAL_MAP=texture(asphalt_normal,world*.25).rgb;
 NORMAL_MAP_DEPTH=mix(.18,.09,wetness)*(1.-water*.70);
}
