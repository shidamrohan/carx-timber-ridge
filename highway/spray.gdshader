shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform bool mist;
uniform vec3 lamp_left;
uniform vec3 lamp_right;
uniform float tail;
varying float glow;
void vertex(){
	vec3 p=MODEL_MATRIX[3].xyz;
	glow=tail*(1.-smoothstep(.28,2.65,min(distance(p,lamp_left),distance(p,lamp_right))));
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
	VERTEX*=length(MODEL_MATRIX[0].xyz);
}
void fragment(){
	float r=length(UV-.5)*2.;
	float falloff=mist?pow(max(0.,1.-r*r),3.):1.-smoothstep(.55,1.,r);
	ALBEDO=vec3(.35,.4,.48);
	EMISSION=vec3(.16,.19,.24)+vec3(.94,.017,.006)*glow;
	ALPHA=COLOR.a*falloff*(mist?.115:.74);
}
