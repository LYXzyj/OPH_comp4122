extends Control
const STORY = preload("arrival/arrival.json")
const STATE = preload("../player_state.gd")
@export_range(10,100) var characters_per_second := 38.0
@export_range(.1,1.5) var transition_seconds := .55
var state
const SUMMER_DIR="res://oph_new/modules/story/season/summer/"
const AUTUMN_DIR="res://oph_new/modules/story/autumn/"
const ABYSS_DIR="res://oph_new/modules/story/abyss/"
@export var abyss_stage:=""
@export var autumn_stage:=""
@export var summer_stage:=""
var group_cast:Control
@export var season:=false
var finishing:=false
@export var assessment:=false
const Arcade = preload("../arcade/scripts/game_state.gd")
@export var day7:=false
var chat_member:=""
const Visits=preload("../base/visits.gd")
var visit:=""
var asleep:=false
var stage:="arrival"
@export var training := false
var player_id := ""
var nodes:Dictionary
var contact := "Luca"
var player_name := "Player"
var cursor := ""
var replay := false
var typing: Tween
@onready var history := preload("shared/history.gd").new()
var player_look := -1
var background := ""
var slide: Tween
var current: Dictionary
var entries: Array = []

func _ready() -> void:
	state = STATE.for_scene(self)
	var profile := ConfigFile.new()
	profile.load("user://player_profile.cfg")
	contact = str(profile.get_value("player","member","Luca"))
	if not STORY.data.greetings.has(contact): contact="Luca"
	player_name = str(profile.get_value("player","name","Player"))
	player_look = int(profile.get_value("player","portrait",-1))
	player_id=str(profile.get_value("player","id","Player_01")).trim_prefix("OPH.").strip_edges()
	nodes=preload("training/day1.json").data.nodes if training else STORY.data.nodes
	if training and not state.arrival_done():
		leave.call_deferred()
		return
	stage="teamwork" if day7 else ("training" if training else "arrival")
	if day7:
		nodes=preload("training/day7.json").data.nodes
		if not "training" in state.data.completed:
			leave.call_deferred()
			return
	if assessment:
		stage="assessment"
		nodes=preload("assessment/assessment.json").data.nodes
		if not "teamwork" in state.data.completed:
			leave.call_deferred()
			return
	if season:
		stage="season"
		nodes=preload("season/opening.json").data.nodes
		if not "assessment" in state.data.completed:
			leave.call_deferred()
			return
	if summer_stage!="":
		stage=summer_stage
		var required:String={"stream":"season","midnight":"stream","regular":"midnight","finals":"regular"}[stage]
		if required not in state.data.completed:
			leave.call_deferred()
			return
		nodes=load(SUMMER_DIR+stage+".json").data
	if autumn_stage!="":
		stage=autumn_stage
		var order:Array=STATE.AUTUMN
		var index:=order.find(stage)
		var prev:String="finals" if index==0 else order[index-1]
		if prev not in state.data.completed:
			leave.call_deferred()
			return
		nodes=load(AUTUMN_DIR+stage+".json").data.duplicate(true)
	if abyss_stage!="":
		stage=abyss_stage
		var index:int=STATE.ABYSS.find(stage)
		if not state.data.flags.get("abyss_qualified",false) or (index>0 and STATE.ABYSS[index-1] not in state.data.completed):
			leave.call_deferred()
			return
		nodes=load(ABYSS_DIR+stage+".json").data
	if get_tree().has_meta("base_visit"):
		visit=get_tree().get_meta("base_visit")
		get_tree().remove_meta("base_visit")
		if visit=="Dorm":nodes=Visits.dorm()
		else:
			var unseen:Array=[]
			for i in 2:
				if not state.data.flags.get("cafe_seen_%d"%i,false):unseen.append(i)
			var event_id:int=get_tree().get_meta("cafeteria_event",-1)
			if get_tree().has_meta("cafeteria_event"):get_tree().remove_meta("cafeteria_event")
			if event_id not in [0,1]:event_id=randi_range(0,1) if unseen.is_empty() else unseen.pick_random()
			nodes=Visits.cafe(event_id)
			state.data.flags["cafe_seen_%d"%event_id]=true
			state.save_state()
		$Entrance.texture=preload("training/dorm7.png") if visit=="Dorm" else preload("../base/cafe.png")
	elif get_tree().has_meta("chat_member"):
		chat_member=get_tree().get_meta("chat_member")
		get_tree().remove_meta("chat_member")
		var before:Dictionary=state.data.duplicate(true)
		var streak:int=int(state.data.get("visits",0))+1 if state.data.get("last_visit","")==chat_member else 1
		state.data.last_visit=chat_member
		state.data.visits=streak
		if not state.save_state(): state.data=before
		nodes=chat_nodes()
		if chat_used() or streak==3:
			var reminder: String="Don't lose focus. Let's keep our journey going." if streak>=3 else "Let's catch up again after the next story stage."
			nodes={"start":{"background":"map","speaker":chat_member,"text":reminder,"next":"done"}}
	else:
		if not state.health_allows(stage) or not state.begin_stage(stage,contact):
			leave.call_deferred()
			return
		entries=state.data.get(stage+"_history",[]).duplicate(true)
	if summer_stage!="":
		translate_saved_history()
		var cue:=stage
		if stage=="finals" and state.data.flags.get("summer_loss",false): cue="rooftop"
		AudioManager.play_music(load(SUMMER_DIR+cue+".ogg"))
	if autumn_stage!="":
		var music_path:String=AUTUMN_DIR+"in_this_game.ogg" if stage in ["offer","temptation"] else SUMMER_DIR+("finals.ogg" if stage=="autumn_final" else "stream.ogg")
		AudioManager.play_music(load(music_path))
		var extra_frame=$ChoiceFrame2.duplicate()
		extra_frame.name="ChoiceFrame3"
		add_child(extra_frame)
		var extra_button=$Choice2.duplicate(0)
		extra_button.name="Choice3"
		add_child(extra_button)
		for node in [extra_frame,extra_button]:
			node.anchor_top=$Choice0.anchor_top-.12
			node.anchor_bottom=$Choice0.anchor_bottom-.12
	add_child(history)
	$Review.pressed.connect(open_history)
	history.popup_hide.connect(func(): if typing and typing.is_valid(): typing.play())
	$Exit.pressed.connect(leave)
	$Advance.pressed.connect(advance)
	for i in (4 if autumn_stage!="" else 3):
		var b := get_node("Choice%d" % i) as Button
		b.pressed.connect(choose.bind(i))
	modulate.a=0
	create_tween().tween_property(self,"modulate:a",1.,transition_seconds)
	var first:="start" if training or chat_member!="" else "intro0"
	show_node(first if chat_member!="" else ("start" if visit!="" else str(state.data.get(stage+"_cursor",first))))

	if get_tree().has_meta("arcade_level_up"):
		var new_level:int=get_tree().get_meta("arcade_level_up")
		get_tree().remove_meta("arcade_level_up")
		_show_game_level.call_deferred(new_level)

