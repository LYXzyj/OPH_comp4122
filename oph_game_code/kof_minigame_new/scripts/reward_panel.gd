extends Control
## 通关后的能力点分配界面。
## 玩家用 + / - 把全部点数分到四项能力，点 Confirm 后写入 GameState.stats，
## 并发出 GameState.rewards_applied 信号；完美通关时当前 mentor 好感 +BOND_PERFECT。

var _result: Dictionary
var _points := 0
var _bond := 0
var _alloc := {}
var _rows := {}          # key -> {"cur","add","new","minus","plus"}
var _remain_label: Label
var _hint: Label
var _confirm: Button
var _reset: Button
var _saved := false


func setup(r: Dictionary) -> void:
	_result = r
	_points = r["points"]
	_bond = r["bond"]
	set_anchors_preset(Control.PRESET_FULL_RECT)
	for a in GameState.ABILITIES:
		_alloc[a["key"]] = 0

	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.03, 0.1, 0.65)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(620, 0)
	cc.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)

	# ---- 标题 ----
	if r["perfect"]:
		box.add_child(_label("PERFECT CLEAR!", 42, Color(1.0, 0.88, 0.45), true))
	else:
		box.add_child(_label("Training Complete!", 40, Color(0.5, 1.0, 0.8), true))
	box.add_child(_label("Data Chips %d / %d   ·   Time %.1f s" % [r["chips"], r["chips_total"], r["time_used"]], 20, Color(0.75, 0.88, 1.0), true))
	if not r["perfect"]:
		box.add_child(_label("Collect every chip for a perfect clear: %d points + Bond bonus" % GameState.REWARD_POINTS_PERFECT, 17, Color(0.6, 0.72, 0.88), true))
	if _bond > 0:
		var mentor: String = GameState.get_companion()["name"]
		box.add_child(_label("Bond with %s  +%d" % [mentor, _bond], 24, Color(1.0, 0.6, 0.8), true))

	box.add_child(HSeparator.new())
	_remain_label = _label("", 26, Color.WHITE, true)
	box.add_child(_remain_label)

	# ---- 四项能力 ----
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(grid)
	for a in GameState.ABILITIES:
		var key: String = a["key"]
		var name_l := _label(a["label"], 24, Color(0.85, 0.94, 1.0), false)
		name_l.custom_minimum_size = Vector2(130, 0)
		grid.add_child(name_l)
		var cur := _label(str(GameState.stats.get(key, 0)), 24, Color(0.65, 0.78, 0.92), true)
		cur.custom_minimum_size = Vector2(50, 0)
		grid.add_child(cur)
		var minus := _small_button("-")
		minus.pressed.connect(func(): _change(key, -1))
		grid.add_child(minus)
		var add := _label("+0", 26, Color(0.5, 1.0, 0.75), true)
		add.custom_minimum_size = Vector2(56, 0)
		grid.add_child(add)
		var plus := _small_button("+")
		plus.pressed.connect(func(): _change(key, 1))
		grid.add_child(plus)
		var nv := _label("", 24, Color.WHITE, false)
		nv.custom_minimum_size = Vector2(90, 0)
		grid.add_child(nv)
		_rows[key] = {"cur": cur, "add": add, "new": nv, "minus": minus, "plus": plus}

	_hint = _label("", 18, Color(0.6, 0.75, 0.9), true)
	box.add_child(_hint)

	# ---- 按钮 ----
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	box.add_child(row)
	_reset = Button.new()
	_reset.text = "Reset"
	_reset.custom_minimum_size = Vector2(160, 54)
	_reset.pressed.connect(_on_reset)
	row.add_child(_reset)
	_confirm = Button.new()
	_confirm.text = "Confirm"
	_confirm.custom_minimum_size = Vector2(200, 54)
	_confirm.pressed.connect(_on_confirm)
	row.add_child(_confirm)

	_refresh()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.3)


func _remaining() -> int:
	var used := 0
	for k in _alloc:
		used += int(_alloc[k])
	return _points - used


func _change(key: String, d: int) -> void:
	if _saved:
		return
	var v: int = _alloc[key] + d
	if v < 0 or _remaining() - d < 0:
		return
	_alloc[key] = v
	_refresh()


func _on_reset() -> void:
	for k in _alloc:
		_alloc[k] = 0
	_refresh()


func _refresh() -> void:
	var left := _remaining()
	_remain_label.text = "Points to assign: %d" % left
	_remain_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45) if left > 0 else Color(0.5, 1.0, 0.75))
	for k in _rows:
		var row: Dictionary = _rows[k]
		var a: int = _alloc[k]
		var cur: int = GameState.stats.get(k, 0) - (a if _saved else 0)  # 保存后 stats 已含加点
		row["add"].text = "+%d" % a
		row["add"].modulate.a = 1.0 if a > 0 else 0.4
		row["new"].text = "→ %d" % (cur + a)
		row["minus"].disabled = _saved or a == 0
		row["plus"].disabled = _saved or left == 0
	if not _saved:
		_confirm.disabled = left > 0
		_hint.text = "Assign all points to continue." if left > 0 else "All points assigned. Press Confirm to save."


func _on_confirm() -> void:
	if _saved:
		GameState.exit_minigame()
		return
	if _remaining() > 0:
		return
	_saved = true
	GameState.apply_rewards(_alloc.duplicate(), _bond)
	_refresh()
	_reset.visible = false
	_hint.text = "Stats updated!"
	_hint.add_theme_color_override("font_color", Color(0.5, 1.0, 0.75))
	_confirm.text = "Continue"
	_confirm.disabled = false


func _label(text: String, size: int, col: Color, center: bool) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _small_button(t: String) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(52, 48)
	b.add_theme_font_size_override("font_size", 26)
	return b
