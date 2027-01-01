shader_type spatial;
render_mode cull_disabled,blend_mix;
uniform float film;
uniform float sweep;
uniform float phase;
uniform float flow;
varying vec3 panel;
void vertex(){panel=VERTEX;}
float random_cell(vec2 p){
	vec3 f=fract(p.xyx*vec3(.109,.107,.137));
	f+=dot(f,f.yzx+23.7);
	return fract((f.x+f.y)*f.z);
}
float wipe(vec2 p,float pivot){
	vec2 v=vec2(pivot-p.x,p.y);
	float a=atan(v.y,v.x);
	float span=step(0.,a)*step(a,1.40)*(1.-smoothstep(.552,.59,length(v)));
	// Wetness builds up again after each pass in either direction.
	float crossing=acos(clamp(1.-2.*a/1.40,-1.,1.))/TAU;
	float age=min(fract(phase-crossing),fract(phase+crossing));
	return span*max(1.-smoothstep(.03,.56,age),1.-smoothstep(.015,.045,abs(a-sweep)));
}
void fragment(){
	float drops=0.;
	vec2 ripple=vec2(0.);
	if(film>.001){
		float t=clamp((panel.y-.921+.043*panel.x*panel.x)/.446,0.,1.);
		vec2 p=vec2(panel.x,(t-.075)*.787);
		float cleared=panel.z<0.?max(wipe(p,.672),wipe(p,.035)):0.;
		vec2 q=p*vec2(63.,49.);
		q.y+=flow*(.4+random_cell(vec2(floor(q.x),1.)));
		vec2 cell=floor(q);
		float seed=random_cell(cell);
		vec2 d=fract(q)-.5+.45*(vec2(seed,random_cell(cell+5.))-.5);
		float size=.075+seed*.16;
		drops=(1.-smoothstep(.65,1.,length(d)/size))*smoothstep(.12,.45,seed)*film*(1.-.97*cleared);
		ripple=d*drops*1.7;
	}
	NORMAL=normalize(NORMAL+vec3(ripple.x,ripple.y,0.));
	if(panel.z>.8 && FRONT_FACING){
		float wire=abs(fract((panel.y-.94)*31.)-.5);
		drops+=.39*(1.-smoothstep(.015,.055,wire))*(1.-smoothstep(.06,.25,fwidth(panel.y)*31.));
	}
	float edge=pow(1.-abs(dot(VIEW,NORMAL)),3.);
	ROUGHNESS=.09;
	SPECULAR=.79;
	ALBEDO=mix(vec3(.046,.084,.107),vec3(.26,.36,.41),drops);
	ALPHA=clamp((FRONT_FACING?.65:.095)+.34*edge+drops*.35,.04,.83);
}
