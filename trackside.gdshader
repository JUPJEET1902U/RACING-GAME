shader_type spatial;
render_mode cull_disabled;
uniform sampler2D weather : filter_linear_mipmap,repeat_enable;
varying vec3 pos;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 uv=vec2(pos.x+pos.z*.71,.79*pos.y-.35*pos.x+.33*pos.z);
	vec3 grain=texture(weather,uv*.15).rgb-.5;
	vec3 coarse=texture(weather,uv*.031).rgb-.5;
	ALBEDO = COLOR.rgb*(.91+grain.g*.14+grain.b*.26+coarse.r*.19+coarse.g*.15);
	ROUGHNESS=clamp(.68+.46*coarse.b,.42,.91);
	SPECULAR=.28;
}
