extends Node
# Shared player state; future changes belong here.
const SAVE_PATH := "user://oph_player_state_v1.cfg"
var data: Dictionary = {}
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_state()
var clock_seconds := 0.0
func _process(delta:float) -> void:
	if self != get_node_or_null("/root/PlayerState"): return
	clock_seconds += delta / maxf(Engine.time_scale,0.001)
	if clock_seconds >= 60.0:
		flush_online_time()

func _exit_tree() -> void:
	if clock_seconds > 0: flush_online_time()

func flush_online_time() -> void:
	var old := data.duplicate(true)
	var elapsed := clock_seconds + float(data.get("online_remainder",0.0))
	var hours := floori(elapsed / 3600.0)
	data.online_remainder = fmod(elapsed,3600.0)
	if hours > 0: data.stats.health = mini(100,int(data.stats.health)+5*hours)
	if save_state(): clock_seconds = 0.0
	else: data = old

func load_state() -> void:
	var f := ConfigFile.new()
	if f.load(SAVE_PATH) == OK:
		data = f.get_value("state", "data", {})
	else:
		data = fresh_profile()
	var identity := ConfigFile.new()
	if identity.load("user://player_profile.cfg") == OK:
		data["name"] = identity.get_value("player","name",data.get("name","Player"))
	if not data.has("health_initialized"):
		if int(data["stats"].get("health",0)) == 0:
			data["stats"]["health"] = 70
		data["health_initialized"] = true
	migrate_training(data, identity)
	for snapshot in data.get("stage_starts", {}).values():
		migrate_training(snapshot, identity)
	if not data.has("salary"): data.salary=3000+50*data.completed.size()
	for snap in data.get("stage_starts",{}).values():
		if not snap.has("salary"): snap.salary=3000+50*snap.completed.size()
	resume_extended_arrival()
	refresh_xp(data)

func save_state() -> bool:
	preload("forum/feed.gd").update(data)
	refresh_xp(data)
	var f := ConfigFile.new()
	f.set_value("state", "data", data)
	return f.save(SAVE_PATH) == OK
func apply_choice(id: String, stat: String, amount: int) -> bool:
	var flags: Dictionary = data["flags"]
	if flags.has("arrival_choice"): return true
	var old := data.duplicate(true)
	flags["arrival_choice"] = id
	data["stats"][stat] = int(data["stats"].get(stat,0)) + amount
	if not save_state():
		data = old
		return false
	return true

# Migrate the former ending to the first new scene. Keep all earned rewards.
func resume_extended_arrival() -> void:
	if not data.flags.get("arrival_extended",false) and arrival_done():
		data.flags.base_unlocked = true
		data.completed.erase("arrival")
		data.arrival_cursor = "meet_Naib"

# Use the same state in projects with or without the optional autoload.
static func for_scene(scene_host: Node) -> Node:
	var shared = scene_host.get_node_or_null("/root/PlayerState")
	if shared: return shared
	var local = load("res://oph_new/modules/player_state.gd").new()
	scene_host.add_child(local)
	return local

func arrival_done() -> bool:
	return "arrival" in data.completed or (data.flags.has("arrival_choice") and not data.has("arrival_cursor"))

func checkpoint(cursor: String, option: Dictionary = {}, contact: String = "", transcript: Variant = null) -> bool:
	var before := data.duplicate(true)
	if option.has("id") and not data.flags.has("arrival_choice"):
		data.flags.arrival_choice = option.id
		var points := int(option.get("naib_bond",option.get("contact_bond",0))) if contact=="Naib" else int(option.get("contact_bond",0))
		data.affinity[contact] = int(data.affinity.get(contact,0))+points
		data.affinity.Lily += int(option.get("lily_bond",0))
		data.stats.health += int(option.get("health",0))
	if cursor=="unlock": data.flags.base_unlocked=true
	if cursor=="bond" and not data.flags.get("arrival_team_bond",false):
		for member in ["Naib","Qi","Luca","Lily"]:
			data.affinity[member] = int(data.affinity.get(member,0))+2
		data.flags.arrival_team_bond=true
	if transcript != null: data.arrival_history = transcript
	data.arrival_cursor = cursor
	if cursor=="done" and not "arrival" in data.completed:
		data.flags.arrival_extended=true
		data.completed.append("arrival")
		data.salary=int(data.get("salary",3000))+50
		data.flags.base_unlocked=true
		data.story_node="training_1"
	if save_state(): return true
	data=before
	return false

