shader_type spatial;
render_mode cull_disabled;
uniform vec4 vehicle;
void vertex(){
	vec3 root=MODEL_MATRIX[3].xyz;
	vec2 rel=root.xz-vehicle.xy;
	vec2 d=abs(vec2(dot(rel,vehicle.zw),dot(rel,vec2(-vehicle.w,vehicle.z))))-vec2(2.45,1.45);
	float fade=smoothstep(0.,.62,length(max(d,vec2(0.))))*(1.-smoothstep(27.,51.,distance(CAMERA_POSITION_WORLD,root)));
	VERTEX.xz+=vec2(.14,.08)*VERTEX.y*sin(root.x*.37+root.z*.22+TIME*1.9);
	VERTEX.y=mix(-.22,VERTEX.y,fade);
}
void fragment(){
	NORMAL=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
	ALBEDO=COLOR.rgb;
	EMISSION=COLOR.rgb*.11;
	SPECULAR=.08;
	ROUGHNESS=.89;
}
