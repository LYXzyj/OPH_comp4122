shader_type canvas_item;
uniform float emphasis = 0.0;
uniform float outline_only = 0.0;
void fragment() {
	vec2 uv = UV;
	float cut = 0.035;
	if ((uv.x + uv.y < cut) || ((1.0-uv.x)+(1.0-uv.y)<cut)) { discard; }
	float edge = min(min(uv.x,1.0-uv.x),min(uv.y,1.0-uv.y));
	float border = 1.0-smoothstep(0.003,0.016,edge);
	float haze = 1.0-smoothstep(0.0,0.05,edge);
	float beam = exp(-pow((uv.x-fract(TIME*0.22)*1.3+0.15)*13.0,2.0));
	vec3 dark = mix(vec3(0.01,0.10,0.29),vec3(0.015,0.35,0.75),uv.y);
	vec3 base = mix(dark,vec3(0.08,0.68,1.0),0.20+emphasis*0.28);
	base += beam*vec3(0.08,0.22,0.30);
	vec3 luminous = mix(vec3(0.04,0.55,0.95),vec3(0.65,0.98,1.0),beam);
	float fill_alpha = mix(0.88,0.0,outline_only);
	COLOR = vec4(mix(base,luminous,border), max(fill_alpha, border*0.95+haze*0.18));
}