func training_checkpoint(target:String, effects:Dictionary, transcript:Array, stage:String="training", contact:String="Luca") -> bool:
	var old:=data.duplicate(true)
	for group in ["stats","affinity"]:
		for key in effects.get(group,{}):
			var recipient:String=contact if key=="contact" else str(key)
			data[group][recipient]=int(data[group].get(recipient,0))+int(effects[group][key])
	if stage=="autumn_final" and target=="loss" and effects.get("flags",{}).get("autumn_loss",false): count_match(stage,false)
	if effects.get("refund",false):
		var refund:=int(data.flags.get("fix_fee",0))+int(data.flags.get("leak_fee",0))
		data.salary=int(data.salary)-refund
		data.flags.fix_fee=0
		data.flags.leak_fee=0
	if stage in ABYSS and target=="done" and data.flags.has("pending_ending"):
		data.ending=data.flags.pending_ending
		if data.ending=="E1": data.flags.ending_he=true
	if stage=="autumn_final" and target=="done":
		if data.flags.has("pending_ending"): data.ending=data.flags.pending_ending
		else:
			data.flags.abyss_result_earned=true
			data.flags.abyss_qualified=qualifying_training()>=3
	for flag in effects.get("flags",{}): data.flags[flag]=effects.flags[flag]
	data.salary=int(data.get("salary",3000))+int(effects.get("salary",0))
	data.arcade_xp=int(data.get("arcade_xp",0))+int(effects.get("xp",0))
	for axis in effects.get("axes",{}):
		if not data.has("training_axis_points"): data.training_axis_points={}
		data.training_axis_points[axis]=int(data.training_axis_points.get(axis,0))+int(effects.axes[axis])
	data.stats.health=clampi(data.stats.health,0,100)
	if effects.has("plan"):
		data.training_plan=effects.plan
		if effects.plan=="team" and not data.has("team_plan_bond"):
			grant_plan_bond(data)
	if effects.has("item"): data.inventory[effects.item]=int(data.inventory.get(effects.item,0))+1
	data.match_growth=int(data.get("match_growth",0))+int(effects.get("growth",0))
	data.primary_growth=int(data.get("primary_growth",0))+int(effects.get("primary",0))
	if effects.has("clue"): data.flags.oph_first_roster_clue=true
	if stage=="training" and target=="chat": data.flags.free_chat=true
	if target=="done" and not stage in data.completed:
		data.completed.append(stage)
		var chapter := 0
		if stage == "assessment": chapter = 2
		elif stage == "finals": chapter = 3
		elif stage == "autumn_final" and data.flags.get("abyss_qualified",false) and not run_ended(): chapter = 4
		if chapter > 0: data.pending_chapter_notice = chapter
		data.salary=int(data.get("salary",3000))+50
		data.story_node=stage+"_complete"
	data[stage+"_cursor"]=target
	data[stage+"_history"]=transcript
	if save_state(): return true
	data=old
	return false

const AUTUMN=["offer","luca_choice","temptation","qi_angry","lily_family","autumn_final"]
const ABYSS=["eve","groups","semi","grand"]
const AUTUMN_POWER=215

func run_ended() -> bool:
	return not str(data.get("ending","")).is_empty() or data.flags.get("ending_he",false)

func replay_locked(stage:String) -> bool:
	if stage=="grand": return false # The final uses its own four-attempt budget.
	return int(data.get("match_failures",{}).get(stage,0))>=3

func story_entry_locked(stage:String) -> bool:
	if run_ended(): return true
	if data.flags.has("pending_ending") and stage!=data.flags.get("ending_stage","autumn_final"): return true
	if not replay_locked(stage): return false
	# Keep the already judged loss readable after returning to the directory.
	var cursor:String=data.get(stage+"_cursor","")
	return stage in data.completed or cursor in ["","start","trial","drill","done"]

const STORY_HEALTH_MIN := 35

func health_allows(stage:String) -> bool:
	return int(data.stats.health)>=STORY_HEALTH_MIN or stage in ["qi_angry","autumn_final","eve"] or (stage=="lily_family" and data.flags.get("playing_injured",false))

