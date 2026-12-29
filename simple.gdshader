shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
varying vec3 color;
void vertex() {
	vec3 norm=normalize(mat3(MODEL_MATRIX)*NORMAL);
	vec3 loc=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	vec3 base=COLOR.rgb*(vec3(0.48,0.555,0.65)+vec3(.64,.595,.49)*max(dot(norm,normalize(vec3(.67,.94,.55))),0.0));
	color=mix(base,vec3(.66,.815,.94),smoothstep(0.,640.,distance(loc,CAMERA_POSITION_WORLD)));
}
void fragment(){ALBEDO=color;}
