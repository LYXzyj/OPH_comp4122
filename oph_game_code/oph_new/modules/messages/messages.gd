extends Control

const Mail=preload("mail.gd")
const INK=Color("#102f50")
const MUTED=Color("#254d6b")
const UPDATES=[
 ["groups","Eli",0,"21:15","The group stage is over. I took this from the stands before the lights went down.",["Ganji","Still can't believe we found our seats in time."]],
 ["luca_choice","Luca",4,"16:40","Back at the campus café. My usual table still wobbles. Some things never change.",["Qi","Your milk tea order hasn't changed either."]],
 ["stream","Lily",1,"20:05","Stream wrapped! We left the camera on long enough to catch Luca stealing the last chip.",["Luca","I thought the light was off!"]],
 ["training","Naib",3,"18:10","First practice together. The rookie was still asking questions as we locked up.",["Coach","Saved a few of them for tomorrow's review."]]
]
const MOMENTS=[
	["Qi",4,"16:10","Four cups, one quiet afternoon. I finally got everyone to take a break.",["Naib","The tea was good."],["Lily","I call the window seat next time!"]],
	["Lily",1,"13:42","Official taste test: the last chip tastes better when you win it fair and square.",["Luca","A scientifically questionable sample size."],["Qi","There was a second bag in the cupboard."]],
	["Luca",3,"20:16","Last one out of training tonight. Whoever left the hall light on for me: thanks.",["Naib","Lock up on your way out."],["Lily","That was me!"]],
	["Naib",2,"09:05","New schedule on the board. Leave a little space between practice and dinner.",["Qi","I appreciate that last part."],["Coach","See you in review."]],
	["Tracy",0,"17:30","The arena looks so different before the crowd comes in.",["Eli","You can hear a single keypress from the stands."]],
	["Martha",3,"18:45","One more set before we call it a night.",["Richard","Already in the lobby."]]
]
var st
var m:Dictionary
var tab:="Messages"
var selected:=""
var filter_who:=""
var canvas:=Control.new()
var mid:VBoxContainer
var body:VBoxContainer
var scroll:ScrollContainer
var tick:=0.0
var tour_finished:=false
var profile_from_card:=false
var avatars:Dictionary={}

func _ready():
	st=preload("../player_state.gd").for_scene(self)
	m=Mail.box(st.data)
	tour_finished=Mail.tour_done()
	sync()
	add_child(canvas)
	resized.connect(fit)
	fit()
	render()

func fit():
	var k:=minf(size.x/1152.,size.y/648.)
	canvas.scale=Vector2.ONE*k
	canvas.position=(size-Vector2(1152,648)*k)*0.5

func sync()->bool:
	var changed:=Mail.scan(st.data,tour_finished)
	var advanced:=Mail.advance(st.data,selected if tab in ["Messages","Group Chats"] else "",Time.get_unix_time_from_system())
	if changed or advanced: st.save_state()
	return changed or advanced

func _process(delta):
	tick+=delta
	if tick<0.45:return
	tick=0
	if sync(): render(true)

func skin(fill:Color,border:Color,r:=8)->StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=fill
	s.border_color=border
	s.set_border_width_all(1)
	s.set_corner_radius_all(r)
	for side in [SIDE_LEFT,SIDE_RIGHT]:s.set_content_margin(side,12)
	for side in [SIDE_TOP,SIDE_BOTTOM]:s.set_content_margin(side,7)
	return s

func forum_button(state:String)->StyleBoxTexture:
	var style:=StyleBoxTexture.new()
	style.texture=load("res://oph_new/modules/forum/daylight/"+state+".svg")
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:style.set_texture_margin(side,10)
	return style

func place(n:Control,x,y,w,h):
	canvas.add_child(n)
	n.position=Vector2(x,y)
	n.size=Vector2(w,h)

func panel(x,y,w,h,color):
	var p:=Panel.new()
	p.add_theme_stylebox_override("panel",skin(color,Color("#88ceed")))
	place(p,x,y,w,h)

func label(s:String,pt:=16,color:=INK,wrap_text:=false)->Label:
	var l:=Label.new()
	l.text=s
	l.add_theme_font_size_override("font_size",pt)
	l.add_theme_color_override("font_color",color)
	if wrap_text:l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	return l

