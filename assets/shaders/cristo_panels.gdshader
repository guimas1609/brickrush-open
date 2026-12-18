shader_type spatial;
render_mode cull_disabled;
varying vec3 stone_position;
void vertex(){stone_position=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float hash(vec3 p){return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453);}
float noise3(vec3 p){vec3 i=floor(p);vec3 f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);}
void fragment(){
 float cloud=noise3(stone_position*.65);
 float grain=noise3(stone_position*35.);
 // Small stone panels: quiet joints, never a dark wireframe over the sculpture.
 vec2 cell=stone_position.xy/vec2(1.25,1.65);
 cell.x+=mod(floor(cell.y),2.)*.5;
 vec2 d=min(fract(cell),1.-fract(cell));
 float joint=1.-smoothstep(.003,.012,min(d.x,d.y));
 float aging=noise3(stone_position*2.3)*.015;
 ALBEDO=mix(vec3(.32,.345,.33),vec3(.40,.415,.385),cloud)*(.98+grain*.025)-aging-joint*.012;
 ROUGHNESS=.83+grain*.07;
 SPECULAR=.24;
 // Grain affects diffuse and roughness only; no tangent-space normal without mesh tangents.
}
