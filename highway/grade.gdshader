shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame : hint_screen_texture, filter_linear, repeat_disable;
void fragment(){
	vec2 uv=SCREEN_UV;
	vec3 src=textureLod(frame,uv,0.).rgb;
	float l=dot(src,vec3(.2126,.7152,.0722));
	float red=smoothstep(.04,.22,src.r-max(src.g,src.b));
	float highlights=smoothstep(.53,.98,l);
	float shadows=(1.-smoothstep(.12,.54,l))*smoothstep(.0,.14,l);
	vec3 balance=vec3(-.013,.004,.041)*shadows+vec3(.034,.012,-.022)*highlights;
	vec3 graded=mix(vec3(l),src,1.15)+balance;
	graded+=.22*(l-.5)*l*(1.-l);
	// Preserve the original hue of red paint through the shoulder of the curve.
	graded=mix(graded,src*(1.+.045*(1.-src.r)),red);
	graded=max(graded,src*.84)+.012*(1.-smoothstep(.0,.19,l));
	vec2 d=(uv-.5)*vec2(1.12,1.);
	graded*=1.-.145*smoothstep(.23,.77,length(d));
	float grain=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))+fract(TIME*12.)));
	COLOR=vec4(clamp(graded+(grain-.5)*.008,0.,1.),1.);
}