func _show_game_level(level:int) -> void:
	health_notice("Level up","Congratulations! You reached level %d." % level,func(): pass)

func leave() -> void:
	if visit=="" and chat_member=="": get_tree().set_meta("story_menu_chapter",3 if abyss_stage!="" else 2 if autumn_stage!="" else int(season or summer_stage!=""))
	get_tree().change_scene_to_file.call_deferred("res://oph_new/modules/base/base.tscn" if visit!="" or chat_member!="" else "res://oph_new/modules/story/chapters.tscn")

func show_node(next: String, option: Dictionary = {}) -> void:
	if summer_stage!="":
		if next=="start" and stage=="midnight": next="wrist" if int(state.data.stats.health)<50 else "33"
		if next=="start" and stage=="regular": next="again" if int(state.data.flags.get("boost_count",0))>0 else "60"
		if next=="trial" and stage=="regular" and state.data.flags.get("team_doctor",false): next="bench"
		if next=="urge":
			var close:bool=int(state.data.affinity.Naib)>=20
			option=option.duplicate(true)
			option.effects={"affinity":{"Naib":8 if close else -3}}
			next="soft" if close else "cold"
	if autumn_stage!="": next=autumn_target(next)
	if abyss_stage!="": next=abyss_target(next)
	if (assessment or season) and next=="guide": next=contact
	if next=="past": next=contact
	while nodes.has(next) and nodes[next].get("skip_for","")==contact:
		next=nodes[next].next
	var updated := entries.duplicate()
	if cursor!="": updated.append({"speaker":$Speaker.text,"text":$Line.text})
	if not option.is_empty(): updated.append({"speaker":player_name,"text":str(option.text).replace("{contact}",contact).replace("{name}",player_name)})
	if not replay and not checkpoint(next,option,updated):
		$Line.text="Could not save progress. Please try again."
		$Line.visible_ratio=1
		return
	remember_line()
	entries=updated
	cursor=next
	if cursor.begins_with("intro"):
		var index:=cursor.trim_prefix("intro").to_int()
		var lines:Array=STORY.data.greetings[contact]
		current={"speaker":"contact","background":"gate","text":lines[index],"next":"intro%d" % (index+1) if index+1<lines.size() else "tour0"}
	else:
		if cursor=="settlement":
			current={"speaker":"narrator","background":"doorway" if stage!="arrival" else background,"text":summary_text(),"next":"done"}
			if current.background=="": current.background="backstage"
		else: current=nodes[cursor]
	if autumn_stage!="" and current.has("options"):
		current=current.duplicate(true)
		current.options=current.options.filter(func(o):
			match o.get("requires",""):
				"sre_visit": return state.data.flags.get("sre_visit",false)
				"lily_30": return int(state.data.affinity.Lily)>=30
			return not (stage=="temptation" and cursor=="trial" and o.next!="play" and state.data.flags.get("fixed_match",false)))
	if (summer_stage!="" or autumn_stage!="") and cursor=="settlement": current.background=background if background!="" else ("meeting" if stage!="finals" else "01")
	if abyss_stage!="":
		if cursor=="settlement": current.background=background if background!="" else nodes.values()[0].background
		var track:String=current.get("music","")
		if stage=="semi" and cursor=="trial" and state.data.flags.get("abyss_combo",false): track="whistle"
		if track!="": play_abyss_music(track)
	if stage=="autumn_final" and (cursor in ["e2","e5"] or cursor.begins_with("ivl_")): play_abyss_music("cello")
	set_background(current.background)
	var actor:String=current.speaker
	if actor=="contact": actor=contact
	var labels:Dictionary={"player":player_name,"system":"OPH ACADEMY","narrator":"Narration","Qi":"Qi Shiyi"}
	$Speaker.text=str(labels.get(actor,actor)).replace("{name}",player_name)
	var texture:Texture2D
	if STORY.data.greetings.has(actor):
		texture=load("res://oph_new/modules/story/arrival/art/%s.png" % actor)
	elif actor=="player" and player_look in range(6):
		texture=load("res://oph_new/modules/profile/art/look%d.webp" % player_look)
	$Portrait.texture=texture
	$Portrait.visible=texture!=null and not (assessment and current.background in ["map","doorway"])
	if summer_stage!="":
		$Portrait.visible=$Portrait.visible and current.background not in ["07","08","10","28","03"]
		if group_cast: group_cast.visible=current.background=="28"
		elif current.background=="28": show_champions()
	if autumn_stage!="":
		var ensemble:bool=stage=="autumn_final" and current.background in ["01","28"] and cursor not in ["e2","settlement"]
		if ensemble and not group_cast: show_champions()
		if group_cast:
			group_cast.visible=ensemble
			group_cast.get_child(-1).visible=cursor=="win"
		$Portrait.visible=texture!=null and stage not in ["qi_angry","lily_family"] and not ensemble and not (stage=="luca_choice" and actor=="Luca")
	if stage=="semi":
		var banner=get_node_or_null("FinalBanner") as Label
		if cursor=="win" and not banner:
			banner=Label.new()
			banner.name="FinalBanner"
			add_child(banner)
			banner.mouse_filter=Control.MOUSE_FILTER_IGNORE
			banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
			banner.grow_horizontal=Control.GROW_DIRECTION_BOTH
			banner.text="TO THE FINAL"
			banner.add_theme_font_size_override("font_size",52)
			banner.add_theme_color_override("font_color",Color("#ffe298"))
			banner.add_theme_constant_override("outline_size",5)
		if banner: banner.visible=cursor=="win"
	if stage=="eve" and actor=="Naib" and cursor!="notice1": $Portrait.hide()
	var line:String=current.text
	$Line.modulate.a=.4
	create_tween().tween_property($Line,"modulate:a",1.,.22)
	$Line.text=line.replace("{contact}",contact).replace("{name}",player_name).replace("{id}",player_id).replace("{health}",str(state.data.stats.health))
	if cursor in ["failed","loss"] and stage in ["assessment","finals","regular"]:
		$Line.text+="\n(Narration) Practice in the Training Room or buy supplies at the shop before your next match."
	if stage=="autumn_final" and cursor=="loss" and state.data.flags.get("autumn_bench",false):
		health_notice("Match guide","You sat out this final. On another run, resolve your health and team obligations before match day. "+state.defeat_guide(stage),func(): pass)
	if stage=="autumn_final" and cursor=="e5":
		health_notice("Match guide","Your Health reached 20 or below before the final. Rest at the dorm or use recovery supplies earlier in the season.",func(): pass)
	if cursor=="warning" and stage=="teamwork":
		health_notice("Health check","Health: %d. Rest before your assessment." % int(state.data.stats.health),func(): pass)
	if typing: typing.kill()
	$Line.visible_ratio=0
	typing=create_tween()
	typing.tween_property($Line,"visible_ratio",1.,$Line.text.length()/(characters_per_second*float([.58,1.,2.1][Preferences.values.speed])))
	line_wait=0
	if current.has("options") and Preferences.values.pause_choice:auto_play=false
	var options:Array=current.get("options",[])
	for i in (4 if autumn_stage!="" else 3):
		var button:Button=get_node("Choice%d" % i)
		button.visible=i<options.size()
		get_node("ChoiceFrame%d" % i).visible=button.visible
		if button.visible: button.text=str(options[i].text).replace("{name}",player_name).replace("{contact}",contact)

