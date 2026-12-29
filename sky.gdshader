shader_type sky;
void sky(){
	float y = max(0.0,EYEDIR.y);
	vec3 c = mix(vec3(0.90,0.949,1.), vec3(.075,.56,.94), 1.0-exp(-9.0*y));
	c=mix(c,vec3(.026,.238,.61),smoothstep(.08,.84,y));
	float a=max(0.0,dot(EYEDIR,normalize(vec3(-0.83,0.44,-0.35))));
	COLOR=c+vec3(1.,.9,.64)*(.30*pow(a,10.)+.46*pow(a,180.)+2.0*pow(a,1700.));
}
