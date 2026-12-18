shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform sampler2D panorama : source_color,filter_linear_mipmap,repeat_disable;
uniform float wetness=0.;
uniform bool night=false;
void fragment(){
 vec3 c=texture(panorama,UV).rgb;
 // A mild contrast lift retains dark vegetation instead of clipping it flat.
 c=max(vec3(0.),(c-vec3(.18))*1.08+vec3(.18));
 float l=dot(c,vec3(.2126,.7152,.0722));
 c=mix(c,vec3(l)*vec3(.88,.94,1.),wetness*.65);
 ALBEDO=c*mix(.89,.62,wetness);
 ALPHA=smoothstep(.17,.33,UV.y)*(1.-smoothstep(.87,1.,UV.y))*smoothstep(0.,.08,UV.x)*(1.-smoothstep(.92,1.,UV.x));
}
