shader_type sky;
uniform sampler2D panorama : filter_linear_mipmap, repeat_enable;
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
void sky(){
	vec3 d=EYEDIR;
	vec2 uv=vec2(.555+atan(d.x,-d.z)/TAU,acos(clamp(d.y,-1.,1.))/PI);
	vec3 hdr=texture(panorama,uv).rgb;
	vec2 p=d.xz*.105/(max(d.y,0.)+.115);
	float sky_mask=texture(clouds,p).r*.69+texture(clouds,p*3.1).r*.31;
	float cover=smoothstep(.32,.63,sky_mask);
	vec3 raincloud=mix(vec3(.15,.175,.23),vec3(.036,.055,.09),cover);
	vec3 dusk=mix(hdr*.108,raincloud,.24+.66*cover);
	COLOR=mix(vec3(.032,.042,.06),dusk,smoothstep(-.08,.018,d.y));
	COLOR=pow(COLOR,vec3(.454545));
}
