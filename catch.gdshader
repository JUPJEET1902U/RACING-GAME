shader_type spatial;
render_mode unshaded,cull_disabled;
void fragment(){
	vec2 cell=vec2(UV.x+UV.y,UV.x-UV.y)*6.5;
	vec2 w=fwidth(cell);
	if(max(w.x,w.y)>.44 || min(abs(fract(cell.x)-.5),abs(fract(cell.y)-.5))>.034){ discard; }
	ALBEDO=vec3(.31,.34,.36);
}
