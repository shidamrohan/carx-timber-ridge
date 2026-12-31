shader_type spatial;
render_mode cull_disabled;
void vertex(){
	float seed=MODEL_MATRIX[3].x*.12;
	float t=TIME*.155+seed;
	float beat=sin(TIME*12.+seed)*smoothstep(-.25,.38,sin(TIME*1.7+seed));
	float reach=abs(VERTEX.x);
	VERTEX.y+=reach*(.19+.63*beat)-.32*max(0.,reach-.54);
	VERTEX.x*=1.-.17*beat*beat;
	VERTEX.xz=mat2(vec2(cos(t),sin(t)),vec2(-sin(t),cos(t)))*VERTEX.xz;
	VERTEX+=vec3(56.*cos(t),3.*sin(t*2.+seed),56.*sin(t));
}
void fragment(){
	ALBEDO=vec3(.085,.074,.068);
	ROUGHNESS=1.;
}
