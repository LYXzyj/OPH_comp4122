extends "../../daylight/page.gd"

const Game := preload("../../arcade/scripts/game_state.gd")
const GAME_SCENE := "res://oph_new/modules/arcade/scenes/level.tscn"
const KEYS := ["decode","kite","assist","rescue"]
const AXES := ["Decode progress","Kite time","Heals / match","Rescues / match"]
const PLAN_NAMES := {"focus":"Specialize","balance":"Cover weaknesses","team":"Team practice"}
const UNITS := ["%.0f pp","%.0f sec","%.2f","%.2f"]
const STEP := [1.0,1.0,0.02,0.02]
var state
var main:String
var plan:String
var levels:=ButtonGroup.new()
var fields:Array[SpinBox]=[]
var accept:=Button.new()
var hint:Label

func _ready() -> void:
	state=preload("../../player_state.gd").for_scene(self)
	var profile:=ConfigFile.new()
	profile.load("user://player_profile.cfg")
	main=preload("../../profile/ability_preview.gd").ROLE.get(str(profile.get_value("player","position","Decoder")),"decode")
	plan=str(state.data.get("training_plan",""))
	if not PLAN_NAMES.has(plan):
		canvas.free()
		accept.free()
		back.call_deferred()
		return
	state.data.flags["training_announced_"+state.training_period()]=true
	state.save_state()
	Game.companion_index=maxi(0,["Lily","Luca","Naib","Qi"].find(str(profile.get_value("player","member",state.data.member))))
	add_child(canvas)
	canvas.size=Vector2(1280,720)
	resized.connect(fit_layout)
	fit_layout()
	var room:=picture(preload("../training/training.png"),Rect2(0,0,1280,720))
	room.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var frame:=Panel.new()
	frame.add_theme_stylebox_override("panel",surface("#e3f0faed","#668fb2"))
	place(frame,Rect2(202,65,876,594))
	apply_training_theme()
	label_at("TRAINING ROOM",Rect2(253,89,760,55),38)
	label_at("%s    /    %d rewarded clears left" % [PLAN_NAMES[plan],state.remaining_training()],Rect2(254,151,768,45),23)
	if state.data.has("pending_training"):
		plan=state.data.pending_training.plan
		build_allocation()
	else:
		build_entry()
	place(accept,Rect2(650,555,338,58))
	if get_tree().has_meta("arcade_level_up"):
		var level:int=get_tree().get_meta("arcade_level_up")
		get_tree().remove_meta("arcade_level_up")
		level_notice.call_deferred(level)
	else:show_feedback.call_deferred()

func level_notice(level:int) -> void:
	if not is_inside_tree(): return
	dialog_box("Level up","Congratulations! You reached level %d." % level,"OK",show_feedback.call_deferred,false)

func surface(fill:String,edge:String) -> StyleBoxFlat:
	var box:=StyleBoxFlat.new()
	box.bg_color=Color(fill)
	box.border_color=Color(edge)
	box.set_border_width_all(2)
	box.set_corner_radius_all(9)
	for side in [SIDE_LEFT,SIDE_RIGHT]: box.set_content_margin(side,10)
	return box

func apply_training_theme() -> void:
	var palette:=Theme.new()
	for key in ["normal","hover","focus","pressed","disabled"]:
		var active:bool=key in ["pressed","hover","focus"]
		var edge:="#2476ac" if active else "#87a9c5"
		var box:=surface("#b7def5" if active else "#f3f8fc",edge)
		if key=="focus": box.draw_center=false
		palette.set_stylebox(key,"Button",box)
	for key in ["font_color","font_focus_color","font_pressed_color","font_hover_color","font_hover_pressed_color"]:
		palette.set_color(key,"Button",INK)
	palette.set_font_size("font_size","Button",19)
	palette.set_stylebox("normal","LineEdit",surface("#f3f8fc","#87a9c5"))
	palette.set_color("font_color","LineEdit",INK)
	canvas.theme=palette

