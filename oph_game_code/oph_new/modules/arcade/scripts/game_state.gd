extends RefCounted
const COMPANIONS := [
	{"id": "c1", "name": "LILY", "anchor": Vector2(73, 139)},
	{"id": "c2", "name": "LUCA", "anchor": Vector2(110, 139)},
	{"id": "c3", "name": "NAIB", "anchor": Vector2(90.5, 138.5)},
	{"id": "c4", "name": "QI", "anchor": Vector2(84.5, 141.5)},
]

## 动画：[动作表行名, 起始帧, 帧数, fps, 是否循环]
const ANIMS := {
	"idle": ["idle", 0, 4, 6.0, true],
	"run": ["run", 0, 4, 11.0, true],
	"rise": ["jump", 1, 1, 1.0, false],
	"fall": ["jump", 2, 1, 1.0, false],
	"land": ["jump", 3, 1, 1.0, false],
	"hurt": ["hurt", 0, 2, 8.0, false],
	"down": ["hurt", 2, 2, 5.0, false],
	"cheer": ["attack", 0, 4, 10.0, false],
}

static var companion_index := 1
static var level_index := 0
static var _frames_cache := {}

static func get_companion() -> Dictionary:
	return COMPANIONS[companion_index]


static func frame_texture(cid: String, row: String, i: int) -> Texture2D:
	return load("res://oph_new/modules/arcade/assets/characters/%s/%s_%s_%d.png" % [cid, cid, row, i])


static func frames_for(cid: String) -> SpriteFrames:
	if _frames_cache.has(cid):
		return _frames_cache[cid]
	var sf := SpriteFrames.new()
	for anim_name in ANIMS:
		var a: Array = ANIMS[anim_name]
		sf.add_animation(anim_name)
		sf.set_animation_speed(anim_name, a[3])
		sf.set_animation_loop(anim_name, a[4])
		for i in range(a[1], a[1] + a[2]):
			sf.add_frame(anim_name, frame_texture(cid, a[0], i))
	if sf.has_animation("default"):
		sf.remove_animation("default")
	_frames_cache[cid] = sf
	return sf


static func _setup_input() -> void:
	_add_action("oph_arcade_move_left", [KEY_A, KEY_LEFT])
	_add_action("oph_arcade_move_right", [KEY_D, KEY_RIGHT])
	_add_action("oph_arcade_jump", [KEY_SPACE, KEY_W, KEY_UP, KEY_K])
	_add_action("oph_arcade_pause", [KEY_ESCAPE, KEY_P])
	_add_action("oph_arcade_retry", [KEY_R])


static func _add_action(action: String, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(action, e)


static func game_theme() -> Theme:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "PingFang SC", "Noto Sans CJK SC", "Source Han Sans SC", "SimHei", "sans-serif"])
	var t := Theme.new()
	t.default_font = font
	t.default_font_size = 22
	t.set_stylebox("normal", "Button", make_box(Color(0.06, 0.12, 0.26, 0.92), Color(0.25, 0.65, 1.0), 2))
	t.set_stylebox("hover", "Button", make_box(Color(0.09, 0.2, 0.4, 0.95), Color(0.45, 0.85, 1.0), 2))
	t.set_stylebox("pressed", "Button", make_box(Color(0.1, 0.32, 0.6, 0.95), Color(0.6, 0.95, 1.0), 3))
	t.set_stylebox("hover_pressed", "Button", make_box(Color(0.12, 0.36, 0.66, 0.95), Color(0.7, 1.0, 1.0), 3))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", Color(0.85, 0.94, 1.0))
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_hover_pressed_color", "Button", Color.WHITE)
	t.set_stylebox("panel", "PanelContainer", make_box(Color(0.04, 0.09, 0.2, 0.85), Color(0.25, 0.65, 1.0, 0.8), 2))
	t.set_color("font_color", "Label", Color(0.88, 0.95, 1.0))
	return t


static func make_box(bg: Color, border: Color, bw: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.shadow_color = Color(0.2, 0.6, 1.0, 0.25)
	sb.shadow_size = 6
	return sb
