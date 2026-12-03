extends CanvasLayer
const GameState = preload("game_state.gd")
## 界面：状态栏、暂停、触屏按键、提示、结算。暂停时仍可操作。

const TEX_CHIP = preload("res://oph_new/modules/arcade/assets/ui/data_chip.png")
const TEX_PAUSE = preload("res://oph_new/modules/arcade/assets/ui/pause.png")
const TEX_RETRY = preload("res://oph_new/modules/arcade/assets/ui/retry.png")
const TEX_EXIT = preload("res://oph_new/modules/arcade/assets/ui/exit.png")
const TEX_LEFT = preload("res://oph_new/modules/arcade/assets/ui/move_left.png")
const TEX_RIGHT = preload("res://oph_new/modules/arcade/assets/ui/move_right.png")
const TEX_JUMP = preload("res://oph_new/modules/arcade/assets/ui/jump.png")

var level  # level.gd
var _root: Control
var _hp_label: Label
var _hp_pips: HBoxContainer
var _chip_label: Label
var _time_label: Label
var _message: Label
var _banner: Label
var _pause_overlay: Control
var _result_overlay: Control
var _touch: Array = []
var _msg_tween: Tween
var _banner_tween: Tween
var _last_hp := -1


func setup(lv) -> void:
	level = lv
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS

	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = GameState.game_theme()
	add_child(_root)

	_build_top_bar()
	_build_touch()
	_build_labels()
	_pause_overlay = _build_pause()
	_result_overlay = Control.new()
	_result_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_result_overlay.visible = false
	_root.add_child(_result_overlay)

	get_viewport().size_changed.connect(_layout_touch)
	_layout_touch()


# ---------------- 顶部状态栏 ----------------

func _build_top_bar() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(20, 16)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(panel)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	panel.add_child(hb)

	_hp_label = _label("HP", 22)
	hb.add_child(_hp_label)
	_hp_pips = HBoxContainer.new()
	_hp_pips.add_theme_constant_override("separation", 6)
	hb.add_child(_hp_pips)
	hb.add_child(VSeparator.new())

	var chip := TextureRect.new()
	chip.texture = TEX_CHIP
	chip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	chip.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	chip.custom_minimum_size = Vector2(34, 34)
	hb.add_child(chip)
	_chip_label = _label("0/0", 22)
	hb.add_child(_chip_label)
	hb.add_child(VSeparator.new())
	_time_label = _label("Time 0", 22)
	hb.add_child(_time_label)

	var title := _label(level.data["name"], 24)
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.position.y = 87
	title.grow_horizontal = Control.GROW_DIRECTION_BOTH
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color(0.55, 0.85, 1.0))
	_root.add_child(title)

	var pause_btn := _icon_button(TEX_PAUSE, 72)
	pause_btn.anchor_left = 1.0
	pause_btn.anchor_right = 1.0
	pause_btn.offset_left = -92
	pause_btn.offset_right = -20
	pause_btn.offset_top = 14
	pause_btn.offset_bottom = 86
	pause_btn.pressed.connect(toggle_pause)
	_root.add_child(pause_btn)


func update_stats(hp: int, max_hp: int, chips: int, total: int, need: int, time_left: float) -> void:
	if _hp_pips.get_child_count() != max_hp:
		for ch in _hp_pips.get_children():
			ch.queue_free()
		for i in max_hp:
			var p := Panel.new()
			p.custom_minimum_size = Vector2(26, 18)
			_hp_pips.add_child(p)
		_last_hp = -1
	if hp != _last_hp:
		_last_hp = hp
		_paint_pips(hp)
	_chip_label.text = "%d / %d  (need %d)" % [chips, total, need]
	_chip_label.add_theme_color_override("font_color", Color(0.5, 1.0, 0.75) if chips >= need else Color(0.88, 0.95, 1.0))
	_time_label.text = "Tutorial" if get_tree().get_meta("arcade_story","")=="training" else "Time %d" % ceili(time_left)
	_time_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45) if time_left <= 10.0 else Color(0.88, 0.95, 1.0))


func _paint_pips(hp: int) -> void:
	for i in _hp_pips.get_child_count():
		var p: Panel = _hp_pips.get_child(i)
		var on := i < hp
		p.add_theme_stylebox_override("panel", GameState.make_box(
			Color(0.3, 0.85, 1.0) if on else Color(0.1, 0.15, 0.25),
			Color(0.6, 0.95, 1.0) if on else Color(0.3, 0.4, 0.55), 1))


# ---------------- 触屏按键 ----------------