func set_background(id:String) -> void:
	if background==id: return
	if abyss_stage!="" or (stage=="autumn_final" and id.begins_with("image")):
		$Entrance.texture=load(ABYSS_DIR+id)
		$Entrance.show()
		for layer in [$BaseMap,$Backstage,$Doorway]: layer.hide()
		background=id
		return
	if autumn_stage!="":
		var path:String=AUTUMN_DIR+id+".png"
		if id in ["01","09","28"]: path=SUMMER_DIR+id+".png"
		if id=="meeting": path="res://oph_new/modules/story/season/meeting.png"
		if id=="backroom": path="res://oph_new/modules/story/assessment/prep.png"
		$Entrance.texture=load(path)
		$Entrance.show()
		for layer in [$BaseMap,$Backstage,$Doorway]: layer.hide()
		background=id
		return
	if summer_stage!="":
		$Entrance.texture=load("res://oph_new/modules/story/season/meeting.png" if id=="meeting" else SUMMER_DIR+id+".png")
		$Entrance.show()
		for layer in [$BaseMap,$Backstage,$Doorway]: layer.hide()
		background=id
		return
	var layers:Dictionary={"gate":$Entrance,"map":$BaseMap,"backstage":$Backstage,"doorway":$Doorway}
	if slide: slide.kill()
	var incoming:Control=layers[id]
	for key in layers:
		var layer:Control=layers[key]
		layer.position.x=0
		layer.visible=key==id or key==background
	if background!="":
		var outgoing:Control=layers[background]
		incoming.position.x=size.x
		slide=create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		slide.tween_property(outgoing,"position:x",-size.x,transition_seconds)
		slide.tween_property(incoming,"position:x",0.,transition_seconds)
		slide.chain().tween_callback(outgoing.hide)
	background=id

