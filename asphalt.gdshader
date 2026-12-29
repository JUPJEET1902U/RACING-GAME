shader_type spatial;
render_mode cull_disabled;
varying vec3 loc;
float grain(vec2 p){
	vec3 p3=fract(vec3(p.xyx)*.1031);
	p3+=dot(p3,p3.yzx+33.33);
	return fract((p3.x+p3.y)*p3.z);
}
void vertex(){loc=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	float d = distance(loc,CAMERA_POSITION_WORLD);
	float x=UV.x+0.4*sin(UV.y*.053);
	float g=(grain(floor(loc.xz*190.))-.5)*.064+(grain(floor(loc.xz*47.))-.5)*.043;
	float wear=pow(0.5+0.5*cos(x*3.14),3.0)*.045;
	float rubber=smoothstep(4.,6.8,abs(UV.x))*.035-wear;
	float rough = (grain(floor(UV*vec2(10.,.32)))-.5)*.024;
	ALBEDO=vec3(.235,.252,.28)+rubber+(rough+g)*(1.0-smoothstep(4.,29.,d));
	ROUGHNESS=.86;
	SPECULAR=.23;
}
