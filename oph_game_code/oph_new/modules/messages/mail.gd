extends RefCounted

const BOOK = preload("chats.json")
const DIRECT = ["Naib","Qi","Luca","Lily","Coach","SRE Manager","Eli","Tracy","Mei","Ganji","Aesop","Martha","Richard","Norton","Partricia"]
const GROUPS = ["Team","IVL"]

static func display(who:String) -> String:
	if who == "Team": return "OPH Fighting"
	if who == "IVL": return "IVL Scrim Room"
	if who in ["Eli","Tracy","Mei","Ganji","Aesop"]: return "BLK. " + who
	if who in ["Martha","Richard","Norton","Partricia"]: return "SRE. " + who
	return who

static func box(d:Dictionary) -> Dictionary:
	if not d.has("messenger"):
		d.messenger = {"events":{}, "logs":{}, "unread":{}, "joined":{}, "friends":{}, "likes":{}, "comments":{}, "serial":0}
	return d.messenger

static func scan(d:Dictionary, tour_finished:bool) -> bool:
	var m := box(d)
	var ids:Array = []
	var c:Array = d.completed
	if tour_finished or not c.is_empty(): ids.append("welcome_"+str(d.member).to_lower())
	if m.joined.has("Team"): ids.append("team_intro")
	if "teamwork" in c: ids.append_array(["practice","night"])
	var assessed:bool = "assessment" in c or d.get("assessment_cursor","") in ["trial","win","failed","retry"] or int(d.get("match_failures",{}).get("assessment",0))>0
	if assessed: ids.append("rookie")
	if d.flags.get("assessment_loss_xp",false): ids.append("rookie_loss")
	if "assessment" in c: ids.append("rookie_win")
	if "assessment" in c or d.flags.get("assessment_loss_xp",false): ids.append("introductions")
	if m.joined.has("IVL"): ids.append("ivl_intro")
	for who in ["Martha","Tracy"]:
		if m.friends.get(who,"") == "accepted": ids.append(who.to_lower())
	for pair in [["stream","boost"],["regular","summer"],["luca_choice","campus"],["qi_angry","scrim"],["autumn_final","autumn"],["groups","coach"],["groups","qi_sub"]]:
		if pair[0] in c: ids.append(pair[1])
	if d.flags.get("autumn_truth",false): ids.append("truth")
	if "semi" in c and int(d.get("match_failures",{}).get("semi",0))==0: ids.append_array(["semi","mvp"])
	ids.append_array({"E1":["congrats","gold"],"E2":["silver"],"E3":["blocked","left"],"E4":["blocked","left"],"E5":["injury"]}.get(d.get("ending",""),[]))
	var changed := false
	for id in ids:
		if not BOOK.data.has(id) or m.events.has(id): continue
		var e:Dictionary=BOOK.data[id]
		var thread:String = d.member if e.thread=="Partner" else e.thread
		if thread in GROUPS and not m.joined.has(thread): continue
		m.events[id]={"thread":thread,"pos":0,"choice":0,"due":0.0,"gap":0}
		changed=true
	return changed

static func append(d:Dictionary,id:String,who:String,body:String,open:String) -> void:
	var m:=box(d)
	var thread:String=m.events[id].thread
	if not m.logs.has(thread): m.logs[thread]=[]
	m.serial+=1
	m.logs[thread].append([id,who,body,m.serial])
	if thread!=open and who not in ["Me","System"]:
		m.unread[thread]=int(m.unread.get(thread,0))+1

static func advance(d:Dictionary,open:String,now:float) -> bool:
	var m:=box(d)
	var changed:=false
	var blocked:Dictionary={}
	var last_end:Dictionary={}
	for id in m.events:
		var state:Dictionary=m.events[id]
		var thread:String=state.thread
		var lines:Array=BOOK.data[id].lines
		if blocked.has(thread):
			# Move previously delivered, unanswered prompts from older saves back into the queue.
			if state.pos>0 and state.pos<lines.size() and state.choice==0:
				var history:Array=m.logs.get(thread,[])
				var remaining:int=m.unread.get(thread,0)
				for i in range(history.size()-1,-1,-1):
					var incoming:bool=history[i][1] not in ["System","Me"]
					if history[i][0]==id:
						if incoming and remaining>0:m.unread[thread]-=1
						history.remove_at(i)
					if incoming:remaining-=1
				state.pos=0
				changed=true
			continue
		if state.pos>=lines.size():
			last_end[thread]=maxf(last_end.get(thread,0.0),state.get("finished_at",0.0))
			continue
		if state.pos==0 and now<float(last_end.get(thread,-3.0))+2.5:
			blocked[thread]=true
			continue
		while state.pos<lines.size():
			var row:Array=lines[state.pos]
			var who:String=row[0]
			if who=="?": break
			if who.left(1).is_valid_int():
				if int(who.left(1))!=int(state.choice):
					state.pos+=1
					changed=true
					continue
				who=who.substr(1)
			if state.due>now: break
			if who=="Partner": who=d.member
			var body:String=str(row[1]).replace("{id}",str(d.id))
			body=body.replace("{summer}","You were brilliant today. I bet you've got more fans than we do now! (*^_^*)" if int(d.get("match_failures",{}).get("regular",0))==0 else "You played well today. Please don't blame yourself.")
			body=body.replace("{praise}","I think you're our most promising rookie. Abyss Finals MVP material!" if d.member=="Luca" else str(d.member)+" told me you're our most promising rookie. Abyss Finals MVP material!")
			append(d,id,who,body,open)
			state.pos+=1
			changed=true
			state.gap+=1
			state.due=now+(float([3,2,4][int(state.gap)%3]) if thread in GROUPS else 1.6)
		if state.pos<lines.size():blocked[thread]=true
		else:
			state.finished_at=now
			last_end[thread]=now
	return changed

static func reply(d:Dictionary,id:String,index:int,now:float) -> void:
	var state:Dictionary=d.messenger.events[id]
	var row:Array=BOOK.data[id].lines[state.pos]
	if row[0]!="?" or index<1 or index>=row.size(): return
	if row[index]!="(Say nothing.)": append(d,id,"Me",row[index].replace("{id}",str(d.id)),state.thread)
	state.pos+=1
	state.choice=index
	state.gap=0
	state.due=now+(3.0 if state.thread in GROUPS else 1.6)

static func tour_done()->bool:
	var f:=ConfigFile.new()
	return f.load("user://oph_tutorial_state.cfg")==OK and f.get_value("tutorial","finished",false)

static func total(m:Dictionary)->int:
	var n:=0
	for value in m.unread.values(): n+=int(value)
	return n
