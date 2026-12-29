shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform sampler2D stone : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D soil : source_color,filter_linear_mipmap,repeat_enable;
uniform bool is_crag=false;
varying vec3 world;
varying vec3 light;
varying float steep;
varying float haze;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	light=vec3(.53,.58,.64)+vec3(.54,.49,.42)*max(0.,dot(n,normalize(vec3(.45,.86,.4))));
	steep=is_crag ? 1. : max(1.-smoothstep(.49,.88,n.y),COLOR.b);
	haze=smoothstep(0.,580.,distance(world,CAMERA_POSITION_WORLD));
}
void fragment(){
	vec2 uv=vec2(world.x*.19+world.z*.11,-world.y*.15+.06*world.z);
	vec3 rock=texture(stone,uv).rgb*vec3(.90,.82,.74);
	vec3 ground=texture(soil,world.xz*.36).rgb*mix(vec3(.67,.83,.43),vec3(1.),COLOR.g);
	ALBEDO=mix(mix(ground,rock,steep)*light,vec3(.64,.80,.9),haze*.84);
}
