shader_type sky;
uniform sampler2D weather : filter_linear_mipmap, repeat_enable;
void sky(){
	float h=max(0.,EYEDIR.y);
	vec3 sky=mix(vec3(.923,.934,.924),vec3(.22,.648,.935),1.-exp(-6.*h));
	sky=mix(sky,vec3(.03,.262,.59),smoothstep(.13,.85,h));
	float sun=max(0.,dot(EYEDIR,normalize(vec3(.45,.86,.4))));
	vec2 uv=EYEDIR.xz/max(.09,h)*vec2(.088,.124);
	vec3 field=texture(weather,uv).rgb;
	float vapor=dot(field,vec3(.56,.29,.15));
	float cover=smoothstep(.51,.677,vapor)*smoothstep(.09,.22,h)*(1.-smoothstep(.38,.69,h));
	sky=mix(sky,vec3(.959,.971,.985)+.12*(field.b-.5),cover*.89);
	COLOR=sky+vec3(1.,.86,.63)*(.21*pow(sun,7.)+.58*pow(sun,160.)+1.9*pow(sun,1500.));
}
