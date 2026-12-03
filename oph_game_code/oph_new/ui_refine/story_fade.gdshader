shader_type canvas_item;
void fragment(){ float a = smoothstep(0.16, 0.85, UV.y) * 0.86; COLOR = vec4(0.005,0.035,0.11,a); }
