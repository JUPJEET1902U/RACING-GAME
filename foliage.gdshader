shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform float breeze = 1.0;
varying float cutoff;

void vertex() {
    vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    float d = distance(CAMERA_POSITION_WORLD, p);
    float phase = TIME * 1.3 + p.x * .6 + p.z * .38;
    float sway = sin(phase) + .3 * sin(phase * 2.9);
    VERTEX.x += breeze * COLOR.a * sway * .058;
    cutoff = mix(.50, .22, smoothstep(20., 175., d));
}

void fragment() {
    vec4 foliage = texture(atlas, UV);
    ALPHA_SCISSOR_THRESHOLD = cutoff;
    ALPHA = foliage.a;
    ALBEDO = foliage.rgb * COLOR.rgb;
    ROUGHNESS = .92;
    // Two-sided leaflets scatter light through the crown.
    EMISSION = ALBEDO * .087;
}
