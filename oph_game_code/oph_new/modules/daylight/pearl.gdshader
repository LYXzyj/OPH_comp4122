shader_type canvas_item;
varying vec2 local_xy;
void vertex(){local_xy=VERTEX;}
void fragment(){
	vec4 c=COLOR;
	float height=clamp(local_xy.y/180.0,0.0,1.0);
	float glint=1.0-smoothstep(0.0,0.12,abs(fract((local_xy.x+local_xy.y*1.7)/750.0)-0.63));
	c.rgb=mix(c.rgb,vec3(0.45,0.77,1.0),height*0.20);
	c.rgb=mix(c.rgb,vec3(1.0),glint*0.17);
	COLOR=c;
}
