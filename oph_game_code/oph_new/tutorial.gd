extends Control

signal tutorial_completed
const FILE := "user://oph_tutorial_state.cfg"
const DIALOGUE := [
	"Welcome to OPH! I'm %s. Let me show you around our base!",
	"OPH lost at the Abyss Global Finals, and the team is close to disbanding. If you want to leave...",
	"You can begin your training here and start your esports journey.",
	"This is our team base. Think of it as your second home. Come chat or practice with anyone!",
	"You can go out and explore, although there may be restrictions while we're preparing for matches!",
	"The coach usually tells us not to read the forum during tournaments, but everyone sneaks a look. Mental strength matters!",
	"", "", "",
	"Once again, welcome to OPH. Let's keep on fighting together!"
]
var member := "Luca"
var player_id := "Player"
var step := 0
var home: Control
var active_tween: Tween
var typing := false
var page := 0
var bubble_done := false
const GUIDE_PAGES := {
  2: ["You can begin your training here and start your esports journey."],
  3: ["This is the entrance to our team base.", "Come here to rest, shop, train, or chat with us!"],
  4: ["Visit the arena, an amusement park, or a beautiful university.", "If you get hurt, you can visit the hospital.", "You can even visit another team's base. How do we get along? I'll let you decide.", "During matches, you may have to stay here."],
  5: ["The coach usually tells us not to read the forum during tournaments.", "But everyone sneaks a look. Mental strength matters!"],
  6: ["Here are the profiles of everyone on OPH. You can also find them in the base's main hall."],
  7: ["I'm your team contact and your mentor. Tap me when you're free. I might have a surprise for you!"],
  8: ["I put your player profile here. Check your details and backpack, and remember to look after your health!"]
}
var confirming_departure := false
var match_notice := false
var player_speaking := false
var pending_step := -1
var pending_ending := false
var active_label: Label

func _ready() -> void:
	$Next.pressed.connect(_next)
	$ChoiceA.pressed.connect(_choice_a)
	$ChoiceB.pressed.connect(_choice_b)
	$HighlightHit.pressed.connect(_highlight_pressed)
	resized.connect(_show_highlight)
	$Ending.hide()
	$FloatingBubble.mouse_filter = Control.MOUSE_FILTER_STOP
	$FloatingBubble.gui_input.connect(_bubble_input)
	$DialogueArt.mouse_filter = Control.MOUSE_FILTER_STOP
	$DialogueArt.gui_input.connect(_dialogue_input)

func start_tutorial(host: Control, contact: String) -> void:
	home = host
	member = contact
	var profile := ConfigFile.new()
	if profile.load("user://player_profile.cfg") == OK:
		player_id = str(profile.get_value("player", "name", player_id))
	var state := ConfigFile.new()
	if state.load(FILE) == OK:
		step = clampi(int(state.get_value("tutorial", "step", 0)), 0, 9)
	$Portrait.texture = load("res://oph_new/%s.png" % member.to_lower())
	$Avatar.texture = $Portrait.texture
	_render()
	if state.get_value("tutorial", "locked", false):
		$Ending.show()
		$ChoiceA.disabled = true
		$ChoiceB.disabled = true

func _render() -> void:
	player_speaking = false
	page = 0
	bubble_done = false
	var explaining := step >= 2 and step <= 8
	$FloatingBubble.visible = explaining
	$Avatar.visible = explaining
	$DialogueArt.visible = not explaining
	$Dialogue.visible = not explaining
	$NamePlate.visible = not explaining
	$Name.visible = not explaining
	_set_speaker(false)
	if explaining:
		$Portrait.hide()
		_show_highlight()
	$ChoiceA.hide()
	$ChoiceB.hide()
	$Highlight.hide()
	$HighlightHit.hide()
	if not explaining:
		$Dim.material.set_shader_parameter("focus_enabled", false)
		$Hint.hide()
	$Next.show()
	$Next.text = "SKIP  ›"
	var message: String = DIALOGUE[step] % member if step == 0 else DIALOGUE[step]
	_type_line(GUIDE_PAGES[step][0] if explaining else message)
	if explaining:
		_show_highlight()