func _build_touch() -> void:
	for spec in [[TEX_LEFT, "oph_arcade_move_left"], [TEX_RIGHT, "oph_arcade_move_right"], [TEX_JUMP, "oph_arcade_jump"]]:
		var b := TouchScreenButton.new()
		b.texture_normal = spec[0]
		b.action = spec[1]
		b.scale = Vector2(0.8, 0.8)
		b.modulate = Color(1, 1, 1, 0.85)
		b.pressed.connect(func(): b.modulate = Color(1.4, 1.7, 2.0, 1.0))
		b.released.connect(func(): b.modulate = Color(1, 1, 1, 0.85))
		add_child(b)
		_touch.append(b)


var mouse_button:TouchScreenButton

func _input(event:InputEvent) -> void:
	if not event is InputEventMouseButton or event.button_index!=MOUSE_BUTTON_LEFT: return
	if not event.pressed:
		if mouse_button:
			release_mouse()
			get_viewport().set_input_as_handled()
		return
	if get_tree().paused or level==null or level.finished: return
	for button:TouchScreenButton in _touch:
		if not button.is_visible_in_tree(): continue
		var local_point:Vector2=button.get_global_transform_with_canvas().affine_inverse()*event.position
		if Rect2(Vector2.ZERO,button.texture_normal.get_size()).has_point(local_point):
			mouse_button=button
			Input.action_press(button.action)
			button.modulate=Color(1.3,1.5,1.7)
			get_viewport().set_input_as_handled()
			return

func release_mouse() -> void:
	if is_instance_valid(mouse_button):
		Input.action_release(mouse_button.action)
		mouse_button.modulate=Color.WHITE
	mouse_button=null

func _notification(what:int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_EXIT_TREE: release_mouse()

func _layout_touch() -> void:
	var vs := get_viewport().get_visible_rect().size
	var sz := 160.0 * 0.8
	_touch[0].position = Vector2(30, vs.y - sz - 30)
	_touch[1].position = Vector2(30 + sz + 20, vs.y - sz - 30)
	_touch[2].position = Vector2(vs.x - sz - 40, vs.y - sz - 40)


# ---------------- 提示 ----------------

func _build_labels() -> void:
	_message = _label("", 26)
	_message.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_message.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.position.y = 90
	_message.add_theme_color_override("font_color", Color(1.0, 0.9, 0.5))
	_message.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_message.add_theme_constant_override("outline_size", 6)
	_message.modulate.a = 0.0
	_root.add_child(_message)

	_banner = _label("", 44)
	_banner.set_anchors_preset(Control.PRESET_CENTER)
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.grow_vertical = Control.GROW_DIRECTION_BOTH
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_color_override("font_color", Color(0.75, 0.95, 1.0))
	_banner.add_theme_color_override("font_outline_color", Color(0.05, 0.2, 0.5))
	_banner.add_theme_constant_override("outline_size", 10)
	_banner.modulate.a = 0.0
	_root.add_child(_banner)


func show_message(text: String) -> void:
	_message.text = text
	if _msg_tween:
		_msg_tween.kill()
	_message.modulate.a = 1.0
	_msg_tween = create_tween()
	_msg_tween.tween_interval(1.6)
	_msg_tween.tween_property(_message, "modulate:a", 0.0, 0.4)


func show_banner(text: String) -> void:
	_banner.text = text
	if _banner_tween:
		_banner_tween.kill()
	_banner.modulate.a = 0.0
	_banner.scale = Vector2(1.0, 1.0)
	_banner_tween = create_tween()
	_banner_tween.tween_property(_banner, "modulate:a", 1.0, 0.2)
	_banner_tween.tween_interval(0.9)
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.3)


# ---------------- 暂停 ----------------

func _build_pause() -> Control:
	var ov := _overlay()
	var box := _center_panel(ov)
	box.add_child(_title("Pause", Color(0.6, 0.9, 1.0)))
	var resume := Button.new()
	resume.text = "Continue"
	resume.custom_minimum_size = Vector2(240, 56)
	resume.pressed.connect(toggle_pause)
	box.add_child(resume)
	box.add_child(_action_row(true))
	ov.visible = false
	return ov


func toggle_pause() -> void:
	if level.finished:
		return
	release_mouse()
	var p := not get_tree().paused
	get_tree().paused = p
	_pause_overlay.visible = p
	for b in _touch:
		b.visible = not p


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("oph_arcade_pause"):
		toggle_pause()
	elif event.is_action_pressed("oph_arcade_retry") and not level.finished:
		_retry()


var leaving_level:=false

