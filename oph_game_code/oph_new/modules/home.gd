extends Control

var current_member := "Luca"
var quote_tween: Tween

const PORTRAITS := {
	"Luca": "res://oph_new/luca.png",
	"Qi": "res://oph_new/qi.png",
	"Naib": "res://oph_new/naib.png",
	"Lily": "res://oph_new/lily.png"
}

func _ready() -> void:
	var open_tile := AtlasTexture.new()
	open_tile.atlas = $ExploreGlow.texture
	open_tile.region = Rect2(0, 0, open_tile.atlas.get_width(), roundi(open_tile.atlas.get_height()*0.75))
	$ExploreGlow.texture = open_tile
	for entry in [$StoryButton,$TeamBase,$Forum,$Explore,$ProfileButton]:
		var light := ColorRect.new()
		light.name = "HoverLight"
		light.color = Color(0.22,0.82,1.0,0.21)
		light.mouse_filter = Control.MOUSE_FILTER_IGNORE
		entry.add_child(light)
		light.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		light.hide()
		entry.mouse_entered.connect(light.show)
		entry.mouse_exited.connect(light.hide)
	var save := ConfigFile.new()
	var result := save.load("user://player_profile.cfg")
	var player_id := "Player_01"
	var member := "Luca"
	if result == OK:
		player_id = str(save.get_value("player", "id", player_id))
		member = str(save.get_value("player", "member", member))
	if not PORTRAITS.has(member):
		member = "Luca"
	current_member = member
	$PlayerID.text = "PLAYER ID\n" + player_id
	$Contact.text = "YOUR TEAM CONTACT\n" + member
	$Portrait.texture = load(PORTRAITS[member])
	$PortraitHit.pressed.connect(_show_quote)
	$StoryButton.pressed.connect(_open_story)
	$TeamBase.pressed.connect(_open_base)
	$Forum.pressed.connect(_open_forum)
	for button in [$Explore, $ProfileButton, $Messages, $Settings, $ContactButton]:
		var glow := get_node(button.name + "Glow") as Control
		if glow.material != null:
			glow.material = glow.material.duplicate()
		button.mouse_entered.connect(_set_button_glow.bind(glow, true))
		button.mouse_exited.connect(_set_button_glow.bind(glow, false))
		var caption: String = button.tooltip_text if button.text.is_empty() else button.text
		if button == $Explore:
			button.pressed.connect(_open_page.bind("explore"))
		elif button == $ProfileButton:
			button.pressed.connect(_open_page.bind("profile"))
		else:
			button.pressed.connect(_coming_soon.bind(caption))
	call_deferred("_start_tutorial_if_needed")

func _start_tutorial_if_needed() -> void:
	var state := ConfigFile.new()
	if state.load("user://oph_tutorial_state.cfg") == OK and state.get_value("tutorial", "finished", false):
		return
	var tutorial = load("res://oph_new/tutorial.tscn").instantiate()
	add_child(tutorial)
	tutorial.start_tutorial(self, current_member)


func _coming_soon(section: String) -> void:
	AudioManager.play_click()
	$Feedback.text = section.strip_edges() + " — COMING SOON"
	$Feedback.show()
	var tween := create_tween()
	tween.tween_interval(2.0)
	tween.tween_callback($Feedback.hide)

func _set_button_glow(glow: Control, active: bool) -> void:
	if glow.material is ShaderMaterial:
		(glow.material as ShaderMaterial).set_shader_parameter("emphasis", 1.0 if active else 0.0)
	else:
		glow.modulate = Color(1.18, 1.18, 1.18, 1.0) if active else Color.WHITE

const QUOTES := {
	"Naib": ["I won't let you down. Let's meet here again next year!", "I have never doubted the path I chose. I'll keep moving forward.", "Building a team takes effort. Get ready to see what we can do!", "Every team here deserves respect. Luca, keep that hamster away!"],
	"Qi": ["Let's cheer for the team we support together!", "After a year of training, everyone has improved. Want to try my cooking too?", "The vote is in. Let's wait for the results and fit in some practice.", "On the stage, we let our skills speak for us."],
	"Lily": ["You've caught my attention too! Let's cheer for the players!", "You've cast your vote. Now let's cheer for your team!", "The support of our fans keeps me moving forward.", "Your support always gives me strength when I'm feeling down."],
	"Luca": ["Trust my prediction. Our chosen team will fight until the end!", "A scientific and reasonable prediction! Let's cheer them on!", "Great gaming skills take daily practice.", "The vote is in. I hope the hunter is ready for my powerful current!"]
}

func _show_quote() -> void:
	AudioManager.play_click()
	if quote_tween and quote_tween.is_valid():
		quote_tween.kill()
	var lines: Array = QUOTES[current_member]
	$QuotePanel/Quote.text = lines[randi_range(0, lines.size() - 1)]
	$QuotePanel/Quote.visible_characters = 0
	$QuotePanel.modulate.a = 1.0
	$QuotePanel.show()
	quote_tween = create_tween()
	quote_tween.tween_property($QuotePanel/Quote, "visible_characters", $QuotePanel/Quote.get_total_character_count(), 2.2)
	quote_tween.tween_interval(4.5)
	quote_tween.tween_property($QuotePanel, "modulate:a", 0.0, 0.35)
	quote_tween.tween_callback($QuotePanel.hide)

func _open_story() -> void:
	AudioManager.play_click()
	get_tree().change_scene_to_file("res://oph_new/modules/story/chapters.tscn")


func _open_base() -> void:
	var state = get_node_or_null("ArrivalProgress")
	if not state:
		state = preload("res://oph_new/modules/player_state.gd").for_scene(self)
		if state.get_parent() == self: state.name = "ArrivalProgress"
	state.load_state()
	if not state.data.flags.get("base_unlocked",false) and not state.arrival_done():
		$Feedback.text = "Meet your contact and tour the base in Stage 1-1: Arrival."
		$Feedback.show()
		create_tween().tween_interval(2.5).finished.connect($Feedback.hide)
		return
	AudioManager.play_click()
	get_tree().change_scene_to_file("res://oph_new/modules/base/base.tscn")

func _open_forum() -> void:
	AudioManager.play_click()
	get_tree().change_scene_to_file("res://oph_new/modules/forum/forum.tscn")

func _open_page(page: String) -> void:
	AudioManager.play_click()
	get_tree().change_scene_to_file("res://oph_new/modules/%s/%s.tscn" % [page, page])
