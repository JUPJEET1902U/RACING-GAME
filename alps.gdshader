shader_type spatial;
render_mode cull_disabled,unshaded,fog_disabled;
varying vec3 tint;
void vertex(){
	float d=length(VERTEX-CAMERA_POSITION_WORLD);
	float f=dot(NORMAL,normalize(vec3(-.4,-.75,-.5)));
	tint=mix(COLOR.rgb*vec3(.59,.74,.81)*(.79+f*.29),vec3(.57,.745,.9),smoothstep(-210.,1230.,d));
	tint=mix(tint,vec3(.78,.9,.98),.48*(1.0-smoothstep(0.,180.,VERTEX.y))*smoothstep(150.,950.,d));
}
void fragment(){ ALBEDO=tint; }
