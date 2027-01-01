shader_type spatial;
render_mode cull_disabled, blend_mix;
uniform bool rear;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
	vec2 uv=p.xy*vec2(115.,144.);
	vec2 detail=1.-smoothstep(vec2(.13),vec2(.78),fwidth(uv));
	vec2 rib=sin(uv*TAU)*detail;
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(.047*rib.x,.024*rib.y,0.));
	float rim=pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),3.);
	float shade=smoothstep(.55,.84,p.y);
	ALBEDO=rear?mix(vec3(.12,.012,.02),vec3(.045,.018,.027),shade):vec3(.14,.175,.19);
	SPECULAR=.78;
	ROUGHNESS=.21;
	ALPHA=(rear?.37:.29)+.24*rim+.034*rib.y;
}
