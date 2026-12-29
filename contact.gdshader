shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
void fragment(){
	vec2 p=abs(UV-.5)*2.;
	float t=length(max(vec2(0.),p-vec2(.44,.62))*vec2(1.8,2.65));
	ALBEDO=vec3(.007,.011,.025);
	ALPHA=.87*(1.-smoothstep(.07,1.,t));
}
