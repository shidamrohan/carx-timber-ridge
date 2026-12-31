shader_type spatial;
render_mode cull_disabled,depth_draw_opaque;
uniform sampler2D foliage : source_color, filter_linear_mipmap, repeat_disable;
#include "res://breeze.gdshaderinc"
uniform vec4 vehicle;
uniform float fall_tint;
uniform float snow_cover;
varying float shade;
varying float arid;
varying vec3 leaf_normal;
varying float autumn;
void vertex(){
	vec3 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 root=MODEL_MATRIX[3].xyz;
	float bank=abs(root.z-850.+320.*sin(root.x*.002)+65.*sin(root.x*.006));
	arid=smoothstep(2100.,3200.,root.x)*smoothstep(258.,330.,bank);
	autumn=.5+.5*sin(root.x*8.42+root.z*.41);
	leaf_normal=normalize(vec3(wp.x-root.x,3.5,wp.z-root.z));
	// Lower foreground understory inside the chase-camera sightline.
	vec2 rel=root.xz-vehicle.xy;
	float along=dot(rel,vehicle.zw);
	float across=abs(dot(rel,vec2(-vehicle.w,vehicle.z)));
	if(VERTEX.y<4. && along<2. && along> -10.){
		float proximity=(1.-smoothstep(1.45,2.75,across))*smoothstep(-10.,-6.,along)*(1.-smoothstep(.25,2.,along));
		VERTEX.y=mix(VERTEX.y,-.21,proximity);
	}
	vec2 gust=wind_field(wp.xz,TIME);
	vec3 bend=transpose(mat3(MODEL_MATRIX))*vec3(gust.x,0.,gust.y);
	VERTEX.xz+=bend.xz*min(.21,max(0.,VERTEX.y)*.048);
	VERTEX.y+=.052*sin(wp.x*1.3+TIME*3.6)*smoothstep(.1,2.,VERTEX.y);
	shade=.87+.13*sin(MODEL_MATRIX[3].x*1.62+MODEL_MATRIX[3].z*.8);
	shade*=mix(.34,1.,smoothstep(.0,.85,VERTEX.y));
	if(VERTEX.y>4.) shade*=mix(.56,1.07,smoothstep(5.,13.,VERTEX.y));
}
void fragment(){
	vec4 leaf=texture(foliage,UV,-.12);
	bool blade=UV.x<.5 && UV.y>.5;
	if(leaf.a<(blade ? .73 : .46)) discard;
	if(blade) leaf.rgb*=vec3(.68,.71,.64);
	float luma=dot(leaf.rgb,vec3(.25,.62,.13));
	leaf.rgb=mix(leaf.rgb,vec3(luma),.21);
	leaf.rgb*=mix(vec3(.74,.90,.83),vec3(1.,.91,.66),autumn);
	leaf.rgb=mix(leaf.rgb,vec3(1.23,1.04,.66)*luma,arid);
	NORMAL=normalize((VIEW_MATRIX*vec4(leaf_normal,0.)).xyz);
	leaf.rgb=mix(leaf.rgb,luma*vec3(2.5,.88,.24),fall_tint*(.6+.4*autumn));
	leaf.rgb=mix(leaf.rgb,vec3(.78,.85,.91),snow_cover*smoothstep(.65,1.,shade));
	ALBEDO=leaf.rgb*shade*vec3(.91,1.04,.97);
	ROUGHNESS=.91;
	SPECULAR=.1;
}
