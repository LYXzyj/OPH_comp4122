shader_type canvas_item;
uniform vec4 crop = vec4(0.0,0.0,1.0,1.0);
void fragment(){
 vec2 p=(UV-0.5)*2.0;
 float r=length(p);
 vec4 face=texture(TEXTURE,crop.xy + UV*crop.zw);
 vec3 rgb=mix(vec3(0.055,0.28,0.50),face.rgb,face.a);
 rgb=mix(rgb,vec3(0.65,0.97,1.0),smoothstep(0.86,0.89,r));
 rgb=mix(rgb,vec3(0.05,0.72,1.0),smoothstep(0.93,0.96,r));
 COLOR=vec4(rgb,1.0-smoothstep(0.97,1.0,r));
}