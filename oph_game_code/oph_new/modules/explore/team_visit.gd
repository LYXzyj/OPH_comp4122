extends "../daylight/page.gd"

signal closed
const STORIES=preload("visits.json")
const ROSTERS={
	"BLK Team Base":[["Tracy"],["Aesop"],["Eli","Ganji"]],
	"SRE Team Base":[["Richard"],["Partricia"],["Martha","Norton"]]
}
const IMAGES="res://oph_new/modules/explore/art/"
const BACKGROUNDS={"BLK Team Base":"BLK","SRE Team Base":"SRE","Demori Academy":"academy","City Arena":"arena","Amusement Park":"park"}
var chapter_cast:Array
var dialogue:Array
var idle_time:=2.5
var team:String
var people:Array
var player_id:String
var room:TextureRect
var curtain:ColorRect
var actors:Dictionary={}
var active:String
var target:Vector2
var elapsed:=0.0
var walking:=false
var busy:=true
var talking:=false
var choices_open:=false
var script_lines:Array=[]
var controls:Array=[]
var ring:Label

static func roster(team_name:String,state:Dictionary)->Array:
	var chapters:Array=ROSTERS[team_name]
	if state.get("ending","")!="" or state.flags.get("abyss_qualified",false):
		return chapters[0]+chapters[1]+chapters[2]
	if "finals" in state.completed:return chapters[2]
	if "assessment" in state.completed:return chapters[1]
	return chapters[0]

static func placements(state:Dictionary)->Dictionary:
	var locations:Dictionary={}
	for location in BACKGROUNDS:locations[location]=[]
	var pool:Array=[]
	var all_open:bool=state.flags.get("abyss_qualified",false) or state.get("ending","")!=""
	for base in ROSTERS:
		var cast:=roster(base,state)
		if all_open:cast=[cast.pick_random()]
		locations[base]=cast.duplicate()
		for group in ROSTERS[base]:
			for person in group:
				if person not in cast:pool.append(person)
	for location in ["Demori Academy","City Arena","Amusement Park"]:
		var candidates:Array=[]
		for person in pool:
			var blk:bool=person in ["Tracy","Ganji","Aesop","Eli"]
			if location=="Demori Academy" and not blk and person!="Richard":continue
			candidates.append(person)
			if location=="City Arena" and not blk:candidates.append_array([person,person,person])
		var picked:String=candidates.pick_random()
		locations[location].append(picked)
		pool.erase(picked)
	for person in pool:
		var spots:Array=BACKGROUNDS.keys()
		if person not in ["Tracy","Ganji","Aesop","Eli","Richard"]:spots.erase("Demori Academy")
		locations[spots.pick_random()].append(person)
	return locations

func setup(team_name:String,names:Array,id:String,available:Array):
	team=team_name
	people=names
	chapter_cast=available
	player_id=id
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	add_child(canvas)
	canvas.size=Vector2(1280,720)
	resized.connect(fit_layout)
	fit_layout()
	room=picture(load(IMAGES+str(BACKGROUNDS[team])+".webp"),Rect2(0,0,1280,720))
	var floor_button:=hit(Rect2(0,360,1280,360),"Walk here")
	floor_button.pressed.connect(func(): move_to(canvas.get_local_mouse_position()))
	asset("explore_nav",Rect2(0,0,1280,64))
	var back:=hit(Rect2(0,0,200,60),"Return to map")
	back.pressed.connect(leave_room)
	label_at(team.to_upper(),Rect2(847,6,385,48),23)
	ring=label_at("◎",Rect2(0,0,48,42),36)
	ring.add_theme_color_override("font_color",Color("#93edff"))
	ring.hide()
	for i in people.size():
		add_actor(people[i],Vector2(640.0 if people.size()==1 else lerpf(190,1090,float(i)/(people.size()-1)),530+(i%2)*66))
	active=people[0]
	curtain=ColorRect.new()
	curtain.color=Color.BLACK
	place(curtain,Rect2(0,0,1280,720))
	await create_tween().tween_property(curtain,"modulate:a",0.,0.85).finished
	curtain.hide()
	busy=false

func add_actor(who:String,foot:Vector2):
	var holder:=Control.new()
	holder.mouse_filter=MOUSE_FILTER_IGNORE
	place(holder,Rect2(foot,Vector2.ZERO))
	var sprite:=TextureRect.new()
	var atlas:=AtlasTexture.new()
	atlas.atlas=load(IMAGES+who+".webp")
	atlas.region=Rect2(0,0,192,240)
	sprite.texture=atlas
	sprite.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	sprite.mouse_filter=MOUSE_FILTER_IGNORE
	holder.add_child(sprite)
	sprite.position=Vector2(-96,-240)
	sprite.size=Vector2(192,240)
	var button:=Button.new()
	button.flat=true
	button.add_theme_stylebox_override("hover",StyleBoxEmpty.new())
	button.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	button.accessibility_name="Talk to "+who
	button.tooltip_text=who
	holder.z_index=int(foot.y/12)
	holder.add_child(button)
	button.position=Vector2(-76,-230)
	button.size=Vector2(150,230)
	button.pressed.connect(start_chat.bind(who))
	var icon:=TextureRect.new()
	icon.texture=preload("talk.svg")
	icon.mouse_filter=MOUSE_FILTER_IGNORE
	holder.add_child(icon)
	icon.position=Vector2(43,-245)
	icon.size=Vector2(36,30)
	actors[who]={"holder":holder,"sprite":sprite,"atlas":atlas,"icon":icon}

func move_to(point:Vector2):
	if busy or talking or point.y<360:return
	target=point.clamp(Vector2(86,360),Vector2(1194,711))
	walking=true
	elapsed=0
	ring.position=target-Vector2(18,24)
	ring.show()

