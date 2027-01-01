shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec3 paint = vec3(.52,.009,.017);
uniform float wetness=0.;
varying vec3 panel;
uniform vec4 canopy_origin = vec4(0.);

void vertex(){
	panel=VERTEX;
}

// Object-space grain stays anchored to the paint as the car moves.
float grain(vec3 p){
	p=fract(p*vec3(.1031,.11369,.13787));
	p+=dot(p,p.yzx+19.19);
	return fract((p.x+p.y)*p.z);
}

void fragment(){
	float facing=clamp(dot(normalize(NORMAL),VIEW),0.,1.);
	vec3 cell=panel*620.;
	float footprint=length(fwidth(cell));
	float flake=(grain(floor(cell))-.5)*(1.-smoothstep(.65,4.,footprint));
	vec3 red=mix(paint,paint*.94+vec3(.065),pow(1.-facing,3.));
	ALBEDO=red*(1.+.18*flake);
	METALLIC=.42+.15*flake;
	ROUGHNESS=mix(.30,.19,wetness)-.09*flake;
	SPECULAR=.5;
	// Godot samples the sky radiance and the vehicle's environment probe.
	CLEARCOAT=1.0;
	CLEARCOAT_ROUGHNESS=.11;
	// Small luminous strips disappear at probe resolution. Intersect the
	// clearcoat reflection ray with the APEX canopy's two 25.35 m strips.
	if (canopy_origin.w > 0.) {
		vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,normalize(NORMAL));
		vec3 pos=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz-canopy_origin.xyz;
		vec2 hit=pos.xz+ray.xz*(5.19-pos.y)/max(ray.y,.01);
		float d=abs(abs(hit.x)-4.42);
		float line=(1.-smoothstep(.038,.18,d))*(1.-smoothstep(12.58,12.77,abs(hit.y)));
		// Short cross lights above each dispenser island.
		float island=abs(hit.y-8.*clamp(round(hit.y/8.),-1.,1.));
		float cross_light=(1.-smoothstep(.07,.23,abs(island-1.35)))*(1.-smoothstep(1.52,1.7,abs(abs(hit.x)-1.34)));
		line=max(line,cross_light);
		float row=abs(hit.y-6.*clamp(round(hit.y/6.),-2.,2.));
		line=max(line,(1.-smoothstep(.38,.66,abs(abs(hit.x)-3.6)))*(1.-smoothstep(1.16,1.5,row)));
		float fresnel=.045+.955*pow(1.-facing,5.);
		EMISSION=vec3(1.,.92,.76)*line*fresnel*5.5*smoothstep(.05,.25,ray.y);
	}
}
