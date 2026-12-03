shader_type canvas_item;
float boxmask(vec2 p, vec2 c, vec2 half_size) {
 vec2 q = abs(p-c)-half_size;
 return 1.0-smoothstep(0.0,5.0,max(q.x,q.y));
}
void fragment() {
 vec2 uv=vec2(UV.x,mix(.145,.875,UV.y));
 vec2 p=uv*vec2(2048.,1152.);
 float pin=boxmask(p,vec2(658.,571.),vec2(58.,70.));
 float tag=boxmask(p,vec2(655.,667.),vec2(103.,21.));
 vec4 original=texture(TEXTURE,uv);
 vec4 sofa=texture(TEXTURE,uv+vec2(135./2048.,20./1152.));
 vec4 floor_sample=texture(TEXTURE,uv+vec2(40./2048.,48./1152.));
 vec3 room=mix(mix(original,sofa,pin),floor_sample,tag).rgb;
 COLOR=vec4(mix(pow(room,vec3(.78)),vec3(.84,.95,1.),.09),1.);
}