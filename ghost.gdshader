shader_type spatial;
render_mode unshaded, cull_back, depth_prepass_alpha;
void fragment() {
	float edge=pow(1.0-max(0.,dot(normalize(NORMAL),normalize(VIEW))),1.5);
	ALBEDO=mix(vec3(.02,.45,.94),vec3(.46,1.,1.),edge);
	ALPHA=.16+.45*edge;
}
