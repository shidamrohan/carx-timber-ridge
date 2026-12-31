shader_type spatial;
uniform sampler2D asphalt : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D gravel : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D turf : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D aggregate : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool mission;
uniform float snow;
uniform float wet;
uniform float rainfall;
uniform float autumn;
uniform mat4 car_inverse;
uniform float beams;

#include "res://asphalt_wear.gdshaderinc"
float stripe(float d, float width) {
	float aa = max(.004,fwidth(d)*.55);
	return 1.-smoothstep(width-aa,width+aa,d);
}
float hash21(vec2 p){
	vec3 q=fract(p.xyx*.1031);
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float field(vec2 p){
	vec2 a=floor(p),u=fract(p);
	u=u*u*(3.-2.*u);
	return mix(mix(hash21(a),hash21(a+vec2(1,0)),u.x),mix(hash21(a+vec2(0,1)),hash21(a+1.),u.x),u.y);
}
void fragment(){
	float x = abs(UV.x);
	float s = UV.y;
	vec2 p = UV*vec2(1.,-1.);
	vec3 soil=texture(gravel,p/4.).rgb;
	float local=mission?s-640.:mod(s-640.+1024.,2048.)-1024.;
	float dist=abs(local);
	float lot=mission?1.-smoothstep(42.,50.,dist):1.-smoothstep(27.,37.,dist);
	float ramp=1.-smoothstep(56.,124.,dist);
	float extra=ramp*step(0.,UV.x);
	float width=10.+5.*extra;
	float apron=lot*smoothstep(14.,15.,UV.x)*(1.-smoothstep(53.,55.,UV.x));
	float edge=x+(soil.r-.2)*.85;
	float paved=max(1.-smoothstep(width-.1,width+.1,edge),apron);
	if(mission)paved*=1.-smoothstep(43.,45.,local);
	vec3 ground=texture(turf,p/8.).rgb;
	ground*=mix(vec3(.55,.72,.39),vec3(1.24,.84,.44),autumn);
	ground=mix(ground,soil*vec3(1.8,1.27,.78),COLOR.r);
	ground=mix(ground,soil*1.1,1.-smoothstep(width+.4,width+3.,edge));
	ground*=.68+texture(gravel,p/64.).r*1.6;
	ground=mix(ground,vec3(.72,.80,.9)*(.71+soil.r),snow);
	vec3 tar=texture(asphalt,p/4.).rgb;
	tar*=.77+texture(asphalt,p/16.).r*1.35;
	tar*=1.-.17*(1.-smoothstep(.075,.42,abs(abs(mod(x,4.)-2.)-.82)));
	vec3 stone=texture(asphalt,p*1.78).rgb;
	float near_road=1.-smoothstep(31.,105.,length(VERTEX));
	tar=age_pavement(tar,p,abs(mod(x,4.)-2.),stone.r,fwidth(x),near_road*paved*(1.-apron));
	float margin=1.-smoothstep(.1,1.6,abs(edge-width-.27+stone.g*.62));
	ground=mix(ground,soil*.83+stone*.55,margin*(1.-apron));
	tar=mix(tar,soil*.35+tar*.58,margin*(1.-apron)*.49);
	tar=mix(tar,vec3(.28,.265,.25)*(.78+soil.r),apron);
	float yellow=stripe(abs(x-.46),.074);
	float median=1.-smoothstep(.31,.44,x);
	float hatching=stripe(abs(mod(s+UV.x,3.)-1.5),.106);
	tar=mix(tar,vec3(.058,.055,.047)+vec3(.27,.18,.036)*hatching,median*.79);
	float dash=1.-smoothstep(1.9,2.05,abs(mod(s+6.,12.)-6.));
	float white=stripe(abs(x-4.),.073)*dash;
	white=max(white,stripe(abs(x-8.),.085)*mix(1.,dash,smoothstep(.01,.3,extra)));
	float access=stripe(abs(x-(8.+5.8*extra)),.09)*step(.001,extra)*(1.-lot);
	white=max(white,access);
	float gore=smoothstep(.16,.38,extra)*(1.-smoothstep(.71,.96,extra))*step(8.3,UV.x)*step(UV.x,width-1.42);
	white=max(white,gore*stripe(abs(mod(s+sign(local)*UV.x,3.)-1.5),.19));
	white=max(white,stripe(abs(UV.x-13.8),.09)*(1.-smoothstep(28.,34.,dist)));
	// Painted arrows point toward the pumps on entry and back toward the road on exit.
	
	float along=local-sign(local)*55.;
	float lateral=UV.x-11.-along*.28*sign(-local);
	float shaft=stripe(abs(lateral),.135)*step(-3.,along)*step(along,1.);
	float head=stripe(abs(abs(lateral)-(.95-.475*(along-1.))),.18)*step(1.,along)*step(along,3.);
	white=max(white,max(shaft,head));
	float shoulder=step(8.25,x)*(1.-smoothstep(.01,.35,extra));
	tar*=1.-.17*shoulder;
	float rumble=step(.5,fract(s*2.))*stripe(abs(x-8.48),.18)*shoulder;
	tar*=1.-.34*rumble;
	float dry=COLOR.g;
	tar*=1.-.35*dry;
	float roof=(1.-smoothstep(5.,6.5,abs(UV.x-32.)))*(1.-smoothstep(11.,13.,dist));
	float damp=wet*(1.-dry)*(1.-.32*roof);
	float track=1.-smoothstep(.04,.65,abs(abs(mod(x,4.)-2.)-.82));
	float verge=smoothstep(7.4,9.5,x);
	vec2 q=p*vec2(1.2,.46);
	float depth=.54*field(q)+.28*field(q*2.72)+.18*field(q*7.1);
	float pool=smoothstep(.93-.27*damp,1.13-.27*damp,depth+.19*track+.19*verge)*smoothstep(.04,.54,damp)*paved;
	pool=max(pool,apron*smoothstep(.03,.55,wet)*smoothstep(.64-.31*wet,.99-.31*wet,depth));
	tar=mix(tar,vec3(1.,.62,.085),yellow*.94);
	tar=mix(tar,vec3(.88,.88,.79),white*.92);
	tar=mix(tar,vec3(.61,.69,.76),snow*smoothstep(8.,10.,edge)*.87*(1.-apron)*(1.-dry)*(1.-extra));
	ALBEDO=mix(ground,tar*(1.-damp*.22-pool*.14),paved);
	NORMAL_MAP=texture(aggregate,p/4.).rgb;
	NORMAL_MAP_DEPTH=(.48+.23*margin+.29*rumble)*(1.-pool);
	ROUGHNESS=mix(.91,mix(mix(.95,.5,damp),.06,pool),paved);
	SPECULAR=mix(.28,.54,pool);
	// Maintain the low beam footprint across large tiles when the GL light list fills up.
	vec3 car=(car_inverse*INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	float reach=-car.z-2.25;
	float cone=abs(abs(car.x)-.58)/max(.1,.33*reach+.24);
	float beam=(1.-smoothstep(.2,1.,cone))*smoothstep(1.,5.,reach)*(1.-smoothstep(13.,49.,reach));
	EMISSION=vec3(1.,.88,.69)*beams*beam*ALBEDO*1.12*(1.-pool*.41);
	// Intersect the mirrored view with the actual canopy panels and perimeter.
	if(apron>.01){
		vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		vec2 hit=vec2(UV.x-32.,-local)+ray.xz*5.14/max(ray.y,.035);
		vec2 ripple=texture(aggregate,p*.48+TIME*vec2(.08,.03)).rg-.5;
		hit+=(.18+rainfall*.89)*ripple;
		vec2 lamp=abs(hit)-vec2(3.6,0.);
		lamp.y=abs(lamp.y-6.*clamp(round(lamp.y/6.),0.,2.));
		float panel=(1.-smoothstep(.39,.91,abs(lamp.x)))*(1.-smoothstep(1.18,1.88,lamp.y))*step(abs(hit.y),13.);
		vec2 border=abs(hit*1.15)-vec2(6.55,13.05);
		float rim=1.-smoothstep(.04,.27,abs(max(border.x,border.y)));
		EMISSION+=(vec3(1.,.95,.84)*panel+vec3(1.,.018,.012)*rim)*pool*apron*(.76+.28*depth-.31*rainfall*length(ripple));
	}
}