func begin_stage(stage:String,contact:String) -> bool:
	if story_entry_locked(stage): return false
	var before:=data.duplicate(true)
	var book:Dictionary=data.get("stage_starts",{})
	if not book.has(stage):
		var baseline:=data.duplicate(true)
		baseline.erase("stage_starts")
		# Earlier releases have no snapshots. Undo recorded chapter choices in reverse order.
		for key in ["grand","semi","groups","eve","autumn_final","lily_family","qi_angry","temptation","luca_choice","offer","finals","regular","midnight","stream","season","assessment","teamwork","training","arrival"]:
			if baseline.has(key+"_cursor") or key in baseline.completed:
				if key=="training":
					var logs:Array=baseline.get("training_history",[])
					for entry in logs:
						for node in preload("story/training/day1.json").data.nodes.values():
							for choice in node.get("options",[]):
								if entry.text!=choice.text: continue
								var effects:Dictionary=choice.effects
								for group in ["stats","affinity"]:
									for field in effects.get(group,{}):
										baseline[group][field]-=int(effects[group][field])
								baseline.match_growth=int(baseline.get("match_growth",0))-int(effects.get("growth",0))
					baseline.flags.erase("free_chat")
					baseline.flags.erase("oph_first_roster_clue")
				if key=="arrival":
					var id:String=baseline.flags.get("arrival_choice","")
					if id in ["champion","nervous"]: baseline.affinity[contact]-=10 if id=="champion" and contact=="Naib" else 5
					if id=="hungry":
						baseline.stats.health-=5
						baseline.affinity.Lily-=3
					if baseline.flags.has("arrival_team_bond"):
						for who in baseline.affinity: baseline.affinity[who]-=2
					for flag in ["arrival_choice","arrival_team_bond","arrival_extended","base_unlocked"]: baseline.flags.erase(flag)
				baseline.completed.erase(key)
				baseline.erase(key+"_cursor")
				baseline.erase(key+"_history")
			if key==stage: break
		book[stage]=baseline
	if stage in data.completed:
		var online_remainder:float=data.get("online_remainder",0.0)
		var failures:Dictionary=data.get("match_failures",{}).duplicate()
		var bought:=int(data.get("photo_bought",0))
		var photos:=int(data.inventory.get("rewind_photo",0))
		data=book[stage].duplicate(true)
		data.match_failures=failures
		data.photo_bought=bought
		data.inventory.rewind_photo=photos
		data.online_remainder=online_remainder
		var order:=["arrival","training","teamwork","assessment","season","stream","midnight","regular","finals"]+AUTUMN+ABYSS
		for i in range(order.find(stage)+1,order.size()): book.erase(order[i])
	data.stage_starts=book
	if save_state(): return true
	data=before
	return false

func recover_health() -> void:
	var previous:int=data.stats.health
	data.stats.health=maxi(previous,30)
	if not save_state(): data.stats.health=previous

static func refresh_xp(record:Dictionary) -> void:
	var total:=int(record.get("arcade_xp",0))
	for id in record.get("completed",[]):
		total+=20 if id in ["assessment","finals","autumn_final","grand"] else 15
	var level:=1+floori(total/100.0)
	record.power=total
	record.level=level
	record.xp=total%100
	record.xp_next=100
	record.rank="God's Right Hand" if level>=5 else ("MVP" if level>=4 else ("Golden Rookie" if level>=2 else "Rookie"))

const PLAN_STATS := {"focus":["operation","awareness"], "balance":["awareness","reaction"], "team":["teamwork","mentality"]}
const RADAR_KEYS := ["decode","kite","assist","rescue"]

static func grant_plan_bond(record:Dictionary) -> void:
	var members := ["Naib","Qi","Luca","Lily"]
	var seed_text := str(record.get("id","")) + "/" + str(record.get("member",""))
	var who:String = members[seed_text.hash() % members.size()]
	record.affinity[who] = int(record.affinity.get(who,0)) + 3
	record.team_plan_bond = who

static func migrate_training(record:Dictionary, identity:ConfigFile) -> void:
	if record.get("training_rules",0) >= 2: return
	var guide:String = str(identity.get_value("player","member",record.get("member","Luca")))
	record.affinity[guide] = int(record.affinity.get(guide,0)) + 3
	if record.get("training_plan","")=="team" and not record.has("team_plan_bond"):
		grant_plan_bond(record)
	record.training_rules = 2

