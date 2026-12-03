shader_type canvas_item;
uniform vec2 extent = vec2(720.,150.);
uniform bool action = false;
void fragment(){
 vec2 p=UV*extent;
 float corner=min(p.x+p.y,extent.x-p.x+extent.y-p.y)-12.;
 float edge=min(corner*.707,min(min(p.x,extent.x-p.x),min(p.y,extent.y-p.y)));
 vec3 base=mix(vec3(.23,.51,.77),vec3(.10,.29,.54),UV.y*.65+UV.x*.35);
 if(action) base=mix(vec3(.45,.99,1.),vec3(.08,.66,1.),UV.x*.4+UV.y*.6);
 base+=.019*step(.91,fract((p.x+p.y)/190.));
 vec3 color=mix(vec3(.20,.86,1.),base,smoothstep(1.,3.,edge));
 COLOR=vec4(color,smoothstep(-.6,.5,edge)*(action ? .95 : .77));
}
