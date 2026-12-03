extends Control

const POSITIONS := ["修机位", "辅助位", "干扰位", "救援位", "牵制位"]
const POSITION_LABELS := ["Decoder", "Support", "Disruptor", "Rescuer", "Kiter"]
const MEMBERS := ["Luca", "Qi", "Naib", "Lily"]
const RECOMMEND := {"修机位": ["Luca"], "辅助位": ["Luca", "Lily"], "干扰位": ["Qi"], "救援位": ["Naib"], "牵制位": ["Qi", "Lily"]}
var selected := ""
var player_role := ""
var hover_index := -1
var card_tweens: Dictionary = {}

@onready var profile: Control = $Profile
@onready var members: Control = $Members
@onready var name_input: LineEdit = $Profile/NameInput
@onready var id_input: LineEdit = $Profile/IdInput
@onready var age_input: LineEdit = $Profile/AgeInput
@onready var role_input: OptionButton = $Profile/RoleInput
@onready var status: Label = $Members/Status
@onready var cards: Array[Control] = [$Members/CardLuca, $Members/CardQi, $Members/CardNaib, $Members/CardLily]

func _ready() -> void:
	for item in POSITION_LABELS:
		role_input.add_item(item)
	_style_role_menu()
	$Profile/Next.pressed.connect(_next)
	$Members/Back.pressed.connect(_back)
	$Members/Confirm.pressed.connect(_confirm)
	for i in range(cards.size()):
		var card := cards[i]
		var glow := card.get_node("Glow") as Control
		glow.material = glow.material.duplicate()
		card.get_node("Hit").pressed.connect(_choose.bind(i))
		card.get_node("Hit").mouse_entered.connect(_hover.bind(i, true))
		card.get_node("Hit").mouse_exited.connect(_hover.bind(i, false))
		card.get_node("Info").hide()
	members.hide()

func _style_role_menu() -> void:
	var popup := role_input.get_popup()
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("#0b2548")
	panel.border_color = Color("#3cb9ef")
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(4)
	popup.add_theme_stylebox_override("panel", panel)
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color("#1569a0")
	hover.set_corner_radius_all(3)
	popup.add_theme_stylebox_override("hover", hover)
	popup.add_theme_color_override("font_color", Color("#dcefff"))
	popup.add_theme_color_override("font_hover_color", Color.WHITE)
	popup.add_theme_color_override("font_pressed_color", Color.WHITE)
	popup.add_theme_color_override("font_disabled_color", Color("#7294b1"))
	popup.add_theme_font_size_override("font_size", 17)

func _next() -> void:
	var age := age_input.text.strip_edges()
	if not age.is_valid_int() or int(age) < 15 or int(age) > 25:
		var warning := AcceptDialog.new()
		warning.title = "Player age"
		warning.dialog_text = "Your age seems outside the range for joining OPH. Please enter an age from 15 to 25."
		add_child(warning)
		warning.confirmed.connect(warning.queue_free)
		warning.canceled.connect(warning.queue_free)
		warning.popup_centered()
		return
	if name_input.text.strip_edges().is_empty() or id_input.text.strip_edges().is_empty() or role_input.selected == 0:
		$Profile/Hint.text = "Please enter your name, game ID and preferred role."
		return
	player_role = POSITIONS[role_input.selected - 1]
	AudioManager.play_click()
	profile.hide()
	members.show()
	_refresh()

func _back() -> void:
	AudioManager.play_click()
	members.hide()
	profile.show()

func _choose(index: int) -> void:
	AudioManager.play_click()
	selected = MEMBERS[index]
	_refresh()

func _hover(index: int, active: bool) -> void:
	hover_index = index if active else -1
	var card := cards[index]
	var info := card.get_node("Info") as Control
	var tween := create_tween().set_parallel(true)
	if active:
		info.show()
		info.modulate.a = 0
		info.offset_top = 35
		tween.tween_property(info, "modulate:a", 1.0, 0.22)
		tween.tween_property(info, "offset_top", 0.0, 0.22)
	else:
		tween.tween_property(info, "modulate:a", 0.0, 0.16)
	_refresh()

func _refresh() -> void:
	status.text = "Recommended  " + " / ".join(RECOMMEND[player_role]) + "     Selected  " + (selected if selected != "" else "Choose a member")
	for i in range(cards.size()):
		var card := cards[i]
		card.get_node("Check").visible = selected == MEMBERS[i]
		card.get_node("SelectedBadge").visible = selected == MEMBERS[i]
		card.get_node("Recommended").visible = MEMBERS[i] in RECOMMEND[player_role] and selected != MEMBERS[i]
		var is_selected: bool = selected == MEMBERS[i]
		var glow := card.get_node("Glow") as Control
		glow.visible = is_selected or hover_index == i
		(glow.material as ShaderMaterial).set_shader_parameter("strength", 1.95 if is_selected else 1.0)
		card.z_index = 2 if is_selected else (1 if hover_index == i else 0)
		card.pivot_offset = card.size / 2.0
		var target_scale := Vector2(1.045, 1.045) if is_selected else (Vector2(1.025, 1.025) if hover_index == i else Vector2.ONE)
		if card_tweens.has(card) and card_tweens[card].is_valid():
			card_tweens[card].kill()
		var scale_tween := create_tween()
		card_tweens[card] = scale_tween
		scale_tween.tween_property(card, "scale", target_scale, 0.22).set_trans(Tween.TRANS_SINE)

func _process(_delta: float) -> void:
	for card in cards:
		var glow := card.get_node("Glow") as Control
		if glow.visible:
			glow.modulate.a = 0.7 + 0.3 * sin(Time.get_ticks_msec() * 0.004)

func _confirm() -> void:
	if selected.is_empty():
		status.text = "Please choose a team contact."
		return
	var save := ConfigFile.new()
	save.load("user://player_profile.cfg")
	save.set_value("player", "name", name_input.text.strip_edges())
	save.set_value("player", "id", id_input.text.strip_edges())
	save.set_value("player", "age", int(age_input.text))
	save.set_value("player", "position", POSITION_LABELS[role_input.selected - 1])
	save.set_value("player", "member", selected)
	save.set_value("player", "bonus", 1 if selected in RECOMMEND[player_role] else 0)
	if save.save("user://player_profile.cfg") != OK:
		status.text = "Could not save your profile. Please try again."
		return
	AudioManager.play_click()
	var state = preload("modules/player_state.gd").for_scene(self)
	state.load_state()
	if not state.save_state():
		status.text = "Could not save your starting attributes. Please try again."
		return
	get_tree().set_meta("show_first_tour", true)
	get_tree().change_scene_to_file("res://oph_new/home.tscn")
