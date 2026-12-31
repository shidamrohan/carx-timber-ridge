// Metre-space sealant, patch seams and irregular wheel deposits.
// Sample only within the near pavement. The grain input comes from a mipmapped texture.
float road_seed(vec2 p){
	vec3 v=fract(p.xyx*vec3(.1053,.1179,.0993));
	v+=dot(v,v.yzx+33.19);
	return fract((v.x+v.y)*v.z);
}
vec3 age_pavement(vec3 base,vec2 p,float lane,float grit,float aa,float amount){
	if(amount<.001)return base;
	vec2 grid=mat2(vec2(.856,.517),vec2(-.517,.856))*p/vec2(8.,12.);
	vec2 q=(fract(grid)-.5)*vec2(8.,12.);
	float seed=road_seed(floor(grid));
	float chip=clamp((grit-.16)*.19,-.05,.05);
	float crack=q.x+(seed-.5)*2.+.36*sin(q.y*2.6+seed*11.)+.081*sin(q.y*12.)+.032*sin(q.y*31.)+chip;
	float fork=abs(crack-.48*q.y+.061*sin(q.y*8.))*1.3;
	float line=min(abs(crack),fork+max(0.,abs(q.y-1.3)-1.3));
	float width=clamp(aa,.006,.10);
	float split=(1.-smoothstep(.009,.03+width,line))*(1.-smoothstep(1.,5.2,abs(q.y)))*step(.32,seed)*min(1.,.04/width);
	vec2 rect=abs(q+chip)-vec2(.48+seed,1.2+seed*1.8);
	float border=max(rect.x,rect.y);
	float repair=(1.-smoothstep(-width,width,border))*step(seed,.24);
	float seal=(1.-smoothstep(.015,.049+width,abs(border)))*step(seed,.24);
	float trace=abs(lane-.81-.075*sin(dot(p,vec2(.28,.16)))-chip);
	float tyre=(1.-smoothstep(.04,.147+width,trace))*smoothstep(.23,.86,.5+.26*sin(p.x*.043)+.23*cos(p.y*.086));
	float grain=clamp(.92+grit*.58,.84,1.14);
	vec3 worn=base*grain*(1.-.52*split-.33*seal-.24*tyre);
	worn=mix(worn,worn*vec3(.61,.64,.68),repair);
	return mix(base,worn,amount);
}
