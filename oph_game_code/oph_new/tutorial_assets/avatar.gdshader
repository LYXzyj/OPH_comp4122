shader_type canvas_item;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) { discard; }
	vec4 portrait = texture(TEXTURE, vec2(UV.x, UV.y * 0.48));
	vec4 glass = vec4(0.03, 0.22, 0.42, 0.72);
	vec3 mixed_color = mix(glass.rgb, portrait.rgb, portrait.a);
	float ring = smoothstep(0.88, 0.94, r);
	COLOR = vec4(mix(mixed_color, vec3(0.35,0.9,1.0), ring), mix(glass.a, 1.0, ring));
}
