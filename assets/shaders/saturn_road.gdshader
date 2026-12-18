shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
void fragment() {
 float section = UV.y / 420.0;
 float elevated = smoothstep(.28,.49,section) * (1.0-smoothstep(.67,.90,section));
 vec2 cell=fract(UV*vec2(6.0,2.0));
 float seam=max(1.0-smoothstep(.003,.015,min(cell.x,1.0-cell.x)),1.0-smoothstep(.003,.02,min(cell.y,1.0-cell.y)));
 float n=fract(sin(dot(floor(UV*vec2(350.0,400.0)),vec2(12.9898,78.233)))*43758.5453);
 float panels=fract(sin(dot(floor(UV*vec2(6.0,2.0)),vec2(12.9898,78.233)))*43758.5453);
 vec3 metal=mix(vec3(.075,.10,.13),vec3(.13,.16,.19),panels*.25+n*.08);
 vec3 ice=mix(vec3(.24,.27,.29),vec3(.36,.37,.35),panels*.22+n*.10);
 float tire=(1.0-smoothstep(.012,.045,abs(fract(UV.x*2.0)-.34)))*.035;
 float line_distance = min(abs(UV.x-.3333),abs(UV.x-.6667));
 float line = 1.0-smoothstep(.0025,.0045,line_distance);
 float dash = smoothstep(.05,.12,fract(UV.y*.5)) * (1.0-smoothstep(.45,.52,fract(UV.y*.5)));
 vec3 road = mix(ice,metal,elevated)-seam*.035-tire;
 ALBEDO=mix(road, mix(vec3(.68,.70,.65),vec3(.35,.67,.75),elevated), line*dash*.72);
 METALLIC=mix(.08,.3,elevated); ROUGHNESS=mix(.9,.76,elevated);
}
