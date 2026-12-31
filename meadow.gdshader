shader_type spatial;
render_mode cull_disabled;
#include "res://breeze.gdshaderinc"
uniform vec4 vehicle;
uniform bool cereal=false;
varying vec3 tint;
void vertex(){
	vec3 root=MODEL_MATRIX[3].xyz;
	float bank=abs(root.z-850.+320.*sin(root.x*.002)+65.*sin(root.x*.006));
	float forest=max(1.-smoothstep(180.,310.,bank),(1.-smoothstep(-1600.,-1100.,root.x))*smoothstep(-800.,-450.,root.z)*(1.-smoothstep(3000.,3300.,root.z)));
	float dry=smoothstep(1400.,3000.,root.x)*(1.-forest);
	float swath=sin(root.x*.041+.51*sin(root.z*.13))+cos(root.z*.059+root.x*.017);
	float field=clamp(.26+.20*swath+.16*sin(root.x*2.7+root.z*3.)+smoothstep(125.,275.,root.y)*.65,0.,1.);
	float f=UV.y;
	vec3 color=mix(vec3(.245,.39,.129),vec3(.68,.558,.325),field);
	color=mix(color,vec3(.14,.29,.088),forest*.81);
	color=mix(color,mix(vec3(.38,.35,.20),vec3(.67,.535,.32),field),dry);
	if(cereal) color=mix(vec3(.32,.39,.082),vec3(.81,.59,.21),.42+.31*sin(root.x*.11+root.z*.014)+.2*UV.x);
	tint=color*mix(.62,1.25,f)*(.87+.28*UV.x);
	float d=distance(root,CAMERA_POSITION_WORLD);
	vec2 gust=wind_field(root.xz,TIME);
	vec3 bend=transpose(mat3(MODEL_MATRIX))*vec3(gust.x,0.,gust.y);
	VERTEX.xz+=bend.xz*.168*f*f;
	VERTEX.y-=.045*f*f*dot(gust,gust);
	tint*=1.+.085*f*gust.x;
	VERTEX.y+=.056*sin(f*3.14159);
	vec2 delta=root.xz-vehicle.xy;
	vec2 along=vehicle.zw;
	vec2 across=vec2(-along.y,along.x);
	vec2 margin=abs(vec2(dot(delta,along),dot(delta,across)))-vec2(2.12,.97);
	float pressure=1.-smoothstep(.0,.62,length(max(margin,vec2(0.))));
	VERTEX.y*=1.-.89*pressure;
	VERTEX.x+=f*.19*pressure;
	tint*=1.-.43*pressure;
	VERTEX.y-=smoothstep(cereal?108.:30.,cereal?163.:70.,d)*max(0.,VERTEX.y+.14);
}
void fragment(){
	NORMAL=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
	ALBEDO=tint;
	EMISSION=tint*.085;
	ROUGHNESS=.94;
	SPECULAR=.06;
}
