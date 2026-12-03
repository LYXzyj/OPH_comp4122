extends Control
## 测试用入口：选择陪伴角色和关卡。正式游戏里由基地训练室直接调用 GameState.start_minigame()。

const LevelsScript = preload("res://scripts/levels.gd")

var _companion := 0
var _level := 0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_companion = GameState.companion_index
	_level = GameState.level_index

	var g := Gradient.new()
	g.set_color(0, Color("#08122b"))
	g.set_color(1, Color("#1b3a6e"))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_to = Vector2(0, 1)
	var bg := TextureRect.new()
	bg.texture = gt
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	cc.add_child(box)

	var title := Label.new()
	title.text = "Training Room"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color(0.6, 0.9, 1.0))
	box.add_child(title)

	box.add_child(_section("Choose your mentor"))
	var crow := HBoxContainer.new()
	crow.alignment = BoxContainer.ALIGNMENT_CENTER
	crow.add_theme_constant_override("separation", 14)
	box.add_child(crow)
	var cgroup := ButtonGroup.new()
	for i in GameState.COMPANIONS.size():
		var c: Dictionary = GameState.COMPANIONS[i]
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = cgroup
		b.icon = GameState.frame_texture(c["id"], "idle", 0)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.text = c["name"]
		b.add_theme_font_size_override("font_size", 18)
		b.custom_minimum_size = Vector2(200, 220)
		b.button_pressed = i == _companion
		b.pressed.connect(func(): _companion = i)
		crow.add_child(b)

	box.add_child(_section("Choose a level"))
	var lrow := HBoxContainer.new()
	lrow.alignment = BoxContainer.ALIGNMENT_CENTER
	lrow.add_theme_constant_override("separation", 14)
	box.add_child(lrow)
	var lgroup := ButtonGroup.new()
	for i in LevelsScript.LEVELS.size():
		var lv: Dictionary = LevelsScript.LEVELS[i]
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = lgroup
		b.text = "%s\n%ds · Need %d chips" % [lv["name"], lv["time"], lv["need"]]
		b.add_theme_font_size_override("font_size", 18)
		b.custom_minimum_size = Vector2(230, 72)
		b.button_pressed = i == _level
		b.pressed.connect(func(): _level = i)
		lrow.add_child(b)

	var start := Button.new()
	start.text = "START"
	start.add_theme_font_size_override("font_size", 28)
	start.custom_minimum_size = Vector2(280, 64)
	start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start.pressed.connect(func(): GameState.start_minigame(_companion, _level))
	box.add_child(start)

	var hint := Label.new()
	hint.text = "A/D or ←/→ Move · Space/W Jump (hold to jump higher) · Stomp drones · Esc Pause · R Retry"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color(0.6, 0.75, 0.9))
	box.add_child(hint)


func _section(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", Color(0.75, 0.9, 1.0))
	return l
