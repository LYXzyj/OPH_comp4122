extends Node
## 全局状态（Autoload: GameState）
## 主线工程接入方式：
##   GameState.start_minigame(陪伴角色序号, 关卡序号, "res://你的基地场景.tscn")
##   GameState.minigame_finished.connect(func(r): if r.passed: 加属性...)
## r = {passed, level, level_name, chips, chips_total, need, time_used, reason, companion}

signal minigame_finished(result: Dictionary)
## 玩家在分配界面点 Confirm 后发出：alloc = {"repair": 3, "rescue": 2, ...}，bond_gain = 好感增加量
signal rewards_applied(alloc: Dictionary, bond_gain: int, companion: int)

## ---- 通关奖励（改数值改这里）----
const REWARD_POINTS_PERFECT := 10   # 完美通关（芯片全收集）可分配点数
const REWARD_POINTS_PASS := 2       # 普通通关（芯片达标但没收全）可分配点数；改成 0 就是普通通关没有奖励
const BOND_PERFECT := 2             # 完美通关时当前 mentor 好感 +2

## 四项能力：key 是代码里用的名字，label 是界面上显示的英文
const ABILITIES := [
	{"key": "repair", "label": "Decoding"},
	{"key": "rescue", "label": "Rescue"},
	{"key": "kite", "label": "Kiting"},
	{"key": "support", "label": "Support"},
]

const LEVEL_SCENE := "res://scenes/level.tscn"
const MENU_SCENE := "res://scenes/menu.tscn"
const LevelsScript = preload("res://scripts/levels.gd")

## 四位陪伴角色。id 对应 assets/characters/ 下的文件夹；anchor 是帧图里脚底中心的像素坐标。
## TODO: 把 name 改成对应的 OPH 成员名字。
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

var companion_index := 0
var level_index := 0
var return_scene := ""
var last_result := {}
## 当前能力值与好感（测试用初值）。接入主线时，进入小游戏前把主线的数值赋给这里，界面才会显示正确的当前值。
var stats := {"repair": 10, "rescue": 5, "kite": 5, "support": 5}
var bonds := [0, 0, 0, 0]   # 顺序同 COMPANIONS
var _frames_cache := {}


func _ready() -> void:
	_setup_input()
	_setup_theme()


func start_minigame(companion: int, level: int, return_to: String = "") -> void:
	companion_index = clampi(companion, 0, COMPANIONS.size() - 1)
	level_index = clampi(level, 0, LevelsScript.LEVELS.size() - 1)
	if return_to != "":
		return_scene = return_to
	get_tree().paused = false
	get_tree().change_scene_to_file(LEVEL_SCENE)


func report_result(result: Dictionary) -> void:
	last_result = result
	minigame_finished.emit(result)


func reward_points(passed: bool, perfect: bool) -> int:
	if not passed:
		return 0
	return REWARD_POINTS_PERFECT if perfect else REWARD_POINTS_PASS


func apply_rewards(alloc: Dictionary, bond_gain: int) -> void:
	for k in alloc:
		stats[k] = stats.get(k, 0) + alloc[k]
	bonds[companion_index] += bond_gain
	rewards_applied.emit(alloc, bond_gain, companion_index)


func exit_minigame() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(return_scene if return_scene != "" else MENU_SCENE)


func get_companion() -> Dictionary:
	return COMPANIONS[companion_index]


func frame_texture(cid: String, row: String, i: int) -> Texture2D:
	return load("res://assets/characters/%s/%s_%s_%d.png" % [cid, cid, row, i])


func frames_for(cid: String) -> SpriteFrames:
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


func _setup_input() -> void:
	_add_action("move_left", [KEY_A, KEY_LEFT])
	_add_action("move_right", [KEY_D, KEY_RIGHT])
	_add_action("jump", [KEY_SPACE, KEY_W, KEY_UP, KEY_K])
	_add_action("pause", [KEY_ESCAPE, KEY_P])
	_add_action("retry", [KEY_R])


func _add_action(action: String, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(action, e)


func _setup_theme() -> void:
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
	get_tree().root.theme = t


func make_box(bg: Color, border: Color, bw: int) -> StyleBoxFlat:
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
