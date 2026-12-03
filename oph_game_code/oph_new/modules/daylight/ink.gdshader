shader_type canvas_item;
void fragment(){
	vec4 sample_color=texture(TEXTURE,UV);
	float a=1.-smoothstep(.42,.78,min(sample_color.r,sample_color.g));
	COLOR=vec4(sample_color.rgb,sample_color.a*a)*COLOR;
}