func build_entry() -> void:
	label_at("Choose a level",Rect2(254,212,750,35),23)
	for i in 3:
		var card:=Button.new()
		card.text=["Basic training","Advanced training","Extreme training"][i]+"\n"+["60 s   /   6 chips","80 s   /   8 chips","90 s   /   10 chips"][i]
		card.toggle_mode=true
		card.button_group=levels
		card.button_pressed=i==Game.level_index
		card.pressed.connect(func(): Game.level_index=i)
		place(card,Rect2(254+254*i,257,240,78))
	label_at("Collect enough chips and reach the gate. Stomp drones from above.",Rect2(255,350,768,32),19)
	label_at("Move: A/D or arrows     Jump: Space/W or on-screen buttons",Rect2(255,388,768,32),18)
	label_at("Three rewarded clears per story stage. Losses keep your chance.",Rect2(255,426,768,32),18)
	label_at("Win +5 XP   ·   First loss per slot +3 XP   ·   All chips +2 free points",Rect2(255,464,768,32),18)
	label_at("After three clears, play freely or use a training pass.",Rect2(255,502,768,32),18)
	accept.text="Start training" if state.remaining_training()>0 else "Start free practice"
	accept.pressed.connect(func():
		get_tree().change_scene_to_file.call_deferred(GAME_SCENE))
	if state.remaining_training()==0 and int(state.data.inventory.get("training_pass",0))>0:
		var ticket:=Button.new()
		ticket.text="Use training pass (+1)"
		place(ticket,Rect2(474,555,170,58))
		ticket.pressed.connect(func():
			if state.redeem_training_pass(): get_tree().reload_current_scene.call_deferred())
	var exit_button:=Button.new()
	exit_button.text="Back to base"
	place(exit_button,Rect2(254,555,221,58))
	exit_button.pressed.connect(back)

func build_allocation() -> void:
	var perfect:bool=state.data.pending_training.perfect
	var budget:int=state.training_budget()
	label_at("PERFECT CLEAR" if perfect else "TRAINING COMPLETE",Rect2(254,204,760,43),25)
	for i in KEYS.size():
		var fixed:=0
		if KEYS[i]==main: fixed=6 if plan=="focus" else 4
		elif plan=="balance": fixed=2
		label_at("%s   +%s" % [AXES[i],UNITS[i] % (fixed*STEP[i])],Rect2(254,258+i*48,480,43),21)
		var spin:=SpinBox.new()
		spin.max_value=budget
		spin.editable=budget>0
		spin.visible=budget>0
		place(spin,Rect2(748,258+i*48,193,40))
		fields.append(spin)
		spin.value_changed.connect(func(_v): refresh())
	hint=label_at("",Rect2(254,458,740,72),19)
	hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	accept.text="Confirm rewards"
	accept.pressed.connect(claim)
	refresh()

func refresh() -> void:
	var used:=0
	for spin in fields: used+=int(spin.value)
	var left:int=state.training_budget()-used
	hint.text="Your plan distributes all 10 points automatically." if state.training_budget()==0 else "Points left: %d\n1 point = 1 pp decode, 1 s kite, 0.02 heals or 0.02 rescues." % left
	accept.disabled=left!=0

func claim() -> void:
	var allocation:Dictionary={}
	for i in KEYS.size(): allocation[KEYS[i]]=int(fields[i].value)
	var previous:int=state.data.level
	var old_power:int=state.data.power
	if not state.claim_training(main,allocation):
		hint.text="Could not save. Please try again."
		return
	accept.disabled=true
	if state.data.level>previous: get_tree().set_meta("arcade_level_up",state.data.level)
	var extra:String={"focus":"Operation and Awareness","balance":"Awareness and Reaction","team":"Teamwork and Mentality"}[plan]
	dialog_box("Training results","Match profile updated. Score +60, escape +0.5 pp (max 100%%). Five player attributes +2; %s gain another +1. XP +%d." % [extra,state.data.power-old_power],"CONTINUE",func(): get_tree().reload_current_scene.call_deferred(),false)

func back() -> void:
	get_tree().change_scene_to_file.call_deferred("res://oph_new/modules/base/base.tscn")


func show_feedback():
	if not get_tree().has_meta("training_feedback"):return
	var outcome:String=get_tree().get_meta("training_feedback")
	get_tree().remove_meta("training_feedback")
	var notice=preload("../../../tutorial.tscn").instantiate()
	add_child(notice)
	notice.show_contact_notice(["Lily","Luca","Naib","Qi"][Game.companion_index],{"loss":"It's okay. Give it another try next time.","perfect":"Beautiful work! Keep it up. We're going to win that championship.","win":"I know how good you are. Keep it up."}[outcome])
