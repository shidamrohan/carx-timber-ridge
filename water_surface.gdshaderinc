varying vec3 pos;
float hash2(vec2 p){
	vec3 a=fract(p.xyx*vec3(.1031,.11369,.13787));
	a+=dot(a,a.yzx+19.19);
	return fract((a.x+a.y)*a.z);
}
float value_noise(vec2 p){
	vec2 a=floor(p);
	vec2 b=fract(p);
	b=b*b*(3.-2.*b);
	return mix(mix(hash2(a),hash2(a+vec2(1.,0.)),b.x),mix(hash2(a+vec2(0.,1.)),hash2(a+1.),b.x),b.y);
}
void vertex(){
	pos=VERTEX;
	VERTEX.y+=.021*sin(pos.x*.87+pos.z*.6-TIME*1.75)+.013*cos(pos.z*1.42-TIME);
}
void fragment(){
	vec2 p=pos.xz;
	float t=TIME;
#ifdef BRIDGE_WATER
	float bank=abs(p.y)/96.;
	vec2 flow=vec2(1.,0.);
#else
#ifdef STILL_WATER
	vec2 q=p/vec2(430.,294.);
	float angle=atan(q.y,q.x+.00001);
	float bank=length(q)+.08*sin(3.*angle)+.04*cos(7.*angle);
	if(bank>1.08) discard;
	vec2 flow=vec2(.91,.41);
	t*=.22;
#else
	float z=p.y-850.+320.*sin(.002*p.x)+65.*sin(.006*p.x);
	float bank=abs(z)/(19.6*(1.+.13*sin(p.x*.016)+.07*cos(p.x*.049)));
	vec2 flow=normalize(vec2(1.,-.64*cos(.002*p.x)-.39*cos(.006*p.x)));
#endif
	#endif
	vec2 across=vec2(-flow.y,flow.x);
	float speed=mix(1.85,.39,smoothstep(.31,1.,bank));
	// Blend staggered, short advection cycles to keep curved currents coherent.
	float cycle=fract(t*.22);
	float second=fract(cycle+.5);
	vec2 current=flow*speed+across*.22*sin(p.x*.15+p.y*.29+t);
	vec2 uv=p-current*(cycle-.5)*4.545;
	vec2 uv2=p-current*(second-.5)*4.545;
	float weight=abs(cycle*2.-1.);
	float eddy=mix(value_noise(uv*.39),value_noise(uv2*.39),weight);
	uv=p-flow*t*1.1;
	float swell=value_noise(uv*1.27+eddy*.67);
	float chop=value_noise(p*5.2+flow*t*.6+swell*1.5)-.5;
	vec2 ripple=vec2(sin(dot(uv,flow)*3.85+eddy*6.+p.y),cos(p.y*6.4+p.x*1.9-t*2.3+swell*4.));
	float near_detail=1.-smoothstep(30.,125.,length(VERTEX));
	vec2 perturb=(vec2(eddy,swell)-.5)*.23+(ripple*.029+vec2(chop,-chop)*.14)*near_detail;
	NORMAL=normalize((VIEW_MATRIX*vec4(perturb.x,1.,perturb.y,0.)).xyz);
	float shore=smoothstep(.48,1.12,bank+.13*(eddy-.5));
	float glint=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.);
	vec3 deep=vec3(.027,.142,.157);
	vec3 shallow=vec3(.20,.303,.236);
	vec3 water=mix(deep,shallow,shore)*(.82+.28*eddy+.08*swell);
	float foam=smoothstep(.64,.93,bank)*smoothstep(.64,.89,.63*swell+.37*eddy)*near_detail;
	ALBEDO=mix(water,vec3(.55,.69,.72),.18*glint)+vec3(.52,.56,.52)*foam;
	float line=value_noise(vec2(dot(p,flow)*.32-t*.48,dot(p,across)*4.+eddy*3.));
	float streak=smoothstep(.74,.94,line)*smoothstep(.46,.78,eddy)*near_detail;
	ALBEDO+=vec3(.23,.29,.28)*streak;
	ROUGHNESS=.075+.091*eddy+foam*.28;
	SPECULAR=.67;
}
