shader_type canvas_item;
render_mode unshaded;

uniform sampler2D landcover : source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D terrain : source_color,filter_linear,repeat_disable;
uniform vec2 focus;
uniform float metres;
uniform float zoom;

float hash(vec2 p){
	vec3 p3=fract(vec3(p.xyx)*.1031);
	p3+=dot(p3,p3.yzx+33.33);
	return fract((p3.x+p3.y)*p3.z);
}
float noise(vec2 p){
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.)),f.x),f.y);
}
void fragment(){
	vec2 p=focus+(UV-.5)*vec2(1280.,720.)*metres;
	vec2 q=p/vec2(13500.,13500.)+.5;
	vec2 mirrored=1.-abs(mod(q,2.)-1.);
	vec3 base=texture(landcover,mirrored,-.65).rgb;
	vec3 relief=texture(terrain,p/vec2(12000.,10800.)+.5).rgb;
	float local=noise(p*.029)*.53+noise(p*.106)*.27+noise(p*.35)*.2;
	base*=.89+.39*relief.g;
	base*=1.+(local-.5)*mix(.21,.56,smoothstep(1.,6.,zoom));
	vec2 excess=abs(p)-vec2(6000.,5400.);
	float outside=max(excess.x,excess.y);
	float coast=excess.x-245.-1100.*noise(p*.00063)-340.*noise(p*.003)-74.*noise(p*.017)-22.*local;
	// Illustrated shoreline lies beyond the driving boundary.
	vec3 ocean=mix(vec3(.035,.122,.156),vec3(.086,.325,.34),exp(-max(0.,coast)/380.));
	ocean+=.025*local;
	base=mix(base,vec3(.70,.64,.46),smoothstep(-90.,-15.,coast)*.69);
	base=mix(base,ocean,smoothstep(-7.,8.,coast));
	base*=1.-.39*smoothstep(0.,390.,outside);
	float edge=length((UV-.5)*vec2(1.05,.95));
	base*=1.-.34*smoothstep(.38,.78,edge);
	COLOR=vec4(base,1.);
}