func advance() -> void:
	if asleep or health_blocked(): return
	if history.visible: return
	if $Line.visible_ratio<1:
		typing.kill()
		$Line.visible_ratio=1
		return
	if current.has("options"): return
	if visit!="" and current.next=="exit":
		leave()
		return
	if assessment and current.next=="retry":
		if checkpoint("trial",{},entries): leave()
		return
	if abyss_stage!="" and cursor=="trial":
		start_story_game()
		return
	if current.next=="done" and cursor!="settlement" and chat_member=="":
		show_node("settlement")
		return
	if current.next=="done":
		var log_copy:=entries.duplicate()
		log_copy.append({"speaker":$Speaker.text,"text":$Line.text})
		if finishing: return
		var previous:int=state.data.get("level",1)
		if replay or checkpoint("done",{},log_copy):
			finishing=true
			if int(state.data.get("level",1))>previous:
				health_notice("Level up","Congratulations! You reached level %d."%state.data.level,leave)
			else: leave()
	elif assessment and current.next=="trial":
		show_node("trial")
		if cursor=="trial": start_story_game()
	else: show_node(current.next)

func choose(index:int) -> void:
	if asleep or health_blocked(): return
	var options:Array=current.get("options",[])
	if history.visible or index<0 or index>=options.size(): return
	var option:Dictionary=options[index]
	var target:String=option.next if option.get("only_reply_for",contact)==contact else option.otherwise
	if visit=="Dorm":
		if target=="exit": leave()
		else: sleep_cycle(option)
		return
	if target=="play" and stage in ["training","assessment","regular","finals","temptation","autumn_final"]:
		if state.replay_locked(stage):
			health_notice("Replay limit",state.defeat_guide(stage),leave)
			return
		start_story_game()
		return
	show_node(target,option)