func _set_speaker(player: bool) -> void:
	$Name.text = player_id if player else member
	$Portrait.visible = not player
	if not player:
		var portrait := $Portrait as Control
		portrait.anchor_left = 0.31 if step == 9 else 0.06
		portrait.anchor_top = 0.10 if step == 9 else 0.69
		portrait.anchor_right = 0.69 if step == 9 else 0.24
		portrait.anchor_bottom = 0.86 if step == 9 else 0.96
		portrait.offset_left = 0
		portrait.offset_top = 0
		portrait.offset_right = 0
		portrait.offset_bottom = 0
	if player:
		$NamePlate.anchor_left = 0.72
		$NamePlate.anchor_right = 0.93
		$Name.anchor_left = 0.72
		$Name.anchor_right = 0.93
		$Dialogue.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	else:
		$NamePlate.anchor_left = 0.10
		$NamePlate.anchor_right = 0.31
		$Name.anchor_left = 0.10
		$Name.anchor_right = 0.31
		$Dialogue.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

func _type_line(message: String) -> void:
	if active_tween and active_tween.is_valid():
		active_tween.kill()
	active_label = $FloatingBubble/Text if step >= 2 and step <= 8 and not player_speaking else $Dialogue
	active_label.text = message
	active_label.visible_characters = 0
	typing = true
	active_tween = create_tween()
	active_tween.tween_property(active_label, "visible_characters", active_label.get_total_character_count(), maxf(0.4, message.length() * 0.025))
	active_tween.tween_callback(_finish_typing)

func _finish_typing() -> void:
	if not typing:
		return
	typing = false
	active_label.visible_characters = -1
	if player_speaking:
		$Next.show()
		$Next.text = "CONTINUE  ›"
	elif step < 2:
		$Next.hide()
		$ChoiceA.show()
		$ChoiceB.show()
		if step == 0:
			$ChoiceA.text = "I know! I'm an OPH fan. Joining has always been my dream!"
			$ChoiceB.text = "Thank you!"
		else:
			$ChoiceA.text = "I... want to join a stronger team. I'm sorry, I'm leaving."
			$ChoiceB.text = "It's okay! Let's keep on fighting together!"
	elif step <= 8:
		$Next.hide()
		_show_highlight()
	else:
		$Next.show()
		$Next.text = "FINISH  ›"

func _show_highlight() -> void:
	if player_speaking or not is_instance_valid(home) or step < 2 or step > 8:
		$Dim.material.set_shader_parameter("focus_enabled", false)
		$Highlight.hide()
		$HighlightHit.hide()
		$Hint.hide()
		return
	var target: Control
	match step:
		2: target = home.get_node("StoryBackground")
		3: target = home.get_node("TeamBase")
		4: target = home.get_node("Explore")
		5: target = home.get_node("Forum")
		6: target = home.get_node("ContactButton")
		7: target = home.get_node("PortraitHit")
		8: target = home.get_node("ProfileButton")
	$Dim.material.set_shader_parameter("focus_enabled", true)
	var local_pos := target.global_position - global_position
	$Dim.material.set_shader_parameter("focus_rect", Vector4(local_pos.x / size.x, local_pos.y / size.y, target.size.x / size.x, target.size.y / size.y))
	$Highlight.position = target.global_position - global_position - Vector2(4, 4)
	$Highlight.size = target.size + Vector2(8, 8)
	$HighlightHit.position = $Highlight.position
	$HighlightHit.size = $Highlight.size
	$Hint.position = Vector2($Highlight.position.x, maxf(3.0, $Highlight.position.y - 25.0))
	var target_right: float = $Highlight.position.x + $Highlight.size.x
	$Avatar.position = Vector2(clampf(target_right + 8.0, 0.0, size.x - 76.0), clampf($Highlight.position.y - 25.0, 0.0, size.y - 76.0))
	$FloatingBubble.position = Vector2(clampf($Avatar.position.x - 250.0, 0.0, size.x - 360.0), clampf($Avatar.position.y - 150.0, 0.0, size.y - 160.0))
	$Highlight.show()
	$HighlightHit.visible = not typing and bubble_done
	$Hint.visible = not typing
	$Hint.text = "(Click the highlighted area)" if bubble_done else "(Click the dialogue to continue)"

func _save(step_value: int, locked: bool, finished: bool) -> bool:
	var state := ConfigFile.new()
	state.set_value("tutorial", "step", step_value)
	state.set_value("tutorial", "locked", locked)
	state.set_value("tutorial", "finished", finished)
	return state.save(FILE) == OK

func _choice_a() -> void:
	if typing:
		return
	AudioManager.play_click()
	if confirming_departure:
		for path in ["user://oph_player_state_v1.cfg","user://oph_tutorial_state.cfg","user://player_profile.cfg"]:
			if FileAccess.file_exists(path) and DirAccess.remove_absolute(path) != OK:
				$Error.text = "Could not restart the game. Please try again."
				return
		get_tree().change_scene_to_file.call_deferred("res://title_screen.tscn")
	elif step == 1:
		confirming_departure = true
		$Dialogue.text = "Are you sure you want to leave OPH? Leaving will restart the game from the beginning."
		$Dialogue.visible_characters = -1
		$ChoiceA.text = "Leave OPH and restart"
		$ChoiceB.text = "Stay with OPH"
	else:
		_show_player_reply($ChoiceA.text, 1, false)