func training_period() -> String:
	return str(data.completed.back()) if not data.completed.is_empty() else "start"

func training_used() -> int:
	return int(data.get("training_uses",{}).get(training_period(),0))

func remaining_training() -> int:
	return maxi(0,3 + int(data.get("training_extensions",{}).get(training_period(),0)) - training_used())

func record_arcade_result(result:Dictionary) -> bool:
	if not PLAN_STATS.has(data.get("training_plan","")) or remaining_training()==0 or data.has("pending_training"): return true
	var before := data.duplicate(true)
	if result.passed:
		data.pending_training = {"perfect":result.perfect,"period":training_period(),"plan":data.training_plan}
	else:
		# Failure keeps the slot. Each slot pays its consolation only once.
		var slot := "%s/%s" % [training_period(),training_used()]
		if data.get("training_loss_slot","")==slot: return true
		data.training_loss_slot=slot
		data.salary=int(data.get("salary",3000))+5
		data.arcade_xp=int(data.get("arcade_xp",0))+3
	if save_state(): return true
	data=before
	return false

func training_budget() -> int:
	var pending:Dictionary=data.get("pending_training",{})
	return int({"focus":4,"balance":0,"team":6}.get(pending.get("plan",""),0)) + (2 if pending.get("perfect",false) else 0)

func claim_training(main:String, free:Dictionary) -> bool:
	var pending:Dictionary=data.get("pending_training",{})
	if pending.is_empty() or main not in RADAR_KEYS: return false
	var plan:String=pending.plan
	var spent:=0
	for key in free:
		if key not in RADAR_KEYS or typeof(free[key])!=TYPE_INT or free[key]<0: return false
		spent+=free[key]
	if spent!=training_budget(): return false
	var before:=data.duplicate(true)
	var gains:Dictionary=data.get("training_axis_points",{}).duplicate()
	for key in RADAR_KEYS:
		var fixed:=0
		if key==main: fixed=6 if plan=="focus" else 4
		elif plan=="balance": fixed=2
		gains[key]=int(gains.get(key,0))+fixed+int(free.get(key,0))
	data.training_axis_points=gains
	for key in ["operation","awareness","reaction","teamwork","mentality"]:
		data.stats[key]+=3 if key in PLAN_STATS[plan] else 2
	data.arcade_xp=int(data.get("arcade_xp",0))+5
	var used:Dictionary=data.get("training_uses",{}).duplicate()
	used[pending.period]=int(used.get(pending.period,0))+1
	data.training_uses=used
	data.salary=int(data.get("salary",3000))+(20 if pending.perfect else 10)
	data.training_clears=int(data.get("training_clears",0))+1
	if data.flags.get("abyss_result_earned",false) and not data.flags.get("abyss_qualified",false) and qualifying_training()>=3:
		data.flags.abyss_qualified=true
		data.pending_chapter_notice=4
	data.erase("pending_training")
	if save_state(): return true
	data=before
	return false

func redeem_training_pass() -> bool:
	if remaining_training()>0 or data.has("pending_training") or int(data.inventory.get("training_pass",0))<1: return false
	var before:=data.duplicate(true)
	data.inventory.training_pass-=1
	var extensions:Dictionary=data.get("training_extensions",{}).duplicate()
	extensions[training_period()]=int(extensions.get(training_period(),0))+1
	data.training_extensions=extensions
	if save_state(): return true
	data=before
	return false

const GRAND_ATTEMPT_LIMIT:=4

func grand_attempts_left() -> int:
	return maxi(0,GRAND_ATTEMPT_LIMIT-int(data.get("grand_attempts",0)))

func begin_grand_attempt() -> bool:
	if grand_attempts_left()==0 or run_ended(): return false
	if data.get("grand_cursor","") not in ["trial","loss"]: return false
	var previous:=data.duplicate(true)
	data.grand_attempts=int(data.get("grand_attempts",0))+1
	data.grand_cursor="trial"
	if data.flags.get("ending_stage","")=="grand":
		data.flags.erase("pending_ending")
		data.flags.erase("ending_stage")
	if save_state(): return true
	data=previous
	return false

