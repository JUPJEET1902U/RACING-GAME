shader_type spatial;
render_mode cull_disabled;
uniform sampler2D masonry : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D weather : filter_linear_mipmap, repeat_enable;

varying vec2 projected;
void vertex() {
	vec3 n = abs(NORMAL);
	vec2 plane = n.y > .75 ? VERTEX.xz : vec2(n.x > n.z ? VERTEX.z : VERTEX.x, -VERTEX.y);
	projected = plane * .24;
}
void fragment() {
	// Alpha encodes the finish on each face, from beacon to metal, plaster, and masonry.
	float stone = smoothstep(.86, .98, COLOR.a);
	vec3 mineral = texture(masonry, projected).rgb;
	vec3 streak = texture(weather, projected * vec2(1.46, .32)).rgb;
	vec3 tint = COLOR.rgb * mix(vec3(1.), mineral * 1.72, stone);
	ALBEDO = tint * (1.0 + (streak.r - .5) * .36 + (streak.b - .5) * .19);
	ROUGHNESS = clamp(COLOR.a + .08 * (streak.g - .5), .38, .91);
	METALLIC = (1.0 - step(.67, COLOR.a)) * .46;
	EMISSION = (1.0 - step(.25, COLOR.a)) * COLOR.rgb * 1.1;
}