func _retry() -> void:
	if leaving_level: return
	if get_tree().get_meta("arcade_story","")=="grand":
		var state=preload("../../player_state.gd").for_scene(self)
		if not state.begin_grand_attempt(): return
	leaving_level=true
	if get_tree().has_meta("training_feedback"):get_tree().remove_meta("training_feedback")
	get_tree().paused = false
	get_tree().reload_current_scene.call_deferred()


func _exit() -> void:
	if leaving_level: return
	leaving_level=true
	get_tree().paused = false
	var route:String=get_tree().get_meta("arcade_story","")
	if get_tree().has_meta("arcade_story"): get_tree().remove_meta("arcade_story")
	var target:String={"semi":"abyss/semi","grand":"abyss/grand","temptation":"autumn/temptation","autumn_final":"autumn/autumn_final","regular":"season/summer/regular","finals":"season/summer/finals","training":"training/day1","assessment":"assessment/assessment"}.get(route,"season/practice")
	get_tree().change_scene_to_file.call_deferred("res://oph_new/modules/story/%s.tscn" % target)


# ---------------- 结算 ----------------

func show_result(r: Dictionary) -> void:
	for b in _touch:
		b.visible = false
	var ov := _overlay()
	var box := _center_panel(ov)
	var route:String=get_tree().get_meta("arcade_story","")
	var state=preload("../../player_state.gd").for_scene(self)
	var judged_loss:bool=not r.passed or state.data.get(route+"_cursor","") in ["loss","failed","fair_loss","rigged"]
	if not judged_loss:
		box.add_child(_title("PERFECT" if r.perfect else "PASS", Color(0.5, 1.0, 0.8)))
	else:
		box.add_child(_title("FAIL", Color(1.0, 0.5, 0.5)))
	var info := _label("", 22)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var lines := PackedStringArray()
	if not r["passed"] and r["reason"] != "":
		lines.append("Reason：%s" % r["reason"])
	lines.append("Data Chips %d / %d (Need %d)" % [r["chips"], r["chips_total"], r["need"]])
	lines.append("Time %.1f s" % r["time_used"])
	if judged_loss:
		lines.append("Narration · "+state.defeat_guide(route))
		info.custom_minimum_size.x=405
		info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		info.add_theme_font_size_override("font_size",18)
	info.text = "\n".join(lines)
	box.add_child(info)
	if route=="grand" and judged_loss:
		var retry:=Button.new()
		retry.text="Reset final (%d left)"%state.grand_attempts_left()
		retry.disabled=state.grand_attempts_left()==0
		retry.pressed.connect(_retry)
		box.add_child(retry)
	var leave := Button.new()
	leave.text = "Continue story" if get_tree().has_meta("arcade_story") else "Continue to training room"
	leave.pressed.connect(_exit)
	box.add_child(leave)
	ov.modulate.a = 0.0
	create_tween().tween_property(ov, "modulate:a", 1.0, 0.3)


# ---------------- 小工具 ----------------

func _label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _title(text: String, col: Color) -> Label:
	var l := _label(text, 40)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", col)
	return l


func _overlay() -> Control:
	var ov := Control.new()
	ov.set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.03, 0.1, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.add_child(dim)
	_root.add_child(ov)
	return ov


func _center_panel(ov: Control) -> VBoxContainer:
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.add_child(cc)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(440, 0)
	cc.add_child(panel)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 18)
	panel.add_child(box)
	return box


func _action_row(_in_pause: bool) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 40)
	for spec in [[TEX_RETRY, "Restart", _retry], [TEX_EXIT, "Exit", _exit]]:
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		var b := _icon_button(spec[0], 84)
		b.pressed.connect(spec[2])
		col.add_child(b)
		var l := _label(spec[1], 18)
		if spec[1]=="Restart" and get_tree().get_meta("arcade_story","")=="grand":
			var state=preload("../../player_state.gd").for_scene(self)
			l.text="Reset (%d left)"%state.grand_attempts_left()
			b.disabled=state.grand_attempts_left()==0
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(l)
		row.add_child(col)
	return row


func _icon_button(tex: Texture2D, size: float) -> TextureButton:
	var b := TextureButton.new()
	b.texture_normal = tex
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	b.custom_minimum_size = Vector2(size, size)
	b.size = Vector2(size, size)
	b.pivot_offset = Vector2(size, size) / 2.0
	b.mouse_entered.connect(func(): b.scale = Vector2(1.08, 1.08))
	b.mouse_exited.connect(func(): b.scale = Vector2.ONE)
	return b

