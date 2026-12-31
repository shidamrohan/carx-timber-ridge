shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
void vertex(){POSITION=vec4(VERTEX.xy,1.,1.);}
vec3 view_pos(vec2 uv,mat4 inv){
	float z=textureLod(depth_map,uv,0.).r;
	vec4 p=inv*vec4(uv*2.-1.,mix(CLIP_SPACE_FAR,1.,z),1.);
	return p.xyz/p.w;
}
float obscurance(vec2 uv,vec3 p,vec3 n,float radius,vec2 scale,mat4 inv,float rotation){
	float sum=0.;
	// Fixed, symmetric quadrature avoids temporal grain.
	for(int i=0;i<2;i++){
		float a=float(i)*3.14159+rotation;
		vec2 step_uv=vec2(cos(a),sin(a))*radius*scale;
		for(int j=0;j<2;j++){
			vec3 delta=view_pos(uv+step_uv*(.21+.39*float(j)),inv)-p;
			float dist=length(delta);
			float facing=max(0.,dot(n,delta)/max(.001,dist)-.09);
			sum+=facing*(1.-smoothstep(radius*.32,radius,dist));
		}
	}
	return sum/4.;
}
void fragment(){
	vec2 uv=SCREEN_UV;
	vec3 p=view_pos(uv,INV_PROJECTION_MATRIX);
	vec3 n=normalize(cross(dFdx(p),dFdy(p)));
	if(dot(n,p)>0.)n=-n;
	vec3 rgb=textureLod(scene,uv,0.).rgb;
	float light=max(rgb.r,max(rgb.g,rgb.b));
	float amount=0.;
	if(-p.z<52. && light<.88 && textureLod(depth_map,uv,0.).r>.00001){
		vec2 scale=vec2(PROJECTION_MATRIX[0][0],abs(PROJECTION_MATRIX[1][1]))*.5/max(.7,-p.z);
		// Depth-aware cross blur of the occlusion only, preserving colour edges.
		float weights=0.;
		for(int i=0;i<5;i++){
			vec2 offset=vec2(float((i==1?1:0)-(i==2?1:0)),float((i==3?1:0)-(i==4?1:0)));
			vec2 at=uv+offset*1.5/VIEWPORT_SIZE;
			vec3 q=view_pos(at,INV_PROJECTION_MATRIX);
			float w=(i==0?2.:1.)*(1.-smoothstep(.04,.22,abs(q.z-p.z)));
			amount+=w*(obscurance(at,q,n,.5,scale,INV_PROJECTION_MATRIX,float(i)*.62832)*1.12+obscurance(at,q,n,3.,scale,INV_PROJECTION_MATRIX,float(i)*.62832)*.57);
			weights+=w;
		}
		amount=min(.24,amount/weights)*(1.-smoothstep(28.,52.,-p.z))*(1.-smoothstep(.54,.88,light));
	}
	ALBEDO=vec3(0.);
	ALPHA=amount;
}
