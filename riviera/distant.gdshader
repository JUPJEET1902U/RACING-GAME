shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 baked;
void vertex() {
    vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
    float sun = max(0.,dot(n,normalize(vec3(.45,.86,.4))));
    vec3 ambient = vec3(.54,.59,.69) + sun * vec3(.58,.55,.45);
    baked = sqrt(COLOR.rgb) * ambient;
}
void fragment() {
    ALBEDO = baked;
}
