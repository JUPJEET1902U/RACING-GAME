shader_type spatial;
render_mode cull_disabled,unshaded,fog_disabled;
uniform sampler2D weather : filter_linear_mipmap, repeat_enable;
varying vec3 loc;
varying float mist;
void vertex(){
	loc=VERTEX;
	mist=clamp(.12+COLOR.r*.26+distance(loc,CAMERA_POSITION_WORLD)*.00048,.19,.93);
}
void fragment(){
	vec2 uv=vec2(loc.x+loc.z*.67,loc.y*.59+loc.x*.27-loc.z*.44);
	vec3 weathering=texture(weather,uv*.0026).rgb;
	float f=dot(weathering,vec3(.59,.25,.16));
	float rock=smoothstep(.44,.67,f+loc.y*.00063);
	vec3 tint=mix(vec3(.095,.233,.206),vec3(.43,.424,.397),rock);
	tint*=.71+.47*weathering.g+.19*weathering.b;
	vec3 haze=mix(vec3(.53,.707,.86),vec3(.77,.843,.899),1.-smoothstep(0.,180.,loc.y));
	ALBEDO=mix(tint,haze,mist);
}