func record_story_game(stage:String,passed:bool) -> bool:
	if stage in ["regular","finals","temptation","autumn_final","semi","grand"]:
		if data.get(stage+"_cursor","")!="trial": return false
		var previous:=data.duplicate(true)
		var won:=passed
		if stage=="grand": won=passed and final_power()>=120
		if stage in ["semi","grand"] and (not won or stage=="grand"):
			data.flags.pending_ending="E1" if won else "E2"
			data.flags.ending_stage=stage
		if stage=="finals": won=passed and summer_final_eligible()
		if stage=="temptation" and data.flags.get("fixed_match",false): won=false
		if stage=="autumn_final": won=passed and autumn_final_eligible()
		count_match(stage,won)
		data[stage+"_cursor"]="win" if won else "loss"
		if stage=="temptation":
			data[stage+"_cursor"]="rigged" if data.flags.get("fixed_match",false) else ("praise" if won else "fair_loss")
			if data.flags.get("fixed_match",false):
				for who in ["Naib","Luca"]: data.affinity[who]-=5
				for stat in data.stats:
					if stat!="health": data.stats[stat]-=5
		if stage=="autumn_final":
			data.flags["autumn_win" if won else "autumn_loss"]=true
			if won:
				for who in data.affinity: data.affinity[who]+=5
		if stage=="finals": data.flags["summer_win" if won else "summer_loss"]=true
		if save_state(): return true
		data=previous
		return false
	var expected := "drill" if stage=="training" else "trial"
	if stage not in ["training","assessment"] or data.get(stage+"_cursor","")!=expected: return false
	if stage=="training" and not passed: return false
	var before:=data.duplicate(true)
	if stage=="assessment": count_match(stage,passed)
	if passed:
		data.arcade_xp=int(data.get("arcade_xp",0))+5
	elif not data.flags.get("assessment_loss_xp",false):
		data.flags.assessment_loss_xp=true
		data.arcade_xp=int(data.get("arcade_xp",0))+3
	data[stage+"_cursor"]=("result" if stage=="training" else "win") if passed else "failed"
	if stage=="training": data.match_growth=int(data.get("match_growth",0))+1
	if save_state(): return true
	data=before
	return false

# Each axis uses its own profile unit (seconds, percentage points or match averages).
func summer_final_eligible() -> bool:
	if int(data.power)<135: return false
	return radar_grew(3)

func radar_grew(required:int) -> bool:
	var growth:=int(data.get("match_growth",0))
	var role:String={"Kiter":"kite","Disruptor":"kite","Support":"assist","Rescuer":"rescue"}.get(data.get("position","Decoder"),"decode")
	var performance:=float(data.get("training_clears",0))
	for axis in RADAR_KEYS:
		var legacy:=int(data.get("extra_training",{}).get(axis,0))
		performance+=legacy*(1.0 if axis==role else 0.8)
		var points:=growth+legacy+int(data.get("training_axis_points",{}).get(axis,0))
		if axis==role: points+=int(data.get("primary_growth",0))
		if points<required: return false
	return growth+performance>=required

func fresh_profile() -> Dictionary:
	var profile := ConfigFile.new()
	profile.load("user://player_profile.cfg")
	var initial := clampi(25 - int(profile.get_value("player", "age", 25)), 0, 10)
	return {"version":1,"name":profile.get_value("player","name","Player"),"id":profile.get_value("player","id","Player_01"),"position":profile.get_value("player","position",""),"member":profile.get_value("player","member","Luca"),"stats":{"operation":initial,"awareness":initial,"reaction":initial,"teamwork":initial,"mentality":initial,"health":0},"affinity":{"Luca":0,"Qi":0,"Naib":0,"Lily":0},"inventory":{},"achievements":[],"flags":{},"completed":[],"story_node":"arrival_1"}

func autumn_final_eligible() -> bool:
	var compromised:bool=data.flags.get("fixed_match",false) or data.flags.get("leaked_tactics",false)
	return int(data.power)>=AUTUMN_POWER*(2 if compromised else 1) and radar_grew(8) and int(data.stats.health)>=40

func count_match(stage:String,won:bool) -> void:
	if not data.has("match_failures"): data.match_failures={}
	data.match_failures[stage]=0 if won else int(data.match_failures.get(stage,0))+1

