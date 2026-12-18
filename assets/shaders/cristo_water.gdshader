shader_type spatial;
uniform float wetness=0.;
uniform bool night=false;
uniform sampler2D terrain_height : filter_linear, repeat_disable;
uniform float terrain_grid_size=256.;
varying vec2 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1)).xz;}
void fragment(){
 vec2 terrain_uv=(world-vec2(-832.,-650.))/1664.;
 // Texel centres correspond exactly to the terrain vertices, including its edges.
 vec2 sample_uv=(terrain_uv*terrain_grid_size+.5)/(terrain_grid_size+1.);
 float in_bounds=step(0.,terrain_uv.x)*step(terrain_uv.x,1.)*step(0.,terrain_uv.y)*step(terrain_uv.y,1.);
 float ground=mix(-60.,texture(terrain_height,sample_uv).r,in_bounds);
 float depth=max(0.,-3.-ground);
 float shallows=1.-smoothstep(1.5,22.,depth);
 float swell=sin(world.x*.065+world.y*.10-TIME*.8);
 vec3 sea=mix(vec3(.023,.064,.092),vec3(.065,.24,.22),shallows);
	if(night) sea=mix(sea,vec3(.014,.034,.075),.65);
 sea+=swell*.003;
 float breaker=(.5+.5*sin(depth*3.-TIME*1.3+sin(world.x*.06)));
 float foam=(1.-smoothstep(.1,1.1,depth))*smoothstep(.01,.13,depth)*smoothstep(.45,.85,breaker)*.48;
 ALBEDO=mix(sea,vec3(.60,.66,.61),foam)*mix(1.,.74,wetness);
 ROUGHNESS=mix(.28,.38,wetness)+foam*.15;
 SPECULAR=.5;
 float wave_detail=mix(.18,1.,1.-smoothstep(120.,900.,length(VERTEX)));
 float ripple_x=sin(world.x*.18+world.y*.11-TIME*.65)+sin(world.x*.29-world.y*.23+TIME*.41)*.35;
 float ripple_y=cos(world.y*.16-world.x*.07-TIME*.45)+sin(world.x*.21+world.y*.31-TIME*.53)*.35;
 NORMAL_MAP=vec3(.5+ripple_x*.033*wave_detail,.5+ripple_y*.027*wave_detail,1.);
 NORMAL_MAP_DEPTH=mix(.55,.75,wetness);
}
