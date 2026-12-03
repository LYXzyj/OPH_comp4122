shader_type canvas_item;
uniform vec2 center = vec2(.5);
uniform float radius = .4;
void fragment(){
 vec2 p=center+(UV-.5)*(2.*radius);
 vec4 tex=texture(TEXTURE,p);
 COLOR=vec4(tex.rgb,tex.a*(1.-smoothstep(.48,.50,distance(UV,vec2(.5)))));
}
