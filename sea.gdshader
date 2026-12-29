shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 loc;
void vertex(){
	loc=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 p=loc.xz;
	float d=distance(loc,CAMERA_POSITION_WORLD);
	float v=sin(0.21*p.x+p.y+TIME*1.7+cos(p.x*.9))*cos(p.x*.54-p.y*1.34+TIME)+sin(p.y*2.16+sin(p.x*.64)-TIME*.9)*.51;
	float tone=clamp(d*.0024+.065*v+.05*sin(p.x*.1+p.y*.075),0.,1.);
	vec3 c=mix(vec3(.04,.88,.806),vec3(.015,.35,.70),tone);
	c+=smoothstep(1.13,1.46,v)*.66*(1.-smoothstep(75.,425.,d));
	ALBEDO=mix(c,vec3(.47,.76,.90),smoothstep(400.,1600.,d));
}
