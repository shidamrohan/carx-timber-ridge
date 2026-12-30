shader_type sky;
uniform sampler2D cloud_field : repeat_enable, filter_linear_mipmap;
uniform vec3 sun_dir;
uniform float overcast;

void sky(){
	vec3 ray=EYEDIR;
	float h=clamp(ray.y,0.,1.);
	float alignment=max(dot(ray,sun_dir),0.);
	float glow=pow(alignment,7.);
	vec3 horizon=mix(vec3(.78,.83,.86),vec3(1.,.875,.715),glow);
	vec3 blue=mix(horizon,vec3(.135,.304,.515),pow(h,.48));
	vec2 uv=ray.xz/(h+.095)*.078;
	vec2 drift=vec2(TIME*.00075,0.);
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
	COLOR=mix(vec3(.54,.61,.65),color,smoothstep(-.09,.002,ray.y));
}
