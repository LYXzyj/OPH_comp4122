shader_type canvas_item;
uniform bool focus_enabled = false;
uniform vec4 focus_rect = vec4(0.0);
void fragment() {
 bool inside = focus_enabled && UV.x >= focus_rect.x && UV.y >= focus_rect.y && UV.x <= focus_rect.x + focus_rect.z && UV.y <= focus_rect.y + focus_rect.w;
 COLOR = inside ? vec4(0.0) : vec4(0.01, 0.04, 0.1, 0.56);
}
