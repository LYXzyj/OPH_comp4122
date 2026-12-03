extends Control
const POSTS=preload("posts.json")
const GROUPS=["ALL POSTS","TEAM NEWS","TRAINING","DAILY LIFE"]
var group:=0
var popular:=false
var chosen:=-1
var scroll:=ScrollContainer.new()
var list:=VBoxContainer.new()
var actions:=VBoxContainer.new()
var state
var replies:Dictionary
var selecting:=false

func _ready():
	state=preload("../player_state.gd").for_scene(self)
	preload("feed.gd").update(state.data)
	if not state.data.has("forum_read"):
		state.data.forum_read={}
		for id in state.data.forum_feed.slice(0,int(state.data.get("forum_seen_count",0))):state.data.forum_read[str(id)]=1
	state.save_state()
	replies=state.data.get("forum_replies",{})
	for i in 4:get_node("Row%d"%i).hide()
	$Back.pressed.connect(back)
	$Home.pressed.connect(home)
	$Sort.pressed.connect(func(): popular=not popular; open_list())
	for i in 4:get_node("Filter%d"%i).pressed.connect(filter.bind(i))
	add_child(scroll)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.anchor_left=.195
	scroll.anchor_right=.967
	scroll.anchor_bottom=.92
	scroll.add_child(list)
	list.size_flags_horizontal=SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",10)
	add_child(actions)
	actions.anchor_left=.28
	actions.anchor_right=.94
	actions.anchor_bottom=.93
	actions.grow_vertical=GROW_DIRECTION_BEGIN
	open_list()
	if get_tree().has_meta("notification_thread"):
		var id=int(get_tree().get_meta("notification_thread"))
		get_tree().remove_meta("notification_thread")
		if id in state.data.forum_feed and not hidden_post(id):open_thread(id)
	for key in replies:
		var wait=float(replies[key].due)-Time.get_unix_time_from_system()
		if wait>0:get_tree().create_timer(wait+.1).timeout.connect(refresh_list)

func refresh_list():
	if chosen<0:open_list()

func back():
	if chosen>=0:open_list()
	else:home()

func home():get_tree().change_scene_to_file("res://oph_new/home.tscn")
func filter(i:int):
	group=i
	open_list()

func clear(container:Control):
	for node in container.get_children():
		container.remove_child(node)
		node.queue_free()

func avatar(user:String)->Texture2D:
	var path:=user if user in ["LUCA","NAIB","QI","LILY"] else "fan%d"%posmod(user.hash(),16)
	return load("res://oph_new/modules/forum/avatars/"+path+(".png" if user in ["LUCA","NAIB","QI","LILY"] else ".jpg"))

func names(value:String)->String:return value.replace("{name}",str(state.data.name))
func stamp(id:int)->String:
	var slot:int=state.data.forum_feed.find(id)
	return "Day %d · %02d:%02d"%[slot+1,12+id%9,id*7%60]

func open_list():
	chosen=-1
	selecting=false
	clear(list)
	clear(actions)
	actions.hide()
	$Heading.text="TEAM FORUM"
	$Subtitle.show()
	$Sort.show()
	$Sort.text="Popular   v" if popular else "Latest   v"
	scroll.anchor_top=.26
	scroll.anchor_bottom=.92
	for i in 4:
		get_node("Filter%d"%i).add_theme_stylebox_override("normal",get_meta("active_skin") if i==group else get_meta("normal_skin"))
	var feed:Array=state.data.forum_feed.duplicate()
	feed.reverse()
	if popular:feed.sort_custom(func(a,b):return likes(a)>likes(b))
	for id in feed:
		var post:Dictionary=POSTS.data[id]
		if group and post.category!=GROUPS[group]:continue
		if hidden_post(id):continue
		var row=preload("post_row.tscn").instantiate()
		list.add_child(row)
		row.custom_minimum_size.y=size.y*.148
		row.get_node("Portrait").texture=avatar(post.author)
		row.get_node("Meta").text="%s    /    @%s    /    %s"%[post.category,post.author,stamp(id)]
		row.get_node("Title").text=names(post.title)
		row.get_node("Summary").text=names(post.body)
		row.get_node("Counts").text="%d replies   /   %d likes"%[floor_count(id),likes(id)]
		preload("../settings/alerts.gd").badge(row,preload("../settings/alerts.gd").unread(state,id))
		row.pressed.connect(open_thread.bind(id))
	scroll.scroll_vertical=0

