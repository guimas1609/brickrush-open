shader_type sky;
render_mode use_debanding;

uniform bool night = false;
uniform sampler2D panorama : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D desert_horizon : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 celestial_direction = vec3(-0.5, 0.22, 0.7);
uniform vec4 zenith : source_color = vec4(0.22, 0.31, 0.51, 1.0);
uniform vec4 horizon : source_color = vec4(0.96, 0.63, 0.38, 1.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1,311.7)))*43758.5453); }
void sky() {
 vec3 dir=normalize(EYEDIR);
 float elevation=asin(clamp(dir.y,-1.0,1.0));
 float u=fract(atan(dir.x,dir.z)/TAU+0.3056);
 float v=clamp(.34-elevation*.30,.001,.34);
 vec3 plate=texture(panorama,vec2(u,v)).rgb;
 float seam=1.0-smoothstep(0.0,.025,min(u,1.0-u));
 plate=mix(plate,texture(panorama,vec2(1.0-u,v)).rgb,seam*.5);
 vec3 col=plate*.92;
 // Mirror two half-turns to correct the panoramic plate's stretched aspect.
 // The mirrored endpoints meet continuously when the camera turns.
 float terrain_u=1.0-abs(2.0*u-1.0);
 vec2 terrain_uv=vec2(terrain_u,clamp(.82-elevation*1.8,.001,.999));
 vec4 terrain=texture(desert_horizon,terrain_uv);
 vec3 terrain_color=terrain.rgb*.70+vec3(.12,.08,.045);
 col=mix(col,terrain_color,pow(terrain.a,1.5)*smoothstep(.0,.025,elevation+.02));
 if(!night){
  float sun_dot=max(dot(dir,normalize(celestial_direction)),0.0);
  col+=vec3(2.8,1.7,.75)*smoothstep(.99993,.999965,sun_dot);
  col+=vec3(.18,.075,.015)*pow(sun_dot,80.0);
 }
 if(night){
  float l=dot(col,vec3(.2126,.7152,.0722));
  col=mix(vec3(l),col,.12)*vec3(.085,.13,.24);
  col=mix(col,mix(horizon.rgb,zenith.rgb,smoothstep(0.0,.7,dir.y)),smoothstep(.12,.35,dir.y)*.55);
  vec2 star_uv=SKY_COORDS*vec2(1900.0,950.0);
  vec2 cell=floor(star_uv);
  float star=step(.996,hash(cell))*step(.5,hash(cell+vec2(29,37)))*(1.0-smoothstep(0.0,.35,length(fract(star_uv)-.5)));
  col+=vec3(.65,.78,1.0)*star*smoothstep(.02,.2,dir.y);
  float facing=max(dot(dir,normalize(celestial_direction)),0.0);
  col+=vec3(1.2,1.35,1.6)*smoothstep(.99977,.99986,facing);
 }
 vec3 top=night ? zenith.rgb : texture(panorama,vec2(u,.03)).rgb*.92;
 col=mix(col,top,smoothstep(.95,1.5,elevation));
 COLOR=col;
}
