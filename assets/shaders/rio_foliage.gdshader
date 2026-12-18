shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D foliage : source_color,filter_linear_mipmap_anisotropic;
uniform float wetness=0.;
varying vec3 tint;
void vertex(){
 tint=COLOR.rgb;
 float sx=length(MODEL_MATRIX[0].xyz),sy=length(MODEL_MATRIX[1].xyz);
 vec3 right=normalize(vec3(INV_VIEW_MATRIX[0].x,0.,INV_VIEW_MATRIX[0].z));
 vec3 up=vec3(0.,1.,0.);
 mat4 facing=mat4(vec4(right*sx,0.),vec4(up*sy,0.),vec4(normalize(cross(right,up)),0.),MODEL_MATRIX[3]);
 MODELVIEW_MATRIX=VIEW_MATRIX*facing;
}
void fragment(){vec4 c=texture(foliage,UV);ALBEDO=c.rgb*tint*mix(.55,.43,wetness)*vec3(.88,.94,.86);ALPHA=c.a;ALPHA_SCISSOR_THRESHOLD=.30;}
