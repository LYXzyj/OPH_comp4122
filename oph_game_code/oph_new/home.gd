extends Control

var current_member := "Luca"
var quote_tween: Tween

const PORTRAITS := {
	"Luca": "res://oph_new/luca.png",
	"Qi": "res://oph_new/qi.png",
	"Naib": "res://oph_new/naib.png",
	"Lily": "res://oph_new/lily.png"
}

@onready var progress = preload("modules/player_state.gd").for_scene(self)

func _ready() -> void:
	if Preferences.values.wall>=0:
		$TrainingRoom.texture=load("res://oph_new/modules/settings/wall%d.webp"%Preferences.values.wall)
	if not progress.data.has("forum_feed"):progress.save_state()
	refresh_alerts()
	var timer:=Timer.new()
	add_child(timer)
	timer.timeout.connect(refresh_alerts)
	timer.start(1)
	if get_tree().has_meta("home_arrival"):
		get_tree().remove_meta("home_arrival")
		if not Preferences.values.motion: entrance.call_deferred()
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
		
		if button == $Explore:
			button.pressed.connect(_open_page.bind("explore"))
		elif button == $ContactButton:
			button.pressed.connect(_open_page.bind("members"))
		elif button == $ProfileButton:
			button.pressed.connect(_open_page.bind("profile"))
		else:
			button.pressed.connect(_utilities.bind(button.name))
	if progress.barred_from_team():
		$ContactButton.disabled = true
		$ContactButton.tooltip_text = "Member profiles are locked for this ending."
		var badge := Label.new()
		$PortraitHit.add_child(badge)
		badge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.text = progress.ending_caption()
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_theme_color_override("font_color",Color("#ff6464"))
		badge.add_theme_constant_override("outline_size",5)
		badge.add_theme_font_size_override("font_size",25)
	if int(progress.data.stats.health) < progress.STORY_HEALTH_MIN:
		var dot := Panel.new()
		var style := StyleBoxFlat.new()
		style.bg_color=Color("#f2374a")
		style.border_color=Color.WHITE
		style.set_border_width_all(2)
		style.set_corner_radius_all(9)
		dot.add_theme_stylebox_override("panel",style)
		$ProfileButton.add_child(dot)
		dot.anchor_left=1
		dot.anchor_right=1
		dot.offset_left=-18
		dot.offset_right=-2
		dot.offset_top=1
		dot.offset_bottom=17
		dot.mouse_filter=Control.MOUSE_FILTER_IGNORE
		if not get_tree().has_meta("show_first_tour"):
			call_deferred("_offer_recovery")
	if get_tree().has_meta("show_first_tour"):
		get_tree().remove_meta("show_first_tour")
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
	if progress.barred_from_team():
		$QuotePanel/Quote.text = "I used to trust you. You're not welcome at OPH."
		$QuotePanel/Quote.add_theme_color_override("font_color",Color("#ff6464"))
	elif progress.data.get("ending","") == "E5" and not progress.data.flags.get("injury_apology_seen",false):
		$QuotePanel/Quote.text = "I'm sorry I didn't take better care of you."
		progress.data.flags.injury_apology_seen = true
		progress.save_state()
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
	if page == "explore" and progress.match_in_progress():
		var notice = preload("tutorial.tscn").instantiate()
		add_child(notice)
		notice.show_match_notice()
		notice.offer_clinic()
		return
	if page == "members" and progress.barred_from_team(): return
	get_tree().change_scene_to_file("res://oph_new/modules/%s/%s.tscn" % [page, page])

func _offer_recovery() -> void:
	var notice=preload("tutorial.tscn").instantiate()
	add_child(notice)
	notice.show_recovery(current_member,not progress.barred_from_team())

const Alerts=preload("modules/settings/alerts.gd")
func refresh_alerts():
	var active:Dictionary={}
	for entry in Alerts.collect(progress):active[entry[0]]=true
	for key in ["Forum","ContactButton","TeamBase","Explore"]:
		Alerts.badge(get_node(key),active.has(key),key in ["Forum","ContactButton"])
	var mail=preload("modules/messages/mail.gd")
	var changed:bool=mail.scan(progress.data,mail.tour_done())
	var advanced:bool=mail.advance(progress.data,"",Time.get_unix_time_from_system())
	if changed or advanced:progress.save_state()
	var count:int=mail.total(progress.data.messenger)
	var number=$Messages.get_node_or_null("MailCount")
	if number==null:
		number=Label.new()
		number.name="MailCount"
		number.mouse_filter=Control.MOUSE_FILTER_IGNORE
		$Messages.add_child(number)
		number.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		number.offset_left=-32
		number.offset_right=-2
		number.offset_top=1
		number.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		var badge:=StyleBoxFlat.new()
		badge.bg_color=Color("#ce3656")
		badge.set_corner_radius_all(10)
		number.add_theme_stylebox_override("normal",badge)
		number.add_theme_font_size_override("font_size",13)
	number.text=str(count) if count<100 else "99+"
	number.visible=count>0
func _utilities(section:String):
	if section=="Messages":
		get_tree().change_scene_to_file("res://oph_new/modules/messages/messages.tscn")
		return
	get_tree().set_meta("utility",section)
	get_tree().change_scene_to_file("res://oph_new/modules/settings/settings.tscn")

func entrance():
	var groups=[[$Portrait,$PortraitHit,$ContactPanel,$Contact,$ContactButton,$ContactButtonGlow],[$StoryBackground,$StoryShade,$StoryFrame,$StoryLabel,$StoryTitle,$StorySubtitle,$StoryButton,$StoryButtonGlow],[$TeamBaseGlow,$TeamBase],[$ForumGlow,$Forum],[$ExploreGlow,$Explore],[$ProfileButtonGlow,$ProfileButton]]
	for i in groups.size():
		for node in groups[i]:
			var final_x:float=node.position.x
			node.position.x+=130 if i==0 else -106
			node.modulate.a=0
			var tween:=create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tween.tween_property(node,"position:x",final_x,.88).set_delay(.09*i)
			tween.tween_property(node,"modulate:a",1.,.72).set_delay(.09*i)
