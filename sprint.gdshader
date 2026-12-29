shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
varying float rubber;
void vertex() {
	rubber=smoothstep(4.0,6.6,abs(UV.x))*.04;
}
void fragment() {
	float lane=.5+.5*cos((UV.x+.4*sin(UV.y*.053))*3.14);
	vec3 road=vec3(.22,.245,.274)+rubber-.046*lane*lane;
	ALBEDO=mix(road,vec3(.60,.76,.85),smoothstep(0.,550.,length(VERTEX)));
}
