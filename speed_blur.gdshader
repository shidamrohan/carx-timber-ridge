shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
uniform float strength;
uniform vec2 vanishing_point;
uniform int view;
uniform vec2 car_center;
void fragment(){
	vec2 uv=SCREEN_UV;
	vec2 offset=uv-vanishing_point;
	vec2 car=abs(uv-car_center)/(view==1?vec2(.21,.34):vec2(.145,.23));
	float outside=smoothstep(1.,1.32,max(car.x,car.y));
	if(view==2)outside=(1.-smoothstep(.47,.63,uv.y))*smoothstep(.03,.21,uv.y)*(1.-smoothstep(.32,.48,abs(uv.x-.5)));
	if(view==3)outside=1.-smoothstep(.54,.71,uv.y);
	if(view==4)outside=1.;
	float peripheral=smoothstep(.12,.65,length(offset*vec2(1.22,1.)));
	vec2 motion=offset*strength*outside*peripheral;
	vec3 color=texture(scene,uv).rgb;
	float total=1.;
	for(int i=1;i<=5;i++){
		float t=float(i)/5.;
		float w=1.-.69*t;
		color+=(texture(scene,uv+motion*t).rgb+texture(scene,uv-motion*t).rgb)*w;
		total+=2.*w;
	}
	COLOR=vec4(color/total,1.);
}
