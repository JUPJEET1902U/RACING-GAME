shader_type spatial;
render_mode cull_disabled,unshaded,fog_disabled;
uniform sampler2D weather : filter_linear_mipmap, repeat_enable;
varying vec3 loc;
varying float mist;
void vertex(){
	loc=VERTEX;
	mist=clamp(.18+COLOR.r*.19+distance(loc,CAMERA_POSITION_WORLD)*.00046,.19,.92);
}
void fragment(){
	vec2 uv=vec2(loc.x*.76+loc.z*.69+loc.y*.43,loc.y*.61+loc.x*.09-loc.z*.17);
	vec3 weathering=texture(weather,uv*.0026).rgb;
	float f=dot(weathering,vec3(.59,.25,.16));
	float rock=smoothstep(.44,.67,f+loc.y*.00063);
	vec3 tint=mix(vec3(.096,.263,.222),vec3(.335,.361,.347),rock);
	vec3 normal=normalize(cross(dFdx(loc),dFdy(loc)));
	tint*=.55+.32*weathering.g+.19*weathering.b+.27*max(dot(normal,vec3(.45,.86,.4)),0.);
	vec3 haze=mix(vec3(.53,.707,.86),vec3(.77,.843,.899),1.-smoothstep(0.,180.,loc.y));
	ALBEDO=mix(tint,haze,mist);
}