func likes(id:int)->int:return 13+(id*37)%183
func delivered(id:int)->bool:
	return replies.has(str(id)) and Time.get_unix_time_from_system()>=float(replies[str(id)].due)
func hidden_post(id:int)->bool:
	return id in [7,21] and delivered(id) and int(replies[str(id)].pick)==0
func responses(id:int)->PackedStringArray:
	if not replies.has(str(id)):return PackedStringArray()
	return str(POSTS.data[id].choices[int(replies[str(id)].pick)][1]).split("~",false)
func floor_count(id:int)->int:
	return POSTS.data[id].floors.size()+int(replies.has(str(id)))+(responses(id).size() if delivered(id) else 0)

func open_thread(id:int):
	state.data.forum_read[str(id)]=preload("../settings/alerts.gd").version(state,id)
	state.save_state()
	chosen=id
	selecting=false
	clear(list)
	clear(actions)
	$Heading.text="‹   POST DETAILS"
	$Subtitle.hide()
	$Sort.hide()
	scroll.anchor_top=.205
	scroll.anchor_bottom=.79
	actions.anchor_top=.81
	actions.show()
	var post:Dictionary=POSTS.data[id]
	add_floor("1F · "+post.category+"   /   "+stamp(id),post.author,names(post.title)+"\n"+names(post.body)+"\n%d likes    ·    %d replies"%[likes(id),floor_count(id)])
	var floor_no:=2
	for raw in post.floors:
		var withdrawn:bool=id==8 and floor_no==4 and delivered(id) and int(replies[str(id)].pick)==0
		add_floor("%dF"%floor_no,raw.get_slice(":",0),"[Message withdrawn]" if withdrawn else names(raw.substr(raw.find(":")+1)))
		floor_no+=1
	if replies.has(str(id)):
		add_floor("%dF"%floor_no,state.data.id,post.choices[int(replies[str(id)].pick)][0])
		if delivered(id):
			for raw in responses(id):
				floor_no+=1
				var author:=raw.get_slice(":",0).replace("{player_id}",str(state.data.id))
				add_floor("%dF"%floor_no,author,names(raw.substr(raw.find(":")+1)))
		else:
			var timer:=get_tree().create_timer(maxf(.1,float(replies[str(id)].due)-Time.get_unix_time_from_system()))
			timer.timeout.connect(refresh_reply.bind(id),CONNECT_ONE_SHOT)
	elif muted():action("Muted by the forum administrator",Callable()).disabled=true
	elif not post.choices.is_empty():action("Click here to reply…",choose_reply)
	scroll.scroll_vertical=0

func refresh_reply(id:int):
	if chosen<0:
		open_list()
		return
	if chosen!=id:return
	if hidden_post(id):open_list()
	else:open_thread(id)

func add_floor(tag:String,user:String,body:String):
	var panel:=PanelContainer.new()
	panel.add_theme_stylebox_override("panel",get_meta("normal_skin"))
	list.add_child(panel)
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",16)
	panel.add_child(row)
	var face:=TextureRect.new()
	face.texture=avatar(user)
	face.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.custom_minimum_size=Vector2(64,64)
	row.add_child(face)
	var text:=Label.new()
	text.size_flags_horizontal=SIZE_EXPAND_FILL
	text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	text.text=tag+"    @"+("OPH." if user in ["LUCA","NAIB","QI","LILY"] else "")+user+"\n"+body
	row.add_child(text)

func muted()->bool:
	return delivered(26) or delivered(27)

func action(caption:String,callback:Callable)->Button:
	var b:=Button.new()
	b.text=caption
	b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size.y=42
	b.add_theme_stylebox_override("normal",get_meta("normal_skin"))
	b.add_theme_stylebox_override("hover",get_meta("active_skin"))
	actions.add_child(b)
	if callback.is_valid():b.pressed.connect(callback)
	return b

func choose_reply():
	clear(actions)
	scroll.anchor_bottom=.55
	actions.anchor_top=.56
	for i in POSTS.data[chosen].choices.size():action(POSTS.data[chosen].choices[i][0],send.bind(i))

func send(i:int):
	var key:=str(chosen)
	if muted():
		open_thread(chosen)
		return
	if replies.has(key):return
	replies[key]={"pick":i,"due":Time.get_unix_time_from_system()+10.0}
	state.data.forum_replies=replies
	if not state.save_state():
		replies.erase(key)
		return
	open_thread(chosen)
