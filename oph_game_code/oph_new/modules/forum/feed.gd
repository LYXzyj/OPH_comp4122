extends RefCounted

const CATALOG=preload("posts.json")
static func update(data:Dictionary):
	var feed:Array=data.get("forum_feed",[])
	var seen:Array=data.get("forum_stages",[])
	var flags:Dictionary=data.flags
	var pool:=[0,1,2,3]
	for id in feed:pool.erase(id)
	if feed.is_empty():feed.append(pool.pop_at(randi()%pool.size()))
	for stage in data.completed:
		if stage in seen:continue
		var post:=-1
		match stage:
			"assessment":post=4
			"finals":post=5 if flags.get("summer_win",false) else 6
			"qi_angry":post=7
			"autumn_final":
				if flags.get("autumn_win",false):post=8 if flags.get("simon_support",false) else 9
				elif flags.get("autumn_loss",false):post=10
			"eve":
				if flags.get("abyss_warning",false):post=11
			"groups":post=12
			"semi":
				if flags.get("jack_attends",false):post=13
		if post<0 and not pool.is_empty():post=pool.pop_at(randi()%pool.size())
		if post>=0 and post not in feed:feed.append(post)
		seen.append(stage)
	for id in range(14,CATALOG.data.size()):
		var trigger:String=CATALOG.data[id].flag
		var unlocked:bool=flags.get(trigger,false)
		var ending:String=data.get("ending","")
		if trigger=="E2_ivl":unlocked=ending=="E2" and "eve" not in data.completed
		elif trigger=="E2_abyss":unlocked=ending=="E2" and "eve" in data.completed
		elif trigger.begins_with("E"):unlocked=ending==trigger
		if unlocked and id not in feed:feed.append(id)
	data.forum_feed=feed
	data.forum_stages=seen
