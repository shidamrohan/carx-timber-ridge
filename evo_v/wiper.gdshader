shader_type spatial;
render_mode cull_disabled;
uniform float sweep;
void vertex(){
	// Series II Shell coordinates. Move only the raised rubber strips above the cowl.
	vec3 v=VERTEX;
	float x=v.x;
	float r=x*x;
	float dy=v.y-(.9625-.041*r);
	float dz=v.z-(-.948+.177*r);
	if(abs(x)<.676 && abs(dy)<.013 && abs(dz)<.015){
		float pivot=x>.061?.672:.035;
		float reach=pivot-x;
		float nx=pivot-reach*cos(sweep);
		float t=.075+reach*sin(sweep)/.787;
		float u=nx/mix(.765,.597,t);
		float height=mix(.921-.023*u*u,1.367-.033*u*u,t);
		float depth=mix(-.991+.104*u*u,-.347,t)-.026*sin(PI*t);
		VERTEX=vec3(nx,height+.012+dy,depth-.009+dz);
	}
}
void fragment(){
	ALBEDO=vec3(.019,.023,.027);
	ROUGHNESS=.47;
}