func open_history() -> void:
	if typing and typing.is_valid(): typing.pause()
	var shown:=entries.duplicate()
	var partial: String=$Line.text.left($Line.visible_characters) if $Line.visible_ratio<1 else $Line.text
	if not partial.is_empty(): shown.append({"speaker":$Speaker.text,"text":partial})
	history.display(shown)

func checkpoint(target:String, option:Dictionary, log_entries:Array) -> bool:
	if visit!="":
		if target=="drop" and state.data.get("meal_period","")!=state.training_period():
			var previous:Dictionary=state.data.duplicate(true)
			state.data.meal_period=state.training_period()
			state.data.stats.health=mini(100,state.data.stats.health+1)
			if not state.save_state():
				state.data=previous
				return false
			nodes.drop.text="A warm meal after practice. Health +1 (up to 100)."
		return true
	if chat_member!="":
		if option.is_empty(): return true
		if chat_used(): return true
		var backup:Dictionary=state.data.duplicate(true)
		if not state.data.has("chat_rewards"): state.data.chat_rewards={}
		state.data.chat_rewards[chat_member]=state.data.completed.size()
		var old:int=state.data.affinity[chat_member]
		state.data.affinity[chat_member]=old+int(option.change)
		if randf()<0.25:
			state.data.salary+=10
			nodes[target].text+=" Here, take ¥10 for your next coffee."
		if state.save_state(): return true
		state.data=backup
		return false
	if autumn_stage!="" and stage=="lily_family" and target=="settlement" and cursor!="":
		return state.training_checkpoint(target,{"growth":2,"stats":{"operation":3,"reaction":3,"awareness":3,"mentality":3,"teamwork":3,"health":-2}},log_entries,stage,contact)
	if target=="settlement" and cursor!="":
		var before:int=state.data.stats.health
		state.data.stats.health=maxi(0,before-5)
		var ok:bool=state.training_checkpoint(target,{},log_entries,stage,contact) if training else state.checkpoint(target,{},contact,log_entries)
		if not ok: state.data.stats.health=before
		return ok
	var effects:Dictionary=option.get("effects",{})
	if assessment and target=="final" and cursor!="":
		effects={"growth":3,"stats":{"operation":5,"awareness":5,"reaction":5,"teamwork":5,"mentality":5,"health":5},"affinity":{"Naib":2,"Qi":2,"Luca":2,"Lily":2}}
	if summer_stage!="":
		effects=effects.duplicate(true)
		if target in ["wrist","again"]: effects.flags={target:true}
		if stage=="regular" and cursor=="win": effects.affinity={"Naib":2,"Qi":2,"Luca":2,"Lily":2}
		if stage=="regular" and target=="92" and cursor!="":
			effects.growth=1
			effects.stats={"operation":2,"awareness":2,"reaction":2,"teamwork":2,"mentality":2,"health":2}
		if stage=="finals" and target=="130" and cursor!="":
			effects.growth=2
			effects.affinity={"Naib":5,"Qi":5,"Luca":5,"Lily":5}
			effects.stats={"operation":3,"awareness":3,"reaction":3,"teamwork":3,"mentality":3,"health":3}
	if autumn_stage!="":
		effects=effects.duplicate(true)
		if target in ["again","truth","pain"]:
			effects.flags=effects.get("flags",{}).duplicate()
			effects.flags["autumn_"+target]=true
		if target=="supper" and cursor!="": effects.stats={"health":5}
		if target in ["e2","e5"]: effects.flags={"pending_ending":target.to_upper()}
		if target=="loss" and cursor=="bench": effects.flags={"autumn_loss":true}
	if abyss_stage!="" and cursor!="" and target!=cursor:
		if target in ["E3","E4","E5","leagueLeak"]: effects={"flags":{"pending_ending":"E4" if target=="leagueLeak" else target,"ending_stage":stage}}
		if target=="notice": effects={"affinity":{"Naib":-5},"stats":{"operation":-3,"awareness":-3,"reaction":-3,"teamwork":-3,"mentality":-3,"health":-3},"flags":{"abyss_warning":true}}
		if target=="combo": effects={"flags":{"abyss_combo":true}}
		if stage=="grand" and current.get("next","")=="epilogue":
			var who:=top_bond()
			effects={"affinity":{who:100-int(state.data.affinity[who])}}
	if training: return state.training_checkpoint(target,effects,log_entries,stage,contact)
	return state.checkpoint(target,option,contact,log_entries)

