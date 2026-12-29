shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float circuit_length = 2733.0;

void fragment() {
	float fleck = texture(grain, vec2(UV.x * .5, UV.y * (1366.0 / circuit_length))).b;
	float contact = abs(abs(UV.x - (COLOR.r - .5) * 10.0) - .87);
	float rubber = (1.0 - smoothstep(.02, .85, contact)) * (.025 + COLOR.b * .024);
	rubber += (1.0 - smoothstep(.04, .29, contact)) * COLOR.g * .066;
	float dust = smoothstep(5.0, 7.8, abs(UV.x)) * .052;
	vec3 road = vec3(.235, .25, .272) + dust - rubber + (fleck - .475) * .216;
	ALBEDO = mix(road, vec3(.60, .76, .85), smoothstep(0., 550., length(VERTEX)));
}
