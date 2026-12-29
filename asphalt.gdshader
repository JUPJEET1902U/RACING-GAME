shader_type spatial;
render_mode cull_disabled;

uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear : filter_linear_mipmap, repeat_enable;
uniform float circuit_length = 2733.0;
uniform float wetness : hint_range(0.0, 1.0) = 0.0;

// UV in metres, across the lane and along the spline. Integer lap periods
// align the tile edges at the start line, including the secondary variation.
void fragment() {
	float lap = UV.y / circuit_length;
	vec4 aggregate = texture(grain, vec2(UV.x * .5, lap * 1366.0), -.62);
	vec3 mask = texture(wear, vec2(UV.x / 16.0 + .5, lap * 43.0)).rgb;
	vec3 weathering = texture(wear, vec2(-UV.x / 25.0, lap * 21.0) + vec2(.37, .19)).rgb;
	float coarse = mask.r * .58 + weathering.r * .42 - .5;
	float streak = mask.b * .68 + weathering.b * .32;
	float sealant = mask.g * smoothstep(.14, .68, weathering.r);

	// Two separate contact bands diffuse into the polished racing line.
	// Skids follow the entry to individual corners and fade into the apex.
	float x = UV.x - (COLOR.r - .5) * 10.0;
	float contact = abs(abs(x + coarse * .15) - .87);
	float scrub = 1.0 - smoothstep(.0, .79, contact);
	float skid = 1.0 - smoothstep(.045, .26 + .10 * weathering.b, contact);
	float base = 1.0 - smoothstep(.85, 2.9, abs(x));
	float dust = smoothstep(5.0, 7.8, abs(UV.x));
	float rubber = (base * .23 + scrub * .48) * (.42 + .58 * COLOR.b);
	rubber += COLOR.g * (.32 * scrub + .95 * skid);
	rubber *= .53 + .91 * streak;

	// Surface data is packed as linear masks. Keep the dry response separate
	// from the optional wetness control for a future weather material.
	float fleck = aggregate.b - .475;
	vec3 dry = vec3(.258, .269, .284) + fleck * .398 + coarse * .195;
	dry += vec3(.061, .051, .037) * dust - rubber * .082 - sealant * .123;
	ALBEDO = dry * (1.0 - wetness * .32);
	NORMAL_MAP = vec3(aggregate.rg, 1.0);
	NORMAL_MAP_DEPTH = (1.0 - .65 * sealant) * (1.0 - wetness * .68);
	float rough = aggregate.a + coarse * .26 - rubber * .09 - sealant * .24;
	ROUGHNESS = mix(clamp(rough, .48, .94), .24, wetness);
	SPECULAR = .26;
}