func summary_text() -> String:
	var base:Dictionary=state.data.stage_starts[stage]
	var changes:=PackedStringArray()
	for group in ["stats","affinity"]:
		for key in state.data[group]:
			var diff:=int(state.data[group][key])-int(base[group].get(key,0))
			if diff: changes.append("%s%s %+d"%[str(key).capitalize()," Bond" if group=="affinity" else "",diff])
	for key in ["match_growth","primary_growth"]:
		var diff:=int(state.data.get(key,0))-int(base.get(key,0))
		if diff: changes.append(("Match profile" if key=="match_growth" else "Role axis")+" +%d"%diff)
	if summer_stage!="":
		for key in ["salary","arcade_xp"]:
			var delta_value:=int(state.data.get(key,0))-int(base.get(key,0))
			if delta_value: changes.append(("%s %+d"%["Salary" if key=="salary" else "Power",delta_value]))
		for axis in ["kite","decode"]:
			var points:=int(state.data.get("training_axis_points",{}).get(axis,0))-int(base.get("training_axis_points",{}).get(axis,0))
			if points: changes.append("%s %+d"%[axis.capitalize(),points])
	return "Stage results (includes Health -5): "+", ".join(changes)

func chat_nodes() -> Dictionary:
	var lines:Dictionary={"Naib":["Help me carry the water back?","I'll take this end.","Do it yourself."],"Qi":["Will you taste the soup before I serve it?","Of course. Pass me a spoon.","Find someone else."],"Luca":["Try my new timing drill? I need a second opinion.","Let's test it together.","Sounds like a waste of time."],"Lily":["Stay for the start of my stream?","I'll cheer you on.","Don't drag me into this."]}
	var words:Array=lines[chat_member]
	return {"start":{"background":"map","speaker":chat_member,"text":words[0],"options":[{"text":words[1],"next":"warm","change":2},{"text":words[2],"next":"cold","change":-1}]},"warm":{"background":"map","speaker":chat_member,"text":"Thanks. That means a lot.  (Bond +2)","next":"done"},"cold":{"background":"map","speaker":chat_member,"text":"...Okay. I'll leave you to it.  (Bond -1)","next":"done"}}

