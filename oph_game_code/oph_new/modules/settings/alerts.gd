extends RefCounted
const POSTS=preload("../forum/posts.json")
static func version(st,id)->int:
	var reply:Dictionary=st.data.get("forum_replies",{}).get(str(id),{})
	if not reply.is_empty() and Time.get_unix_time_from_system()>=float(reply.due):
		if POSTS.data[id].choices[int(reply.pick)][1]=="":return 1
		return 0 if id in [7,21] and int(reply.pick)==0 else 2
	return 1
static func unread(st,id)->bool:
	var previous:=0
	if not st.data.has("forum_read") and st.data.forum_feed.find(id)<int(st.data.get("forum_seen_count",0)):previous=1
	return version(st,id)>int(st.data.get("forum_read",{}).get(str(id),previous))
static func visit_period(st)->String:
	for stage in ["arrival","training","teamwork","assessment","season","stream","midnight","regular","finals"] + st.AUTUMN + st.ABYSS:
		if stage not in st.data.completed:return "section/"+str(stage)
	return "section/epilogue"
static func opportunities(st)->int:
	if st.match_in_progress():return 0
	return maxi(0,2-int(st.data.get("explore_visits",{}).get(visit_period(st),0)))
static func collect(st)->Array:
	var result:Array=[]
	for id in st.data.get("forum_feed",[]):
		if unread(st,id):
			result.push_front(["Forum",("New reply · " if version(st,id)==2 else "New post · ")+str(POSTS.data[id].title).replace("{name}",st.data.name),id])
	if not st.barred_from_team():
		for who in ["Naib","Qi","Luca","Lily"]:
			for i in 3:
				if st.bond_open(who,i) and not st.data.flags.get("bond_%s_%d"%[who,i],false):
					result.append(["ContactButton","%s · Personal story %d"%[who,i+1],[who,i]])
		if st.arrival_done() or st.data.flags.get("base_unlocked",false):
			for i in 2:
				if not st.data.flags.get("cafe_seen_%d"%i,false):result.append(["TeamBase",["Cafeteria · Lunch boxes","Cafeteria · Shiyi’s cooking"][i],i])
			if st.data.has("training_plan") and not st.data.flags.get("training_announced_"+st.training_period(),false):
				result.append(["TeamBase","Training Room is open","Training"])
	if opportunities(st)>0:result.append(["Explore","Explore · %d visits available"%opportunities(st),null])
	return result
static func badge(host:Control,on:bool,highlight:=false):
	var layer:=host.get_node_or_null("UnreadGlow") as Control
	if not on:
		if layer:layer.hide()
		return
	if layer:
		layer.show()
		return
	layer=Panel.new()
	layer.name="UnreadGlow"
	layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	host.add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var edge:=StyleBoxFlat.new()
	edge.bg_color=Color(0.25,.8,1,.13) if highlight else Color.TRANSPARENT
	if highlight:
		edge.set_border_width_all(3)
		edge.border_color=Color("#79ecff")
		edge.shadow_color=Color("#40bcff")
		edge.shadow_size=7
	layer.add_theme_stylebox_override("panel",edge)
	var dot:=Panel.new()
	layer.add_child(dot)
	dot.mouse_filter=Control.MOUSE_FILTER_IGNORE
	dot.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	dot.offset_left=-21
	dot.offset_right=-5
	dot.offset_top=4
	dot.offset_bottom=20
	var skin:=StyleBoxFlat.new()
	skin.bg_color=Color("#ff344e")
	skin.set_corner_radius_all(9)
	skin.border_color=Color.WHITE
	skin.set_border_width_all(1)
	skin.shadow_color=Color("#ff3354")
	skin.shadow_size=5
	dot.add_theme_stylebox_override("panel",skin)
	if not preload("preferences.gd").reduced_motion(host):
		var pulse:=layer.create_tween().set_loops()
		pulse.tween_property(layer,"modulate:a",.52,.65)
		pulse.tween_property(layer,"modulate:a",1.,.65)
