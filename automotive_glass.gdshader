shader_type spatial;
render_mode cull_back, blend_mix, specular_schlick_ggx;
uniform float tint=.29;
uniform sampler2D cloud_field : repeat_enable, filter_linear_mipmap;
void fragment(){
	float grazing=pow(1.-clamp(dot(normalize(NORMAL),VIEW),0.,1.),2.3);
	ALBEDO=mix(vec3(.12,.16,.19),vec3(.013,.032,.046),smoothstep(.12,.39,tint));
	ROUGHNESS=.064;
	SPECULAR=.92;
	METALLIC=.28;
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,normalize(NORMAL));
	float h=max(ray.y,0.);
	vec2 uv=ray.xz/(h+.095)*.078+vec2(TIME*.00075,0.);
	float clouds=smoothstep(.46,.68,texture(cloud_field,uv).r);
	vec3 sky=mix(vec3(.28,.43,.62),vec3(.88,.91,.97),clouds);
	EMISSION=sky*smoothstep(.015,.31,h)*(.115+.27*grazing)*smoothstep(.12,.35,tint);
	ALPHA=mix(tint,.94,grazing);
}