func health_blocked() -> bool:
	if abyss_stage!="" or autumn_stage!="" or visit!="" or chat_member!="" or cursor=="settlement" or int(state.data.stats.health)>=STATE.STORY_HEALTH_MIN: return false
	health_notice("Health warning","Health too low. Rest at the Team Base dormitory or seek treatment outside immediately.",leave)
	return true

func health_notice(title:String,message:String,acknowledge:Callable) -> void:
	var sheet:=preload("../daylight/page.gd").new()
	add_child(sheet)
	sheet.add_child(sheet.canvas)
	var popup:=sheet.dialog_box(title,message,"OK",acknowledge,false)
	popup.popup_hide.connect(sheet.queue_free)

var launching_game:=false

func start_story_game() -> void:
	if launching_game: return
	if stage=="grand":
		if state.grand_attempts_left()==0:
			if state.record_story_game(stage,false): show_node("loss")
			return
		if not state.begin_grand_attempt():
			health_notice("Save failed","Please try again.",func(): pass)
			return
	launching_game=true
	Arcade.level_index=2 if stage in ["finals","autumn_final","semi","grand"] else (1 if stage in ["regular","temptation"] else 0)
	Arcade.companion_index=["Lily","Luca","Naib","Qi"].find(contact)
	get_tree().set_meta("arcade_story",stage)
	get_tree().change_scene_to_file.call_deferred("res://oph_new/modules/arcade/scenes/level.tscn")

func chat_used() -> bool:
	return state.data.get("chat_rewards",{}).get(chat_member,-1)==state.data.completed.size()

func sleep_cycle(option:Dictionary) -> void:
	asleep=true
	var cover:=ColorRect.new()
	cover.color=Color.BLACK
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.modulate.a=0
	add_child(cover)
	var fade:=create_tween()
	fade.tween_property(cover,"modulate:a",1.0,0.5)
	await fade.finished
	var previous:Dictionary=state.data.duplicate(true)
	var count:int=state.data.get("naps",0) if state.data.get("nap_period","")==state.training_period() else 0
	state.data.naps=count+1
	state.data.nap_period=state.training_period()
	state.data.stats.health=mini(100,int(state.data.stats.health)+3)
	if state.save_state():
		var who:String=Visits.WAKING.keys().pick_random()
		nodes.wake=Visits.rest_choice(Visits.line(who,Visits.WAKING[who],""))
		show_node("last" if count+1>=3 else "wake",option)
	else:
		state.data=previous
		$Line.text="Could not save. Please try again."
	var dawn:=create_tween()
	dawn.tween_property(cover,"modulate:a",0.,0.5)
	await dawn.finished
	cover.queue_free()
	asleep=false

func show_champions() -> void:
	group_cast=Control.new()
	add_child(group_cast)
	move_child(group_cast,$Portrait.get_index()+1)
	group_cast.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	group_cast.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var lineup:=["Lily","Luca","Qi","Naib"]
	for i in lineup.size():
		var art:=TextureRect.new()
		group_cast.add_child(art)
		art.texture=load("res://oph_new/modules/story/arrival/art/%s.png"%lineup[i])
		art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.anchor_left=0.23*i
		art.anchor_right=art.anchor_left+0.31
		art.anchor_top=0.14
		art.anchor_bottom=1.12
		art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var title:=Label.new()
	group_cast.add_child(title)
	title.anchor_right=1.0
	title.anchor_top=.40
	title.anchor_bottom=.53
	title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	title.text="AUTUMN CHAMPION" if autumn_stage!="" else "SUMMER CHAMPION"
	title.add_theme_color_override("font_color",Color("#ffe298"))
	title.add_theme_color_override("font_outline_color",Color("#664521"))
	title.add_theme_constant_override("outline_size",5)
	title.add_theme_font_size_override("font_size",48)

