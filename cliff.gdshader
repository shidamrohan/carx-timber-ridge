shader_type spatial;
uniform float wetness=0.;
uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cracks : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

vec2 slope(vec2 p) {
	return texture(cracks,p).rg * 2.0 - 1.0;
}

void fragment() {
	vec3 n = normalize(wn);
	vec3 w = pow(abs(n),vec3(4.0));
	w /= max(dot(w,vec3(1.0)),.001);
	vec3 q = wp * .18;
	vec3 base = w.x*texture(stone,q.zy).rgb + w.y*texture(stone,q.xz).rgb + w.z*texture(stone,q.xy).rgb;
	vec3 p = wp * .32;
	vec3 relief = w.x*vec3(0.,slope(p.zy).yx)
		+ w.y*vec3(slope(p.xz),0.).xzy + w.z*vec3(slope(p.xy),0.);
	// Project the blended slopes into the displaced surface's tangent plane.
	vec3 perturbed = normalize(n + .68*(relief - n*dot(n,relief)));
	NORMAL = normalize(mat3(VIEW_MATRIX)*perturbed);
	float layer = .93+.07*sin(wp.y*6.4+wp.z*.37+wp.x*.15+base.g*4.);
	vec3 pigment = mix(vec3(.82,.88,.85),vec3(1.42,.83,.58),smoothstep(2200.,3900.,wp.x));
	ALBEDO = (.115+.71*base)*pigment*layer;
	ALBEDO*=1.-wetness*.23;
	ROUGHNESS=mix(.89,.28,wetness);
	SPECULAR=.17+.25*wetness;
}
