shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform sampler2D weather : filter_linear_mipmap, repeat_enable;
varying vec3 pos;
void vertex(){pos=VERTEX;}
void fragment(){
	float dist=distance(pos,CAMERA_POSITION_WORLD);
	vec2 uv=pos.xz;
	vec3 swell=texture(weather,uv*.008+vec2(.004,-.002)*TIME).rgb;
	vec3 ripple=texture(weather,uv*vec2(.041,.084)+vec2(-.008,.019)*TIME+swell.r*.048).rgb;
	float depth=clamp(dist*.0028+.26*swell.g+.11*swell.r-.13,0.,1.);
	vec3 c=mix(vec3(.045,.777,.751),vec3(.035,.326,.584),depth);
	float wave=dot(ripple-.5,vec3(.36,.47,.24));
	float foam=smoothstep(.134,.265,wave);
	c+=vec3(.67,.92,1.)*(wave*.42+.59*foam)*(1.-smoothstep(90.,415.,dist));
	ALBEDO=mix(c,vec3(.652,.815,.91),smoothstep(275.,1450.,dist));
}