func btn(s:String,cb:Callable,on:=false)->Button:
	var b:=Button.new()
	b.text=s
	b.custom_minimum_size.y=36
	b.add_theme_font_size_override("font_size",15)
	var idle:=skin(Color("#d9effe"),Color("#6098bb"),6)
	var focus_style:=skin(Color("#adf4ff"),Color("#0097c3"),6)
	focus_style.shadow_color=Color("#16dcff68")
	focus_style.shadow_size=3
	var pressed_style:=skin(Color("#83e6fd"),Color("#056ab0"),6)
	pressed_style.set_border_width_all(2)
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
		b.add_theme_color_override(state,INK)
	var selected_face:=forum_button("selected")
	for side in [SIDE_LEFT,SIDE_RIGHT]:selected_face.set_content_margin(side,14)
	for side in [SIDE_TOP,SIDE_BOTTOM]:selected_face.set_content_margin(side,8)
	if on:
		b.add_theme_stylebox_override("normal",selected_face)
		b.add_theme_stylebox_override("hover",selected_face)
	else:
		b.add_theme_stylebox_override("normal",idle)
		b.add_theme_stylebox_override("hover",focus_style)
	b.add_theme_stylebox_override("pressed",pressed_style)
	b.add_theme_stylebox_override("hover_pressed",pressed_style)
	var outline:=StyleBoxFlat.new()
	outline.draw_center=false
	outline.border_color=Color("#087ebe")
	outline.set_border_width_all(2)
	outline.set_corner_radius_all(6)
	b.add_theme_stylebox_override("focus",outline)
	b.pressed.connect(cb)
	return b

func avatar(who:String,w:=40)->Control:
	var path:="res://oph_new/modules/messages/avatars/"+who+".webp"
	if who=="Team":path="res://oph_new/modules/forum/crest.svg"
	if ResourceLoader.exists(path):
		if not avatars.has(who):avatars[who]=load(path)
		var t:=TextureRect.new()
		t.texture=avatars[who]
		t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.custom_minimum_size=Vector2(w,w)
		t.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
		return t
	var badge:=Label.new()
	badge.text="OPH" if who=="Team" else ("IVL" if who=="IVL" else who.left(2).to_upper())
	badge.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_stylebox_override("normal",skin(Color("#296287"),Color("#6baccf")))
	badge.custom_minimum_size=Vector2(w,w)
	badge.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
	return badge

func column(x,y,w,h)->Array:
	var sc:=ScrollContainer.new()
	place(sc,x,y,w,h)
	sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var col:=VBoxContainer.new()
	col.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation",10)
	sc.add_child(col)
	return [sc,col]

func switch(page:String,who:=""):
	tab=page
	selected=who
	profile_from_card=false
	filter_who=""
	render()

func unread(who:String)->String:
	var n:=int(m.unread.get(who,0))
	return ("   • "+str(n)) if n>0 else ""

