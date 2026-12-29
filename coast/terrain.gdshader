shader_type spatial;
render_mode cull_disabled;
uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_nr : filter_linear_mipmap, repeat_enable;
uniform sampler2D soil : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_nr : filter_linear_mipmap, repeat_enable;
uniform sampler2D grass : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grass_nr : filter_linear_mipmap, repeat_enable;
uniform sampler2D wall : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall_nr : filter_linear_mipmap, repeat_enable;
uniform sampler2D weather : filter_linear_mipmap, repeat_enable;
uniform bool is_crag=false;
varying vec3 world;
varying vec3 outward;
void vertex() {
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	outward=normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment(){
	vec3 n=normalize(outward);
	vec3 w=n*n;
	w*=w;
	w/=max(w.x+w.y+w.z,.001);
	vec2 p=world.xz;
	vec3 cloud=texture(weather,(p+world.y*vec2(.31,.57))*.022).rgb;
	vec3 detail=texture(weather,p*.138).rgb;
	vec2 warp=(cloud.xy-.5)*.13;
	vec3 diffuse;
	vec3 packed;
	vec3 axis=normalize(vec3(abs(n.z)+.01,0.,abs(n.x)));
	if (!is_crag && COLOR.r>.9) {
		// Use distance along the terrace and course height for coursed stone.
		vec2 uv=UV*vec2(.36,-.36);
		diffuse=texture(wall,uv).rgb;
		packed=texture(wall_nr,uv).rgb;
		diffuse*=.70+.32*cloud.g;
	} else {
		float slope=1.-smoothstep(.49,.87,n.y);
		float rockiness=is_crag ? 1. : max(slope,COLOR.b);
		float coverage=smoothstep(.21,.75,cloud.g+detail.b*.41-COLOR.g);
		vec3 rock=vec3(0.);
		vec3 mineral=vec3(0.);
		if (rockiness>.001){
			vec3 q=world*.126;
			q.y=-q.y+.093*q.z+.081*q.x;
			rock=texture(stone,q.zy+warp).rgb*w.x+texture(stone,q.xz+warp).rgb*w.y+texture(stone,q.xy+warp).rgb*w.z;
			mineral=texture(stone_nr,q.zy+warp).rgb*w.x+texture(stone_nr,q.xz+warp).rgb*w.y+texture(stone_nr,q.xy+warp).rgb*w.z;
			rock*=vec3(.93,.83,.71)*(.66+.37*cloud.g+.19*detail.b);
			float moss=smoothstep(.22,.82,n.y)*smoothstep(.51,.68,cloud.g*.63+detail.g*.37);
			rock=mix(rock,rock*vec3(.48,.68,.29),moss);
			rock*=.63+.37*smoothstep(.05,3.,world.y+detail.g*.7);
		}
		if (rockiness<.999){
			vec3 gravel=texture(soil,p*.46).rgb;
			vec3 leaves=texture(grass,p*.37+warp).rgb*vec3(.93,1.01,.68);
			vec3 base=mix(gravel,leaves,coverage)*(.74+cloud.r*.44);
			vec3 ground=mix(texture(soil_nr,p*.46).rgb,texture(grass_nr,p*.37+warp).rgb,coverage);
			diffuse=mix(base,rock,rockiness);
			packed=mix(ground,mineral,rockiness);
		} else {
			diffuse=rock;
			packed=mineral;
		}
	}
	vec3 tangent=normalize(cross(abs(n.y)>.85 ? vec3(0.,0.,1.) : vec3(0.,1.,0.),n));
	vec3 bump=tangent*(packed.r-.5)+cross(n,tangent)*(packed.g-.5);
	NORMAL=normalize(mat3(VIEW_MATRIX)*(n+bump*.78));
	ALBEDO=diffuse;
	ROUGHNESS=clamp(packed.b,.62,.97);
	SPECULAR=.19;
}
