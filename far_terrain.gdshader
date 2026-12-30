shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D heights : filter_nearest, repeat_disable;
varying vec3 tint;
void vertex(){
	vec2 uv=VERTEX.xz/16650.+.5;
	float y=textureLod(heights,uv,0.).r;
	float east=textureLod(heights,uv+vec2(.0024,0.),0.).r;
	float south=textureLod(heights,uv+vec2(0.,.0024),0.).r;
	vec3 n=normalize(vec3(y-east,40.,y-south));
	float d=distance(VERTEX.xz,CAMERA_POSITION_WORLD.xz);
	VERTEX.y=y-mix(580.,5.,smoothstep(970.,1430.,d));
	vec3 grass=mix(vec3(.25,.32,.17),vec3(.54,.435,.31),smoothstep(1300.,3350.,VERTEX.x));
	tint=mix(grass,vec3(.38,.37,.33),max(1.-smoothstep(.58,.88,n.y),smoothstep(180.,300.,y)));
	tint*=.72+.32*dot(n,normalize(vec3(.85,.42,.28)));
}
void fragment(){
	ALBEDO=tint;
	ALPHA=1.-smoothstep(1890.,4000.,length(VERTEX));
}