func _choice_b() -> void:
	if typing:
		return
	AudioManager.play_click()
	confirming_departure = false
	_show_player_reply($ChoiceB.text, 1 if step == 0 else 2, false)

func _show_player_reply(message: String, next_step: int, ending: bool) -> void:
	player_speaking = true
	pending_step = next_step
	pending_ending = ending
	$ChoiceA.hide()
	$ChoiceB.hide()
	$Next.show()
	$Next.text = "SKIP  ›"
	_set_speaker(true)
	_type_line(message)

func _advance(new_step: int) -> void:
	if not _save(new_step, false, false):
		$Error.text = "Could not save your progress. Please try again."
		return
	step = new_step
	_render()

func _highlight_pressed() -> void:
	if typing or not bubble_done or player_speaking or step < 2 or step > 8:
		return
	AudioManager.play_click()
	_advance(step + 1)

func _next() -> void:
	if match_notice:
		queue_free()
		return
	AudioManager.play_click()
	if typing:
		if active_tween and active_tween.is_valid():
			active_tween.kill()
		_finish_typing()
		return
	if player_speaking:
		if pending_ending:
			$Ending.show()
			return
		_advance(pending_step)
		return
	if step == 9:
		if not _save(step, false, true):
			$Error.text = "Could not save your progress. Please try again."
			return
		tutorial_completed.emit()
		queue_free()


func _bubble_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if typing:
			_next()
		elif page + 1 < GUIDE_PAGES[step].size():
			page += 1
			_type_line(GUIDE_PAGES[step][page])
			_show_highlight()
		else:
			bubble_done = true
			$FloatingBubble.hide()
			_show_highlight()

func _dialogue_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if match_notice or typing or player_speaking or step == 9:
			_next()

func show_match_notice() -> void:
	match_notice = true
	member = "Naib"
	$Portrait.texture = preload("res://oph_new/naib.png")
	_set_speaker(false)
	for widget in [$ChoiceA,$ChoiceB,$Highlight,$HighlightHit,$FloatingBubble,$Avatar,$Hint]:
		widget.hide()
	$Dim.material.set_shader_parameter("focus_enabled", false)
	$Dialogue.text = "We're in the middle of a match. Where are you going?"
	$Dialogue.visible_characters = -1
	$Next.text = "CLOSE  ›"
	$Next.show()

func offer_clinic():
	$ChoiceA.text="Visit the hospital"
	$ChoiceA.show()
	$ChoiceA.pressed.disconnect(_choice_a)
	$ChoiceA.pressed.connect(_recover_at.bind("explore/explore"))

func show_recovery(contact:String,can_rest:bool) -> void:
	show_match_notice()
	member=contact
	$Portrait.texture=load("res://oph_new/%s.png"%contact.to_lower())
	_set_speaker(false)
	$Dialogue.text="You look exhausted. Would you like to get some rest?"
	$Next.text="Later"
	$ChoiceA.pressed.disconnect(_choice_a)
	$ChoiceB.pressed.disconnect(_choice_b)
	var rest:Button=$ChoiceB.duplicate(0)
	add_child(rest)
	var buttons=[$ChoiceA,$ChoiceB,rest]
	var labels=["Buy supplies at the shop","Visit the doctor · Open Explore","Rest in the dormitory"]
	var scenes=["base/shop","explore/explore","story/dialogue"]
	for i in buttons.size():
		var b:Button=buttons[i]
		b.text=labels[i]
		b.anchor_top=.13+i*.15
		b.anchor_bottom=b.anchor_top+.12
		b.show()
		b.pressed.connect(_recover_at.bind(scenes[i]))
	rest.disabled=not can_rest
	if not can_rest: rest.text+=" · Locked"

func _recover_at(destination:String) -> void:
	if destination=="story/dialogue": get_tree().set_meta("base_visit","Dorm")
	get_tree().change_scene_to_file.call_deferred("res://oph_new/modules/%s.tscn"%destination)

func show_contact_notice(who:String,words:String):
	show_match_notice()
	member=who
	$Portrait.texture=load("res://oph_new/%s.png"%who.to_lower())
	$Portrait.show()
	_set_speaker(false)
	$Portrait.anchor_left=.08
	$Portrait.anchor_top=.08
	$Portrait.anchor_right=.49
	$Portrait.anchor_bottom=.86
	$Dialogue.text=words
