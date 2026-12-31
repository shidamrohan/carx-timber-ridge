shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform vec4 canopy;
uniform mat4 car_inverse;
uniform float beams;
uniform float intensity=1.;
uniform vec2 canopy_axis=vec2(1.,0.);
uniform float gust;
uniform float daylight=1.;
uniform float origin_z=0.;
varying float opacity;
varying float scatter;
void vertex(){
	vec3 dir=vec3(4.7,-24.,1.9);
	vec3 span=vec3(32.,14.,32.);
	vec3 camera=CAMERA_POSITION_WORLD;
	vec3 seed=INSTANCE_CUSTOM.xyz*span+dir*TIME*(.88+.24*INSTANCE_CUSTOM.w);
	seed.z+=origin_z;
	seed.xz+=gust*vec2(2.8,1.2)*sin(TIME*1.7+INSTANCE_CUSTOM.y*3.);
	dir.x+=gust*6.;
	vec3 rel=mod(seed-camera+.5*span,span)-.5*span;
	vec3 pos=camera+rel;
	vec3 side=normalize(cross(normalize(rel),dir));
	vec3 point=pos+side*VERTEX.x*.024+dir*VERTEX.y*(.014+.011*INSTANCE_CUSTOM.w);
	VERTEX=(inverse(MODEL_MATRIX)*vec4(point,1.)).xyz;
	opacity=intensity*smoothstep(.9,3.,length(rel))*(1.-smoothstep(14.,20.,length(rel)))*(.44+.55*INSTANCE_CUSTOM.w);
	vec3 car=(car_inverse*vec4(pos,1.)).xyz;
	if(abs(car.x)<.94 && car.z> -1.05 && car.z<1.5 && car.y<1.42)opacity=0.;
	float range_m=-car.z-2.25;
	float beam_radius=max(.14,range_m*.29);
	float radial=length(vec2(abs(car.x)-.58,car.y-.6+range_m*.048));
	scatter=beams*(1.-smoothstep(.15,1.,radial/beam_radius))*step(0.,range_m)*(1.-smoothstep(5.,22.,range_m));
	vec3 q=pos-canopy.xyz;
	q.xz=vec2(dot(q.xz,canopy_axis),dot(q.xz,vec2(-canopy_axis.y,canopy_axis.x)));
	scatter+=canopy.w*(1.-smoothstep(4.,11.,abs(q.x)))*(1.-smoothstep(11.,18.,abs(q.z)))*(1.-smoothstep(0.,5.,abs(q.y-4.)));
	if(canopy.w>.5 && abs(q.z)<13. && abs(q.x)<6.5 && q.y<5.25)opacity=0.;
}
void fragment(){
	float streak=(1.-smoothstep(.12,.5,abs(UV.x-.5)))*(1.-smoothstep(.23,.5,abs(UV.y-.5)));
	ALPHA=opacity*streak;
	ALBEDO=vec3(.22,.28,.36);
	EMISSION=vec3(.23,.28,.34)*(.32+.68*daylight)+vec3(1.,.89,.74)*scatter*1.6;
}
void light(){
	// Thin drops scatter light in both directions, including backlighting.
	DIFFUSE_LIGHT+=LIGHT_COLOR*ATTENUATION*(LIGHT_IS_DIRECTIONAL?.08:1.3);
}
