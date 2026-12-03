extends "../../story/dialogue.gd"

var who:String
var idx:int
var episode:Dictionary
var gains:Dictionary={}
var completion:String
const DIR="res://oph_new/modules/members/stories/"

func _ready():
	state=STATE.for_scene(self)
	who=get_tree().get_meta("member_selected","Naib")
	idx=get_tree().get_meta("bond_index",0)
	if not state.bond_open(who,idx):
		leave.call_deferred()
		return
	player_name=state.data.name
	var profile:=ConfigFile.new()
	profile.load("user://player_profile.cfg")
	player_look=int(profile.get_value("player","portrait",-1))
	episode=load(DIR+who+".json").data[idx]
	nodes=episode.nodes
	completion="bond_%s_%d"%[who,idx]
	AudioManager.play_music(load(DIR+who+".ogg"))
	add_child(history)
	$Review.pressed.connect(open_history)
	history.popup_hide.connect(func(): if typing and typing.is_valid(): typing.play())
	$Exit.pressed.connect(leave)
	$Advance.pressed.connect(advance)
	for i in 3: get_node("Choice%d"%i).pressed.connect(choose.bind(i))
	show_node("start")

func set_background(id:String):
	if id==background:return
	background=id
	if id=="9": $Entrance.texture=preload("../../story/season/summer/09.png")
	elif id=="8": $Entrance.texture=load(DIR+"Naib3.webp")
	else: $Entrance.texture=load(DIR+who+id+".webp")
	$Entrance.show()
	for layer in [$Doorway,$BaseMap,$Backstage]:layer.hide()

func show_node(target:String,option:Dictionary={}):
	if finishing:return
	for key in option.get("effects",{}): gains[key]=int(gains.get(key,0))+int(option.effects[key])
	if target=="done":
		finish_episode()
		return
	super.show_node(target,option)
	if (who=="Naib" and idx==0) or (who=="Lily" and idx<2): $Portrait.hide()

func checkpoint(_target:String,_option:Dictionary,_log:Array)->bool:
	return true

func health_blocked()->bool:
	return false

func advance():
	if finishing or history.visible:return
	if $Line.visible_ratio>=1 and not current.has("options") and current.next=="done":
		finish_episode()
	else: super.advance()

func finish_episode():
	finishing=true
	if state.data.flags.get(completion,false):
		leave()
		return
	var before:Dictionary=state.data.duplicate(true)
	var totals:=gains.duplicate()
	for key in episode.reward: totals[key]=int(totals.get(key,0))+int(episode.reward[key])
	for key in totals:
		var amount:int=totals[key]
		if key=="bond" or key in ["Lily","Luca","Naib","Qi"]:
			var recipient:String=who if key=="bond" else str(key)
			state.data.affinity[recipient]=clampi(state.data.affinity[recipient]+amount,0,100)
		elif key=="health":state.data.stats.health=clampi(state.data.stats.health+amount,0,100)
		elif key=="all":
			for stat in state.data.stats:
				if stat!="health":state.data.stats[stat]+=amount
		else:
			if not state.data.has("training_axis_points"):state.data.training_axis_points={}
			state.data.training_axis_points[key]=int(state.data.training_axis_points.get(key,0))+amount
	state.data.flags[completion]=true
	if idx==0:state.data.flags["memory_"+who]=true
	if who=="Qi" and idx==1:state.data.flags.read_Qi=true
	if who=="Naib" and idx==1:state.data.flags.jack_attends=true
	if idx==1:state.data.flags["episode_two_"+who]=true
	var title:String={"Naib":"The Captain's Dinner Companion","Lily":"The Long-Distance Champion's Companion","Qi":"Shiyi's Fifth Felt Doll"}.get(who,"") if idx==2 else ""
	if title!="" and title not in state.data.achievements:state.data.achievements.append(title)
	if not state.save_state():
		state.data=before
		finishing=false
		return
	var report:=PackedStringArray()
	for key in totals:report.append("%s %+d"%[str(key).capitalize(),totals[key]])
	if title!="":report.append("Title unlocked · "+title)
	health_notice("Episode complete"," · ".join(report),leave)

func leave():
	AudioManager.play_music(preload("res://OPH_audio/opening_bgm.ogg"))
	get_tree().change_scene_to_file.call_deferred("res://oph_new/modules/members/members.tscn")
