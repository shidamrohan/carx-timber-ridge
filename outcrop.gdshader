shader_type spatial;
uniform float wetness=0.;
uniform sampler2D rock_tex : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 wp;
varying vec3 n;
varying float shade;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	shade=.84+.15*sin(MODEL_MATRIX[3].x*8.34);
}
void fragment(){
	vec3 w=pow(abs(n),vec3(4.));
	w/=max(dot(w,vec3(1.)),.001);
	vec3 albedo=w.x*texture(rock_tex,wp.zy*.41).rgb+w.y*texture(rock_tex,wp.xz*.41).rgb+w.z*texture(rock_tex,wp.xy*.41).rgb;
	float layers=.96+.04*sin(wp.y*9.+wp.z*.35+albedo.g*3.);
	ALBEDO=(vec3(.17,.174,.167)+albedo*.54)*mix(vec3(.84,.91,.81),vec3(1.39,1.05,.82),smoothstep(1800.,3400.,wp.x))*shade*layers;
	ALBEDO*=1.-wetness*.23;
	ROUGHNESS=mix(.89,.28,wetness);
	SPECULAR=.13+.28*wetness;
}
