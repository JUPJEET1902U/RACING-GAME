shader_type spatial;
render_mode unshaded,fog_disabled;
uniform vec3 paint : source_color;
uniform bool trim;
varying vec3 tint;
void vertex(){
	vec3 normal=normalize(mat3(MODEL_MATRIX)*NORMAL);
	vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 view=normalize(CAMERA_POSITION_WORLD-world);
	vec3 bounce=reflect(-view,normal);
	vec3 sun=normalize(vec3(.67,.94,.55));
	float light=clamp(.66 + .35*dot(normal,sun)+.16*normal.y,.47,1.25);
	vec3 base=trim ? COLOR.rgb : paint;
	float edge=pow(1.-max(dot(normal,view),0.),3.);
	float sky=smoothstep(.0,.68,bounce.y);
	vec3 reflection=vec3(.45,.74,1.)*(.19*sky+edge*.30)+vec3(.69)*pow(max(dot(bounce,sun),0.),23.);
	tint=base*light+reflection;
}
void fragment(){ ALBEDO=tint; }
