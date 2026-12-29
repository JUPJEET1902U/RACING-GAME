shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

uniform sampler2D masonry : filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 facade;

void vertex() {
    // The house kit is authored in linear space. Its diffuse tint also
    // carries the hand-placed cavity shading under balconies and cornices.
    facade = pow(COLOR.rgb, vec3(.454545));
}

void fragment() {
    float zone = floor(UV2.x * 4.0);
    vec2 cell = vec2(mod(zone,2.0),floor(zone*.5));
    vec2 uv = (cell + .008 + .984 * fract(UV)) * .5;
    vec4 surface = textureGrad(masonry, uv, dFdx(UV)*.492, dFdy(UV)*.492);
    NORMAL_MAP = vec3(surface.xy,1.0);
    NORMAL_MAP_DEPTH = .69;
    ROUGHNESS = surface.b;
    ALBEDO = facade * surface.a * 1.03;
    SPECULAR = .26;
}