func render(preserve:=false):
	var old_y:=0
	var bottom:=true
	if is_instance_valid(scroll):
		old_y=scroll.scroll_vertical
		bottom=old_y+scroll.size.y>=scroll.get_v_scroll_bar().max_value-12
	for n in canvas.get_children():
		canvas.remove_child(n)
		n.queue_free()
	var bg:=TextureRect.new()
	bg.texture=preload("../explore/art/park.webp")
	bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	place(bg,0,0,1152,648)
	panel(0,0,1152,648,Color("#d5f6ff25"))
	panel(0,0,1152,58,Color("#e8f9fff5"))
	place(btn("‹  Home",func():get_tree().change_scene_to_file("res://oph_new/home.tscn")),18,12,108,38)
	place(label("OPH   /   MESSAGES",22,INK),148,10,430,42)
	place(btn("Activity",func():
		get_tree().set_meta("utility","Messages")
		get_tree().change_scene_to_file("res://oph_new/modules/settings/settings.tscn")),1018,12,116,38)
	for i in 4:
		var name_:String=["Messages","Contacts","Group Chats","Moments"][i]
		var count:=Mail.total(m)
		var txt:=name_+("  "+str(count) if i==0 and count>0 else "")
		place(btn(txt,switch.bind(name_),tab==name_),18,84+i*57,150,46)
	panel(182,66,260,565,Color("#e9f8fff4"))
	panel(450,66,684,565,Color("#e8f7fff0"))
	if tab in ["Messages","Group Chats"]:
		var crest:=TextureRect.new()
		crest.texture=preload("../daylight/watermark.svg")
		crest.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		crest.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		crest.modulate=Color("#448ec448")
		crest.mouse_filter=Control.MOUSE_FILTER_IGNORE
		place(crest,647,197,290,290)
	place(label(tab.to_upper(),21),198,76,230,36)
	mid=column(194,127,236,490)[1]
	if tab=="Moments":
		for who in ["All"]+Mail.DIRECT:
			if who!="All" and not moment_available(who): continue
			mid.add_child(btn(who,choose_filter.bind(who),who==filter_who or who=="All" and filter_who==""))
		header("Moments" if filter_who=="" else Mail.display(filter_who)+"’s Moments")
		feed()
		return
	var roster:Array=[]
	if tab=="Contacts":roster=Mail.DIRECT.duplicate()
	elif tab=="Group Chats":roster=m.joined.keys()
	else:
		roster=m.logs.keys()
		roster.sort_custom(func(a,b):return m.logs[a].back()[3]>m.logs[b].back()[3])
	if selected=="" and not roster.is_empty():selected=roster[0]
	for who in roster:
		var item:=btn("",switch.bind(tab,who),who==selected)
		item.custom_minimum_size.y=60
		mid.add_child(item)
		item.clip_contents=true
		var face:=avatar(who,34)
		item.add_child(face)
		face.position=Vector2(8,12)
		face.size=Vector2(34,34)
		face.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var title_label:=label(Mail.display(who),15,Color("#103751") if who==selected else INK)
		item.add_child(title_label)
		title_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		title_label.offset_left=50
		title_label.offset_right=-36
		title_label.offset_top=5
		title_label.offset_bottom=28
		title_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		title_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var preview:String="Contact profile" if tab=="Contacts" else "Group conversation"
		var records:Array=m.logs.get(who,[])
		if tab!="Contacts" and not records.is_empty():
			preview=records.back()[2]
			if preview.begins_with("@join "):preview="Group invitation"
			elif preview.begins_with("@friend "):preview="Contact card"
			elif preview=="@schedule":preview="Team schedule"
		var snippet:=label(preview,13,Color("#185275") if who==selected else MUTED)
		item.add_child(snippet)
		snippet.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		snippet.offset_left=50
		snippet.offset_right=-12
		snippet.offset_top=30
		snippet.offset_bottom=53
		snippet.mouse_filter=Control.MOUSE_FILTER_IGNORE
		item.tooltip_text=preview
		snippet.clip_text=true
		snippet.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		var count:int=m.unread.get(who,0)
		if count>0:
			var badge:=label(str(count) if count<100 else "99+",12,Color.WHITE)
			var red:=skin(Color("#cb3953"),Color("#cb3953"),12)
			red.set_content_margin(SIDE_LEFT,5)
			red.set_content_margin(SIDE_RIGHT,5)
			red.set_content_margin(SIDE_TOP,1)
			red.set_content_margin(SIDE_BOTTOM,1)
			badge.add_theme_stylebox_override("normal",red)
			item.add_child(badge)
			badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
			badge.offset_left=-30
			badge.offset_top=3

	if selected=="":
		header(tab)
		body.add_child(label("Accepted group invitations will appear here." if tab=="Group Chats" else "Your conversations will appear here.",16,MUTED,true))
		return
	header(Mail.display(selected)+({"Team":"  (6)", "IVL":"  (13)"}.get(selected,"") as String))
	if tab=="Contacts":
		profile()
	else:
		if int(m.unread.get(selected,0))>0:
			m.unread[selected]=0
			st.save_state()
			render.call_deferred()
			return
		history()
		if not preserve or bottom: scroll.set_deferred("scroll_vertical",1000000)
		else:scroll.set_deferred("scroll_vertical",old_y)

func header(s:String):
	place(label(s,23),472,76,475,38)
	var divider:=ColorRect.new()
	divider.color=Color("#71cfe5")
	divider.mouse_filter=Control.MOUSE_FILTER_IGNORE
	place(divider,472,116,640,2)
	var pair:=column(472,124,640,485)
	scroll=pair[0]
	body=pair[1]

