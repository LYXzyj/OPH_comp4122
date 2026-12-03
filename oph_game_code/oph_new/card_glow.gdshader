shader_type canvas_item;
render_mode blend_add;
uniform float strength = 1.0;
void fragment() {
	vec2 uv = UV;
	float left = uv.x, right = 1.0 - uv.x, top = uv.y, bottom = 1.0 - uv.y;
	float edge = min(min(left, right), min(top, bottom));
	float path;
	if (top <= min(min(left, right), bottom)) {
		path = uv.x * 0.25;
	} else if (right <= min(left, bottom)) {
		path = 0.25 + uv.y * 0.25;
	} else if (bottom <= left) {
		path = 0.50 + (1.0 - uv.x) * 0.25;
	} else {
		path = 0.75 + (1.0 - uv.y) * 0.25;
	}
	float phase = fract(TIME * 0.20);
	float d = abs(path - phase);
	d = min(d, 1.0 - d);
	float spark = exp(-d * d * 850.0);
	float core = 1.0 - smoothstep(0.004, 0.018, edge);
	float haze = 1.0 - smoothstep(0.0, 0.075, edge);
	float detail = step(0.88, fract((uv.x + uv.y) * 24.0 - TIME * 1.5));
	float corner = 1.0 - smoothstep(0.025, 0.16, min(min(length(uv), length(uv-vec2(1.0,0.0))), min(length(uv-vec2(0.0,1.0)), length(uv-vec2(1.0)))));
	float alpha = (core * (0.55 + 0.45 * spark) + haze * (0.12 + 0.55 * spark + 0.10 * detail) + corner * core * 0.3) * strength;
	COLOR = vec4(0.25 + 0.55 * spark, 0.8 + 0.2 * spark, 1.0, min(alpha, 1.0));
}
