shader_type sky;
uniform sampler2D cloud_field : repeat_enable, filter_linear_mipmap;
uniform vec3 sun_dir;
uniform float overcast;
uniform float daylight=1.;
uniform float twilight;
uniform float flash;
uniform float hdr_mix;
uniform sampler2D panorama : repeat_enable, filter_linear_mipmap;
float star_hash(vec2 v){
	vec3 n=fract(v.xyx*vec3(.1031,.1199,.0998));
	n+=dot(n,n.zyx+33.3);
	return fract((n.x+n.y)*n.z);
}

void sky(){
	vec3 ray=EYEDIR;
	float h=clamp(ray.y,0.,1.);
	float alignment=max(dot(ray,sun_dir),0.);
	float glow=pow(alignment,7.);
	vec3 horizon=mix(vec3(.78,.83,.86),vec3(1.,.875,.715),glow);
	vec3 blue=mix(horizon,vec3(.135,.304,.515),pow(h,.48));
	vec2 uv=ray.xz/(h+.095)*.078;
	vec2 drift=vec2(.0022,-.00075)*TIME;
	float broad=texture(cloud_field,uv+drift).r;
	float field=.63*broad+.25*texture(cloud_field,uv*2.7+drift*1.65).r+.12*texture(cloud_field,uv*7.8+drift*2.8).r;
	float mask=smoothstep(.51-.18*overcast,.665-.13*overcast,field)*smoothstep(.012,.13,h);
	vec3 shade=mix(vec3(.94,.93,.90),vec3(.54,.61,.71),smoothstep(.52,.81,field));
	shade+=vec3(.21,.17,.12)*glow;
	vec3 color=mix(blue,shade,mask);
	color=mix(color,vec3(.55,.60,.67)*(1.15-.4*h),overcast*.65);
	float d=length(ray-sun_dir);
	color+=vec3(1.,.89,.67)*(.17*glow+.34*exp(-d*16.)+.66*exp(-d*67.)+1.6*(1.-smoothstep(.010,.014,d)))*(1.-.79*mask)*(1.-overcast);
	// Distant foothills. Offset samples down the slope to break up vertical faces.
	vec2 bearing=normalize(ray.xz+vec2(.00001));
	if(h<.19){
		for(int i=0;i<4;i++){
			float k=float(i);
			vec2 ridge=bearing*.162+vec2(.32,.494)*k;
			float spine=.119*texture(cloud_field,ridge).r+.024*texture(cloud_field,ridge*3.).r+.008*texture(cloud_field,ridge*10.).r+.002*texture(cloud_field,ridge*38.).r;
			float peak=(spine+.014)*(1.16-.245*k);
			float mask_ridge=1.-smoothstep(peak-.0011,peak+.0011,h);
			vec2 slope_uv=ridge*3.+vec2(h*.35,h*.53);
			slope_uv+=vec2(.018,.012)*texture(cloud_field,slope_uv*4.+h*2.).r;
			float grain=texture(cloud_field,slope_uv*9.).r;
			float folds=texture(cloud_field,slope_uv+grain*.009).r;
			float ledge=texture(cloud_field,slope_uv+vec2(.003,.001)+grain*.009).r-folds;
			vec3 slate=mix(vec3(.39,.42,.46),vec3(.29,.35,.32),k*.21);
			slate+=vec3(.88,.82,.72)*(ledge*.62+.095*grain+.062*folds);
			float mist=clamp(.55-.071*k+.31*glow+.19*overcast+.32*(1.-smoothstep(.0,.062,h)),.13,.92);
			color=mix(color,mix(slate,horizon,mist),mask_ridge);
		}
	}
	vec2 sphere=vec2(.555+atan(ray.x,-ray.z)/TAU,acos(clamp(ray.y,-1.,1.))/PI);
	float band=exp(-h*5.)*(.32+.68*glow);
	vec3 dusk=mix(vec3(.115,.116,.25),vec3(1.18,.39,.125),band);
	dusk=mix(dusk,vec3(.27,.22,.31)+vec3(.53,.21,.084)*glow,mask*.8);
	dusk+=vec3(2.4,1.05,.38)*(exp(-d*19.)+1.-smoothstep(.013,.018,d))*(1.-overcast*.87)*(1.-mask*.83);
	if(hdr_mix>.001){
		vec3 hdr=texture(panorama,sphere).rgb;
		dusk=mix(dusk,hdr*.13,hdr_mix*(.69-.45*mask));
	}
	vec3 night=mix(vec3(.065,.09,.161),vec3(.008,.016,.049),smoothstep(.0,.53,h));
	vec2 stars=sphere*vec2(1490.,745.);
	float star=step(.995,star_hash(floor(stars)))*(1.-smoothstep(.06,.37,length(fract(stars)-.5)));
	float moon=distance(ray,-sun_dir);
	night+=vec3(.68,.81,1.)*(.6*star*smoothstep(.13,.31,h)+.16*exp(-moon*9.)+.94*(1.-smoothstep(.016,.019,moon)))*(1.-mask)*(1.-overcast);
	night=mix(night,vec3(.049,.066,.108)*(.92-.52*field),mask*.85);
	color=mix(night,color,daylight);
	color=mix(color,dusk,twilight*(.92-.47*overcast)*smoothstep(.0,.025,h));
	color=mix(color,vec3(.145,.17,.225)*(.47+daylight)*(1.24-field),overcast*.64);
	color+=flash*vec3(.51,.6,.92)*(.22+.78*mask);
	COLOR=mix(mix(vec3(.022,.032,.055),vec3(.54,.61,.65),daylight),color,smoothstep(-.09,.002,ray.y));
}
