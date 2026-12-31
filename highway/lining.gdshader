shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bump : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
void fragment(){
	vec2 p=UV;
	float h=p.x;
	float panel=1.-smoothstep(.012,.048,min(abs(mod(p.y+2.,4.)-2.),abs(mod(h+.75,1.5)-.75)));
	float concrete=texture(grain,p*.21).r;
	float wall=1.-smoothstep(5.,5.2,h);
	vec3 paint=mix(vec3(.16,.155,.14),vec3(.46,.45,.396),wall);
	paint=mix(paint,vec3(.042,.063,.081),1.-smoothstep(1.4,1.48,h));
	paint=mix(paint,vec3(.91,.39,.036),1.-smoothstep(.12,.14,abs(h-1.61)));
	float pool=pow(.5+.5*cos(p.y*.392699),2.);
	ALBEDO=paint*(.67+concrete*1.35)*(1.-panel*.39)*(.75+.25*pool);
	ROUGHNESS=.58;
	NORMAL_MAP=texture(bump,p*.21).rgb;
	NORMAL_MAP_DEPTH=.12;
}