func profile():
	body.add_child(avatar(selected,90))
	body.add_child(label(Mail.display(selected),24))
	body.add_child(btn("Moments",open_moments.bind(selected)))
	if selected in ["Martha","Tracy"] and m.friends.get(selected,"")!="accepted":
		if profile_from_card and not m.friends.has(selected):
			body.add_child(btn("Accept contact",decide.bind(true),true))
			body.add_child(btn("Decline",decide.bind(false)))
		else:body.add_child(label("Contact declined." if m.friends.has(selected) else "Awaiting a contact introduction.",15,MUTED))
	else:body.add_child(btn("Send Message",switch.bind("Messages",selected),true))

func decide(accept:bool):
	m.friends[selected]="accepted" if accept else "declined"
	st.save_state()
	sync()
	if accept:switch("Messages",selected)
	else:render()

func recommend(who:String):
	tab="Contacts"
	selected=who
	profile_from_card=true
	render()

func join_chat(who:String):
	m.joined[who]=true
	st.save_state()
	sync()
	switch("Group Chats",who)

func history():
	var logs:Array=m.logs.get(selected,[])
	var last:=""
	var tails:Dictionary={}
	for entry in logs:tails[entry[0]]=entry[3]
	var typing:=false
	for entry in logs:
		if last!=entry[0]:
			last=entry[0]
			var stamp:=label(Mail.BOOK.data[last].time,14,MUTED)
			stamp.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			body.add_child(stamp)
		bubble(entry[1],entry[2])
		if entry[3]!=tails[last]:continue
		var e:Dictionary=m.events[last]
		var lines:Array=Mail.BOOK.data[last].lines
		if e.pos>=lines.size():continue
		var row:Array=lines[e.pos]
		if row[0]=="?":
			for i in range(1,row.size()):
				var b:=btn(str(row[i]).replace("{id}",str(st.data.id)),answer.bind(last,i),true)
				b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
				b.custom_minimum_size.y=42
				body.add_child(b)
		elif e.due>0:typing=true
	if typing:place(label("Typing…",15,MUTED),976,78,125,32)
	if logs.is_empty():body.add_child(label("No messages yet.",16,MUTED))

