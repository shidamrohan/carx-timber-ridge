uniform vec4 lots[4];
uniform vec4 chassis;
uniform float rain;
uniform vec4 canopy;
uniform vec2 canopy_axis;
uniform float lamp_power;
uniform sampler2D junctions : filter_linear, repeat_disable;
uniform sampler2D roads : filter_linear, repeat_disable;
uniform sampler2D earth_diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_nor_gl : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_rough : filter_linear_mipmap, repeat_enable;
uniform sampler2D meadow_diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D meadow_nor_gl : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D meadow_rough : filter_linear_mipmap, repeat_enable;
uniform sampler2D tar_diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tar_nor_gl : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tar_rough : filter_linear_mipmap, repeat_enable;
varying vec3 pos;
varying float slope;

#include "res://asphalt_wear.gdshaderinc"
float line_mask(float d,float radius,float aa){
	return (1.-smoothstep(max(0.,radius-aa),radius+aa,d))*min(1.,radius*1.8/aa);
}

void vertex(){
	pos=VERTEX;
	slope=NORMAL.y;
	TANGENT=normalize(cross(NORMAL,vec3(0.,0.,1.)));
	BINORMAL=normalize(cross(TANGENT,NORMAL));
}
void fragment(){
	vec2 p=pos.xz;
	vec4 data=texture(roads,p/vec2(12800.,11200.)+.5);
	vec2 road=data.rg*vec2(14.,17.)-6.;
	float lateral=abs(data.b-.5)*36.;
	float highway=step(.5,data.a);
	float street=1.-smoothstep(.055,.10,abs(data.a-.41));
	float merge=texture(junctions,p/vec2(12800.,11200.)+.5).r;
	float dist=distance(p,chassis.xy);
	float closeup=1.-smoothstep(28.,115.,dist);
	float phase=data.a-.7*highway;
	float dash=smoothstep(.185,.223,phase);
	float bank=abs(p.y-850.+320.*sin(.002*p.x)+65.*sin(.006*p.x));
	float jungle=max(1.-smoothstep(180.,310.,bank), (1.-smoothstep(-1600.,-1100.,p.x))*smoothstep(-800.,-450.,p.y)*(1.-smoothstep(3000.,3300.,p.y)));
	float desert=smoothstep(1300.,3350.,p.x)*(1.-jungle);
	vec2 uv=p*.235;
	vec2 field=mat2(vec2(.8,.6),vec2(-.6,.8))*p*.31;
	vec3 soil=texture(earth_diff,uv).rgb;
	vec3 moss=texture(meadow_diff,field).rgb;
	vec3 broad=texture(earth_diff,field*.157).rgb;
	float patch=clamp(dot(broad,vec3(.7,1.1,.5)),0.,1.);
	float edge=(moss.g-.25)*1.8+(patch-.4)*1.2;
	float trail=smoothstep(-.84,.6,road.x+edge);
	float verge=smoothstep(-3.,-.4,road.x);
	trail=max(trail,.42*verge);
	float rim=road.y+.16*edge+.07*(moss.r-moss.g);
	float pavement=smoothstep(-.11,.10,rim);
	float shoreline=bank/(1.+.13*sin(p.x*.016)+.07*cos(p.x*.049));
	float shore=1.-smoothstep(20.,34.,shoreline+edge*4.);
	float silt=1.-smoothstep(17.,25.,shoreline+edge*1.7);
	float blend=max(max(trail,shore),max(desert,pavement));
	float drift=.14*sin(.092*p.x+.14*p.y)+.1*edge;
	float tracks=1.-smoothstep(.15,.56,abs(road.x-2.67+drift));
	float loose=smoothstep(2.85,3.7,road.x+edge);
	soil*=vec3(1.02,.89,.76)*(1.-.19*tracks*trail+.13*loose);
	soil=mix(soil,moss,.18*loose*smoothstep(.25,.65,patch)*(1.-desert));
	soil*=mix(vec3(1.),vec3(1.32,1.13,.87),desert);
	float packed_trail=smoothstep(-.72,.54,road.x+edge*.71);
	soil*=mix(vec3(1.),vec3(.69,.73,.78),packed_trail*desert);
	soil*=1.-.14*packed_trail*(1.-smoothstep(.03,.45,abs(road.x-.32+.11*edge)));
	// Broad patches keep fields readable beyond the grass meshes.
	float swath=sin(p.x*.041+.51*sin(p.y*.13))+cos(p.y*.059+p.x*.017);
	float ripe=clamp(.26+.20*swath+.12*edge+smoothstep(125.,275.,pos.y)*.65,0.,1.);
	vec3 field_tint=mix(vec3(.168,.307,.081),vec3(.50,.406,.209),ripe);
	float grain_field=dot(moss,vec3(.25,.62,.13));
	moss=mix(field_tint*(.55+.82*grain_field+.24*patch),moss*vec3(.48,.71,.51),jungle);
	float dune=sin(p.x*.021+p.y*.013+1.32*sin(p.y*.019))*.038;
	float ripples=.016*sin(18.*p.y+4.*p.x+6.*sin(p.x*.86))*(1.-smoothstep(9.,32.,dist));
	vec3 sand=vec3(.68,.565,.441)*(.83+.25*patch+dune+ripples+.12*edge);
	soil=mix(soil,sand,desert*(1.-packed_trail*.64)*.86);
	soil*=1.-.21*desert*tracks*trail;
	soil=mix(soil,vec3(.29,.274,.224)*(.61+.49*patch+.43*grain_field),shore*.74);
	soil*=1.-.34*silt;
	vec3 base=mix(moss,soil,blend)*(.77+.55*patch);
	float highland=smoothstep(185.,307.,pos.y+patch*31.);
	float exposed=max(1.-smoothstep(.66,.93,slope),highland*(.76+.24*edge));
	vec3 strata=texture(earth_diff,vec2(p.x*.08+p.y*.065,pos.y*.19+patch*.23)).rgb;
	float fissure=smoothstep(.43,.82,patch+.24*strata.r);
	vec3 granite=(vec3(.18,.182,.177)+strata*vec3(.39,.46,.49)+broad*.21)*(.75+.38*fissure);
	base=mix(base,granite,clamp(exposed*(1.-trail),0.,1.));
	// Thin paint retains its coverage when several pixels share a footprint.
	float aa=clamp(fwidth(lateral)*.56,.018,.7);
	vec2 tar_uv=p*.233;
	vec3 grit=texture(tar_diff,tar_uv).rgb;
	vec3 coarse=texture(tar_diff,mat2(vec2(.68,.73),vec2(-.73,.68))*p*.103).rgb;
	vec3 aggregate=mix(grit,coarse,.22+.45*patch);
	float wear=texture(earth_diff,p*.86).g;
	float grain=texture(tar_diff,p*.028).r;
	float travel=mix(3.5,10.,highway);
	float shoulder=smoothstep(travel-.16,travel+.35,lateral);
	float lane_pos=mix(abs(lateral-1.75),min(abs(lateral-2.5),min(abs(lateral-5.5),abs(lateral-8.5))),highway);
	float track_dist=abs(lane_pos-.87+.058*sin(.094*p.y+.053*p.x)+.053*edge);
	float rut=(1.-smoothstep(.02,.43,track_dist))*(1.-street)*(1.-merge);
	float seam=(1.-smoothstep(.012,.046+aa*.3,abs(lateral-mix(.17,4.24,highway)+.05*edge)))*closeup;
	vec3 asphalt=aggregate*vec3(.75,.78,.82)*(.84+.24*patch+.17*grain)*(1.-.20*rut-.25*seam);
	// A ragged aggregate border and a recessed strip outside the fog line.
	float gravel=1.-smoothstep(-.08,.45+.34*patch,rim+edge*.18);
	float groove=1.-smoothstep(.10,.17,abs(lateral-travel-.54));
	float ribs=sin(16.*acos(clamp((phase-.15)/.15,-1.,1.)));
	float rumble=groove*smoothstep(.1,.52,ribs)*highway*(1.-smoothstep(9.,36.,dist))*(1.-merge);
	asphalt=mix(asphalt,soil*.61,.19*shoulder+.53*gravel);
	asphalt*=1.-.32*rumble;
	float fine=texture(tar_diff,p*1.31).r;
	asphalt=age_pavement(asphalt,p,lane_pos,fine,aa,pavement*closeup*(1.-street));
	float chip_edge=(1.-smoothstep(.08,1.17,abs(rim+.28+.32*edge)))*closeup;
	asphalt=mix(asphalt,soil*.59+grit*.4,chip_edge*.68);
	float hatch=smoothstep(.53,.68,abs(sin((p.x+p.y)*1.4)));
	asphalt=mix(asphalt,vec3(.77,.57,.21),.32*hatch*highway*(1.-merge)*(1.-smoothstep(.62,.77,lateral))*closeup);
	float chip=clamp(.68+.4*wear+.31*grit.r+.16*grain,.6,.98);
	float paint=chip*(1.-street)*(1.-merge);
	float white=line_mask(abs(lateral-travel),.078,aa);
	float lane=line_mask(min(abs(lateral-4.),abs(lateral-7.)),.072,aa);
	float median=line_mask(abs(lateral-1.),.082,aa);
	float paired=line_mask(abs(lateral-.145),.057,aa);
	float divider=mix(line_mask(lateral,.075,aa)*dash,paired,smoothstep(95.,155.,pos.y));
	vec2 stone=p*vec2(2.4,4.2);
	stone.x+=.5*mod(floor(stone.y),2.);
	vec2 joint=abs(fract(stone)-.5);
	float mortar=smoothstep(.425,.49,max(joint.x,joint.y));
	float tint=fract(sin(dot(floor(stone),vec2(17.1,7.3)))*932.4);
	asphalt=mix(asphalt,vec3(.32,.29,.255)*(.75+.32*tint-.38*mortar)+.24*aggregate,street*(1.-smoothstep(12.,42.,distance(p,chassis.xy))));
	
	
	asphalt=mix(asphalt,vec3(.85,.84,.76),max(white,lane*dash*highway)*paint);
	asphalt=mix(asphalt,vec3(.97,.64,.115),mix(divider,median,highway)*paint);
	asphalt=mix(asphalt,vec3(.115,.103,.085),highway*(1.-smoothstep(.78,.96,lateral))*(1.-merge)*.78);
	base=mix(base,soil*.72+grit*.31*chip_edge,smoothstep(-2.9,-.21,rim+edge*.42));
	float apron=0.;
	float panel_gap=0.;
	for(int i=0;i<4;i++){
		vec2 rel=p-lots[i].xy;
		vec2 axis=lots[i].zw;
		if(dot(rel,rel)<1250. && dot(axis,axis)>.5){
			vec2 tile=vec2(dot(rel,axis),dot(rel,vec2(axis.y,-axis.x)));
			float edge_dist=length(max(abs(tile)-vec2(23.,17.),vec2(0.)));
			apron=1.-smoothstep(2.7,3.2,edge_dist);
			vec2 seam_dist=abs(fract(tile/5.)-.5);
			panel_gap=(1.-smoothstep(.001,.011,min(seam_dist.x,seam_dist.y)))*(1.-smoothstep(16.,50.,distance(p,chassis.xy)));
		}
	}
	apron*=1.-pavement;
	ALBEDO=mix(mix(base,asphalt,pavement),(.58*aggregate+vec3(.165,.157,.142))*(.79+.31*grain-.32*panel_gap),apron);
	pavement=max(pavement,apron);
	vec2 local=p-chassis.xy;
	vec2 axes=vec2(dot(local,chassis.zw),dot(local,vec2(chassis.w,-chassis.z)));
	float contact=length(max(abs(axes)-vec2(1.72,.55),vec2(0.)));
	float tire_contact=length((abs(axes)-vec2(1.255,.777))*vec2(.83,1.));
	ALBEDO*=mix(.23,1.,smoothstep(.0,.65,contact))*mix(.28,1.,smoothstep(.04,.28,tire_contact));
	float ditch=smoothstep(1.2,2.,-road.y)*(1.-smoothstep(2.,3.4,-road.y));
	ALBEDO*=1.-.27*ditch*(1.-apron);
	float damp=max(rain,shore*.53);
	float pool=smoothstep(.73-.28*damp,.92-.28*damp,patch*.72+grain*.35+.14*rut+.065*shoulder)*smoothstep(.02,.52,damp)*smoothstep(.94,1.,slope)*max(pavement,trail*.72);
	ALBEDO*=1.-.16*damp-.13*pool;
	float sweep=.5+.5*sin(dot(p,vec2(.017,.009))+.7*sin(p.y*.027)+TIME*.021);
	ALBEDO*=.94+.06*sweep;
	ALBEDO*=1.-.22*tracks*trail;
	vec3 n=texture(meadow_nor_gl,field).rgb*2.-1.;
	n.xy=mat2(vec2(.8,-.6),vec2(.6,.8))*n.xy;
	NORMAL_MAP=mix(n*.5+.5,texture(earth_nor_gl,uv).rgb,blend);
	NORMAL_MAP=mix(NORMAL_MAP,texture(tar_nor_gl,tar_uv).rgb,pavement);
	NORMAL_MAP_DEPTH=mix(.72+.19*tracks*trail,.39+.28*gravel+.3*rumble,pavement)*(1.-.98*pool)*(1.-.75*desert*(1.-pavement)*(1.-packed_trail));
	ROUGHNESS=clamp(mix(texture(meadow_rough,field).r,texture(earth_rough,uv).r,blend)-.19*shore,.53,1.);
	ROUGHNESS=mix(ROUGHNESS,clamp(texture(tar_rough,tar_uv).r-.11*rut,.55,.93),pavement);
	ROUGHNESS=max(ROUGHNESS,.84*desert*(1.-pavement));
	ROUGHNESS=mix(ROUGHNESS,.36+.22*patch-.065*rut,rain*mix(.26,.78,max(pavement,trail)));
	ROUGHNESS=mix(ROUGHNESS,.06,pool);
	SPECULAR=.22+.19*pavement+.25*pool;
	if(canopy.w>.5 && pool>.01 && apron>.01){
		vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		vec3 hit=pos-canopy.xyz+ray*(5.17+canopy.y-pos.y)/max(ray.y,.035);
		vec2 q=abs(vec2(dot(hit.xz,vec2(canopy_axis.y,-canopy_axis.x)),dot(hit.xz,canopy_axis)));
		float row=min(q.x,abs(q.x-8.));
		float panels=(1.-smoothstep(1.35,1.93,row))*(1.-smoothstep(.12,.5,abs(q.y-1.34)));
		float strip=(1.-smoothstep(.02,.26,abs(q.y-4.42)))*(1.-smoothstep(12.,13.,q.x));
		EMISSION+=vec3(1.,.88,.72)*(panels+.62*strip)*pool*apron*(.32+lamp_power);
	}
}