func rewind_run() -> bool:
	var remaining:=int(data.inventory.get("rewind_photo",0))-1
	if remaining<0: return false
	var before:=data.duplicate(true)
	var profile:=ConfigFile.new()
	profile.load("user://player_profile.cfg")
	data=fresh_profile()
	data.stats.health=70
	data.health_initialized=true
	data.salary=3000
	data.inventory.rewind_photo=remaining
	data.photo_bought=before.get("photo_bought",0)
	migrate_training(data,profile)
	if save_state():
		clock_seconds=0
		return true
	data=before
	return false

func defeat_guide(stage:String) -> String:
	var advice:="Collect enough chips before the timer runs out, then reach the exit."
	if stage=="grand": advice+=" Win in 40 seconds with a final Power of at least 120. Your current final Power is %.1f."%final_power()
	if stage=="semi": advice+=" Reach the exit within 50 seconds on Extreme."
	if stage=="finals": advice+=" Win with at least 135 Power and three growth points on every radar axis."
	if stage=="autumn_final":
		var compromised:bool=data.flags.get("fixed_match",false) or data.flags.get("leaked_tactics",false)
		advice+=" Win with %d Power, eight growth points on every radar axis and Health 40 or above."%[AUTUMN_POWER*(2 if compromised else 1)]
	if stage=="temptation" and data.flags.get("fixed_match",false): advice="Accepting the bribe fixes the result. Refuse both offers to compete fairly."
	advice+=" Practice in the Training Room or buy supplies at the shop."
	if replay_locked(stage): advice+=" This stage has reached its replay limit."
	return advice

func final_power() -> float:
	var total:=float(data.power)+10*int(bool(data.flags.get("summer_win",false)))+10*int(bool(data.flags.get("autumn_win",false)))
	for key in data.stats:
		if key!="health": total+=0.2*float(data.stats[key])
	total+=6*int(data.get("match_growth",0))+int(data.get("primary_growth",0))+2*int(data.get("training_clears",0))
	var role:String={"Kiter":"kite","Disruptor":"kite","Support":"assist","Rescuer":"rescue"}.get(data.get("position",""),"decode")
	for key in RADAR_KEYS:
		total+=float(data.get("training_axis_points",{}).get(key,0))+float(data.get("extra_training",{}).get(key,0))*(3.0 if key==role else 2.6)
	return total

func second_season() -> bool:
	if data.get("ending","") not in ["E1","E2","E5"] or not data.stage_starts.has("season"): return false
	var old:=data.duplicate(true)
	var book:Dictionary=data.stage_starts.duplicate(true)
	for key in ["season","stream","midnight","regular","finals"]+AUTUMN+ABYSS: book.erase(key)
	data=old.stage_starts.season.duplicate(true)
	data.stage_starts=book
	data.qualification_offset=qualifying_training() + int(data.get("qualification_offset",0))
	data.affinity=old.affinity.duplicate()
	data.photo_bought=old.get("photo_bought",0)
	data.inventory.rewind_photo=old.inventory.get("rewind_photo",0)
	if save_state(): return true
	data=old
	return false

const ENDING_NAMES := {"E1":"Champions of the Abyss", "E2":"One Step Short", "E3":"Match Fixing", "E4":"Crossing the Line", "E5":"Retired Through Injury"}

func barred_from_team() -> bool:
	return data.get("ending","") in ["E3","E4"]

func match_in_progress() -> bool:
	if run_ended(): return false
	for stage in ["arrival","training","teamwork","assessment","season","stream","midnight","regular","finals"] + AUTUMN + ABYSS:
		if stage not in data.completed:
			return stage in ["regular","finals","autumn_final","groups","semi","grand"]
	return false

func ending_caption() -> String:
	var ending: String = data.get("ending","")
	if ending == "E2" and "eve" not in data.completed:
		return "Ending reached · The IVL Run Ends"
	return "Ending reached · " + str(ENDING_NAMES[ending]) if ENDING_NAMES.has(ending) else ""

func qualifying_training() -> int:
	var count:=0
	var periods:Dictionary=data.get("training_uses",{})
	for key in ["assessment","season","stream","midnight","regular","finals"]+AUTUMN:
		count+=int(periods.get(key,0))
	return maxi(0,count-int(data.get("qualification_offset",0)))

func bond_open(who:String, episode:int) -> bool:
	var required:String=["assessment","finals","qi_angry" if who=="Qi" else "offer"][episode]
	return not barred_from_team() and required in data.completed and int(data.affinity[who])>int([10,30,60][episode])