func translate_saved_history() -> void:
	var lookup:Dictionary={}
	for source in preload("season/summer/legacy_lines.json").data:
		var target:String=preload("season/summer/legacy_lines.json").data[source]
		var translated:=target.replace("{name}",player_name).replace("{contact}",contact)
		lookup[source]=translated
		lookup[source.replace("{name}",player_name).replace("{contact}",contact)]=translated
	for entry in entries:
		entry.text=lookup.get(entry.text,entry.text)
		entry.speaker={"主持人":"Host","玛尔塔":"Martha"}.get(entry.speaker,entry.speaker)

func autumn_target(target:String) -> String:
	var flags:Dictionary=state.data.flags
	var hp:=int(state.data.stats.health)
	match target:
		"start":
			if stage=="qi_angry": return "truth" if flags.get("fixed_match",false) or flags.get("leaked_tactics",false) else "dinner"
			if stage=="autumn_final" and hp<=20: return "e5"
		"pain_check":
			return "pain" if hp<30 or (flags.get("concealed_injury",false) and hp<50) else "meal_end"
		"seat_check": return "bench" if flags.get("autumn_bench",false) else "seat"
		"leak_check": return "warning" if flags.get("leaked_tactics",false) else "trial"
		"family_check": return "hug" if flags.get("simon_support",false) else "wave"
		"qualify": return "qualified" if flags.get("autumn_win",false) or flags.get("summer_win",false) else "e2"
	return target


func top_bond() -> String:
	var who:=contact
	for member in ["Naib","Qi","Luca","Lily"]:
		if state.data.affinity[member]>state.data.affinity[who]: who=member
	return who

func abyss_target(target:String) -> String:
	var flags:Dictionary=state.data.flags
	match target:
		"audit":
			if flags.get("fixed_match",false): return "E3"
			if flags.get("leaked_tactics",false): return "leagueLeak"
			if int(flags.get("boost_count",0))>=2: return "E4"
			if flags.get("playing_injured",false) and state.data.stats.health<40: return "E5"
			return "notice" if int(flags.get("boost_count",0))==1 else "roof"
		"start":
			if stage=="semi": return contact
		"partner": return contact
		"bond_check": return "combo" if int(state.data.affinity[contact])>60 else "trial"
		"jack_check": return "jack" if flags.get("jack_attends",false) else "trial"
		"epilogue":
			var who:=top_bond()
			if who=="Luca": return "airport" if flags.get("luca_dream",false) else "letter" if flags.get("luca_wavers",false) else "remote"
			if who=="Qi" and flags.get("read_Qi",false): return "remember"
			return who
	return target

func play_abyss_music(track:String) -> void:
	var path:String={"opening":"res://OPH_audio/opening_bgm.ogg","cello":SUMMER_DIR+"rooftop.ogg","violin":SUMMER_DIR+"midnight.ogg","stream":SUMMER_DIR+"stream.ogg","regular":SUMMER_DIR+"regular.ogg","finals":SUMMER_DIR+"finals.ogg"}.get(track,ABYSS_DIR+track+".ogg")
	AudioManager.play_music(load(path))

var auto_play:bool=Preferences.values.auto
var line_wait:=0.
func remember_line():
	if cursor!="" and $Line.visible_ratio>=1:
		Preferences.read_lines[$Line.text]=true
func _exit_tree():
	remember_line()
	Preferences.save()
	if is_instance_valid(history) and not history.get_parent():history.free()
func _process(delta):
	if finishing or asleep or current.is_empty() or not is_visible_in_tree() or get_window().get_last_exclusive_window()!=get_window() or history.visible:return
	if current.has("options") or launching_game:return
	var skip:bool=Input.is_key_pressed(KEY_CTRL) and (not Preferences.values.read_only or Preferences.read_lines.has($Line.text))
	if not skip and (not auto_play or $Line.visible_ratio<1):return
	line_wait+=delta
	if line_wait>=(.12 if skip else float(Preferences.values.delay)):
		line_wait=0
		advance()
func _unhandled_key_input(event):
	if not event is InputEventKey or not event.pressed or event.echo or current.is_empty():return
	match event.keycode:
		KEY_H:open_history()
		KEY_ESCAPE:
			if history.visible:history.hide()
			else:leave()
		KEY_A:auto_play=not auto_play
		KEY_SPACE:advance()
		_:return
	get_viewport().set_input_as_handled()
