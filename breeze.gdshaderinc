// Long gust fronts with smaller crosswind ripples. Coordinates in metres.
vec2 wind_field(vec2 p,float t){
	float wave=dot(p,vec2(.105,.061))-t*1.67;
	float gust=.5+.5*sin(wave+.73*sin(p.y*.062-t*.55));
	float flutter=sin(dot(p,vec2(.69,.35))-t*4.1);
	return vec2(.84,.49)*(.26+gust*gust+.18*flutter)
		+vec2(-.49,.84)*.18*sin(wave*.54+flutter*.52);
}