func _process(delta:float):
	if busy or talking:return
	if not walking:
		idle_time-=delta
		if idle_time<=0:
			active=people.pick_random()
			target=Vector2(randf_range(140,1140),randf_range(390,650))
			elapsed=0
			walking=true
			idle_time=randf_range(3,6)
		return
	var actor:Dictionary=actors[active]
	var holder:Control=actor.holder
	var dx:=target.x-holder.position.x
	if absf(dx)>1:actor.sprite.flip_h=dx<0
	holder.position=holder.position.move_toward(target,delta*215)
	holder.z_index=int(holder.position.y/12)
	elapsed+=delta
	actor.atlas.region=Rect2((int(elapsed*8)%4)*192,0,192,240)
	if holder.position.is_equal_approx(target):stop_walk()

func stop_walk():
	walking=false
	ring.hide()
	actors[active].atlas.region=Rect2(0,0,192,240)

func start_chat(who:String):
	if busy or talking:return
	stop_walk()
	active=who
	talking=true
	for actor in actors.values():actor.icon.hide()
	match team:
		"City Arena":dialogue=STORIES.data[["arena_tour","arena_match"].pick_random()]
		"Amusement Park":dialogue=STORIES.data[["park","park_wheel"].pick_random()]
		"Demori Academy":dialogue=STORIES.data.academy
		_:
			if who in chapter_cast:dialogue=STORIES.data[who]
			else:dialogue=[[who+"|I'm "+who+". Nice to meet you!"],[]]
	script_lines=dialogue[0].duplicate()
	next_line()

func clear_ui():
	for node in controls:
		node.hide()
		node.queue_free()
	controls.clear()

func next_line():
	if busy:return
	clear_ui()
	while not script_lines.is_empty() and str(script_lines.front()).begins_with("Me|"):
		script_lines.pop_front()
	if script_lines.is_empty():
		if choices_open or dialogue[1].is_empty():
			choices_open=false
			talking=false
			room.texture=load(IMAGES+str(BACKGROUNDS[team])+".webp")
			for actor in actors.values():actor.icon.show()
		else:
			choices_open=true
			show_choices()
		return
	var line:String=script_lines.pop_front()
	if line=="@leave":
		leave_room()
		return
	if line=="@field":
		room.texture=load(IMAGES+"field.webp")
		next_line()
		return
	var who:=line.get_slice("|",0)
	var message:=line.substr(line.find("|")+1).replace("{id}",player_id)
	if who=="Guest":who=active
	var words:=message.split(" ",false)
	var page:=""
	var count:=0
	var font:=get_theme_default_font()
	for word in words:
		var candidate:=(page+" "+word).strip_edges()
		if count>0 and (font.get_string_size(candidate,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x>360 or count>=8):
			break
		page=candidate
		count+=1
		if word.ends_with(".") or word.ends_with("!") or word.ends_with("?") or (count>=4 and word.ends_with(",")):
			break
	if count<words.size():
		script_lines.push_front(who+"|"+" ".join(words.slice(count)))
	message=page
	var foot:Vector2=actors[active].holder.position
	var x:=clampf(foot.x+65 if foot.x<710 else foot.x-460,18,832)
	var rect:=Rect2(x,clampf(foot.y-256,78,420),432,130)
	var panel:=Panel.new()
	panel.add_theme_stylebox_override("panel",preload("../daylight/ice.gd").skin())
	overlay(panel,rect)
	var tail:=Polygon2D.new()
	var left_side:=x>foot.x
	var edge_x:=rect.position.x+5 if left_side else rect.end.x-5
	var direction:float=-1.0 if left_side else 1.0
	var edge_y:=rect.position.y+82
	tail.polygon=PackedVector2Array([Vector2(edge_x,edge_y),Vector2(edge_x+direction*21,edge_y+19),Vector2(edge_x,edge_y+13)])
	tail.color=Color("#d9eafb")
	tail.z_index=100
	canvas.add_child(tail)
	controls.append(tail)
	var speaker:=label_at(who,Rect2(rect.position+Vector2(19,7),Vector2(390,28)),19)
	var text:=label_at(message,Rect2(rect.position+Vector2(19,33),Vector2(392,87)),20,false)
	text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	text.clip_text=true
	text.size=Vector2(392,87)
	var advance:=hit(rect,"Continue dialogue")
	for node in [speaker,text,advance]:
		node.z_index=101
		controls.append(node)
	advance.pressed.connect(next_line)

func overlay(node:Control,rect:Rect2):
	place(node,rect)
	node.z_index=100
	controls.append(node)

func show_choices():
	var options:Array=dialogue[1]
	for i in options.size():
		var option:Array=options[i]
		var b:=Button.new()
		b.text=option[0]
		b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_override("font",title_font)
		var choice_style:=StyleBoxTexture.new()
		choice_style.texture=preload("../daylight/active.svg")
		for side in [SIDE_LEFT,SIDE_RIGHT]:choice_style.set_content_margin(side,38)
		b.add_theme_stylebox_override("normal",choice_style)
		b.add_theme_stylebox_override("hover",preload("../daylight/ice.gd").skin(true))
		for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
			b.add_theme_color_override(state,Color.WHITE)
		b.add_theme_color_override("font_outline_color",Color("#1a4071"))
		b.add_theme_constant_override("outline_size",5)
		b.add_theme_font_size_override("font_size",20)
		overlay(b,Rect2(96,549+i*77,1088,70))
		b.pressed.connect(func():
			script_lines=option.slice(1)
			next_line())

func leave_room():
	if busy:return
	busy=true
	stop_walk()
	curtain.z_index=200
	curtain.show()
	await create_tween().tween_property(curtain,"modulate:a",1.,.32).finished
	closed.emit()
	queue_free()