func bubble(who:String,s:String):
	if who=="System":
		var l:=label(s,14,MUTED,true)
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(l)
		return
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",10)
	body.add_child(row)
	if who=="Me":row.alignment=BoxContainer.ALIGNMENT_END
	else:row.add_child(avatar(who))
	var col:=VBoxContainer.new()
	row.add_child(col)
	var author:=label(str(st.data.id) if who=="Me" else Mail.display(who),14,MUTED)
	author.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	author.custom_minimum_size.x=minf(450,author.get_theme_font("font").get_string_size(author.text,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+2)
	if who=="Me":author.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	col.add_child(author)
	if s.begins_with("@join "):
		var group:=s.get_slice(" ",1)
		col.add_child(btn(("Open " if m.joined.has(group) else "Accept invitation · ")+Mail.display(group),join_chat.bind(group),true))
	elif s.begins_with("@friend "):
		var contact:=s.get_slice(" ",1)
		col.add_child(btn("Contact card · "+Mail.display(contact),recommend.bind(contact)))
	elif s=="@schedule":
		var pic:=TextureRect.new()
		pic.texture=preload("schedule.webp")
		pic.custom_minimum_size=Vector2(355,180)
		pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		col.add_child(pic)
	else:
		var l:=label(s,16,INK,true)
		l.custom_minimum_size.x=clampf(l.get_theme_font("font").get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+28,65,475)
		l.add_theme_stylebox_override("normal",skin(Color("#b2effc") if who=="Me" else Color("#ffffff"),Color("#599ebd") if who=="Me" else Color("#9abed4"),12))
		col.add_child(l)

func answer(id:String,i:int):
	Mail.reply(st.data,id,i,Time.get_unix_time_from_system())
	st.save_state()
	sync()
	render()

func moment_available(who:String)->bool:
	for update in UPDATES:
		if who==update[1] and update[0] in st.data.completed:return true
	return who in ["Qi","Lily","Luca","Naib"] or who in ["Tracy","Martha"] and m.friends.get(who,"")=="accepted"

func choose_filter(who:String):
	filter_who="" if who=="All" else who
	render()

func open_moments(who:String):
	tab="Moments"
	filter_who=who
	render()

func feed():
	var shown:=false
	var posts:Array=[]
	for update in UPDATES:
		if update[0] in st.data.completed:posts.append(update.slice(1))
	posts.append_array(MOMENTS)
	for post in posts:
		var who:String=post[0]
		var post_key:String=who if post in MOMENTS else who+"_"+str(post[2])
		if not moment_available(who) or filter_who not in ["",who]:continue
		shown=true
		var row:=HBoxContainer.new()
		body.add_child(row)
		row.add_child(avatar(who))
		row.add_child(label(Mail.display(who)+"    ·    "+post[2],17))
		body.add_child(label(post[3],17,INK,true))
		var img:=TextureRect.new()
		img.texture=load("res://oph_new/modules/settings/wall%d.webp"%post[1])
		img.custom_minimum_size.y=190
		img.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		body.add_child(img)
		var actions:=HBoxContainer.new()
		actions.alignment=BoxContainer.ALIGNMENT_END
		body.add_child(actions)
		actions.add_child(btn("♥  Liked" if m.likes.get(post_key,false) else "♡  Like",like.bind(post_key)))
		var comment_button:=btn("Comment",comment.bind(who,post_key))
		comment_button.icon=preload("comment.svg")
		actions.add_child(comment_button)
		for j in range(4,post.size()):body.add_child(label(post[j][0]+"   "+post[j][1],15,MUTED,true))
		for note in m.comments.get(post_key,[]):body.add_child(label(str(st.data.id)+"   "+note,15,INK,true))
		body.add_child(HSeparator.new())
	if not shown:body.add_child(label("No moments yet.",16,MUTED))

func like(who:String):
	m.likes[who]=not m.likes.get(who,false)
	st.save_state()
	var y:=scroll.scroll_vertical
	render()
	scroll.set_deferred("scroll_vertical",y)

func comment(who:String,post_key:String):
	var dialog:=ConfirmationDialog.new()
	dialog.title="Comment on "+Mail.display(who)+"’s moment"
	dialog.ok_button_text="Post"
	var field:=LineEdit.new()
	field.placeholder_text="Write a comment…"
	field.max_length=160
	field.custom_minimum_size.x=340
	dialog.borderless=true
	dialog.add_theme_stylebox_override("panel",preload("../daylight/ice.gd").skin(false,20))
	var form:=VBoxContainer.new()
	form.add_theme_constant_override("separation",12)
	dialog.add_child(form)
	var heading:=label(dialog.title,22,Color("#143b67"))
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	form.add_child(heading)
	form.add_child(field)
	field.custom_minimum_size=Vector2(410,44)
	field.add_theme_stylebox_override("normal",skin(Color("#effaff"),Color("#78bde0")))
	field.add_theme_stylebox_override("focus",skin(Color.WHITE,Color("#22b8ec")))
	field.add_theme_color_override("font_color",Color("#153961"))
	field.add_theme_color_override("caret_color",Color("#153961"))
	field.add_theme_color_override("font_placeholder_color",Color("#517388"))
	for control in [dialog.get_ok_button(),dialog.get_cancel_button()]:
		control.custom_minimum_size=Vector2(118,38)
		control.add_theme_stylebox_override("normal",preload("../daylight/ice.gd").skin(control==dialog.get_ok_button()))
		control.add_theme_stylebox_override("hover",preload("../daylight/ice.gd").skin(true))
		control.add_theme_color_override("font_color",Color("#123555"))
		control.add_theme_color_override("font_hover_color",Color("#123555"))
	add_child(dialog)
	dialog.confirmed.connect(func():
		var s:=field.text.strip_edges()
		if not s.is_empty():
			if not m.comments.has(post_key):m.comments[post_key]=[]
			m.comments[post_key].append(s)
			st.save_state()
			var y:=scroll.scroll_vertical
			render()
			scroll.set_deferred("scroll_vertical",y)
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered()
	field.grab_focus()
