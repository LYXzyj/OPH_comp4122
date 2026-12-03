extends "../daylight/page.gd"

const RULES = preload("members.json")
const PANEL = preload("panel.gdshader")
const HOME = "res://oph_new/home.tscn"
const BASE = "res://oph_new/modules/base/base.tscn"
const PAPER = Color("#edfaff")
var source: String
var member: String
var state


func _ready() -> void:
	source = str(get_tree().get_meta("member_return", HOME))
	if get_tree().has_meta("member_return"): get_tree().remove_meta("member_return")
	var profile := ConfigFile.new()
	profile.load("user://player_profile.cfg")
	member = str(profile.get_value("player","member","Luca"))
	if get_tree().has_meta("member_selected"):
		member=get_tree().get_meta("member_selected")
		get_tree().remove_meta("member_selected")
	if not RULES.data.roster.has(member): member="Luca"
	state = preload("../player_state.gd").for_scene(self)
	var face := SystemFont.new()
	face.font_names=PackedStringArray(["Arial","Segoe UI"])
	face.font_weight=700
	face.font_italic=true
	title_font.base_font=face
	canvas.free()
	canvas=$Layout
	canvas.size=Vector2(1280,720)
	resized.connect(fit_layout)
	fit_layout()
	render()

func surface(id:String, rect:Rect2, action:=false) -> ColorRect:
	var node:=ColorRect.new()
	node.name=id
	var mat:=ShaderMaterial.new()
	mat.shader=PANEL
	mat.set_shader_parameter("extent",rect.size)
	mat.set_shader_parameter("action",action)
	node.material=mat
	node.mouse_filter=MOUSE_FILTER_IGNORE
	place(node,rect)
	return node

func words(value:String,rect:Rect2,px:int,tint:=PAPER,italic:=true) -> Label:
	var node:=label_at(value,rect,px,italic)
	node.add_theme_color_override("font_color",tint)
	return node

func button(id:String,value:String,r:Rect2,callback:Callable,bright:=false) -> Button:
	var bg:=surface(id+"Glass",r,bright)
	var caption:=words(value,r,17,INK if bright else PAPER)
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var b:=hit(r,value)
	b.name=id
	b.mouse_entered.connect(func(): bg.modulate=Color(1.22,1.28,1.3))
	b.mouse_exited.connect(func(): bg.modulate=Color.WHITE)
	b.pressed.connect(callback)
	return b

var section:Control
var origin:Vector2
var motion:Tween
@export_range(.1,.8) var switch_seconds:=.28

func section_at(id:String, design_origin:Vector2) -> void:
	section=canvas.get_node(id)
	origin=design_origin

func place(node:Control, rect:Rect2) -> void:
	section.add_child(node)
	node.position=rect.position-origin
	node.size=rect.size

func render() -> void:
	for child in canvas.get_children():
		for item in child.get_children():
			child.remove_child(item)
			item.queue_free()
	var d:Dictionary=RULES.data.roster[member]
	var bond:=int(state.data.affinity.get(member,0))
	var qty:=0
	for id in gifts:
		if gifts[id].size()>3:qty+=quantity(id)
	section_at("Portrait",Vector2(-22,56))
	var portrait:=picture(load("res://oph_new/%s.png"%member.to_lower()),Rect2(-22,56,555,585))
	portrait.name="SelectionPortrait"
	section_at("Navigation",Vector2(0,0))
	surface("Navigation",Rect2(0,0,1280,55))
	button("Back","❮  BACK",Rect2(12,7,108,40),go_back)
	words("OPH    /    MEMBER DETAILS",Rect2(150,5,530,44),24)
	button("Home","HOME  ›",Rect2(1158,7,107,40),func(): get_tree().change_scene_to_file(HOME))
	section_at("Identity",Vector2(35,581))
	surface("Nameplate",Rect2(35,581,388,56))
	words(d.id,Rect2(59,583,310,49),30)
	section_at("Roster",Vector2(28,651))
	var i:=0
	for key in RULES.data.roster:
		button("Select"+key,key,Rect2(28+i*116,651,112,43),select_member.bind(key),key==member)
		i+=1
	section_at("Profile",Vector2(510,79))
	surface("ProfileGlass",Rect2(510,79,744,222))
	var crest:=picture(preload("../daylight/watermark.svg"),Rect2(782,85,188,205))
	crest.modulate.a=.20
	words("///   MEMBER PROFILE",Rect2(540,94,540,28),18,Color("#99f1ff"))
	words(d.name+" (Xiao Yao)" if member=="Qi" and state.data.flags.get("bond_Qi_1",false) else d.name,Rect2(540,123,674,58),43)
	words(d.id+"     /     "+d.role,Rect2(542,181,680,35),20)
	words(d.type,Rect2(542,235,95,42),23,Color("#9cefff"))
	button("OpenFile","READ DOSSIER   ›",Rect2(1008,230,211,44),show_file)
	section_at("Bond",Vector2(510,314))
	surface("BondGlass",Rect2(510,314,744,124))
	words("♡   BOND",Rect2(540,324,260,34),22)
	words("%d / 100"%bond,Rect2(540,365,154,47),27)
	var track:=ColorRect.new()
	track.color=Color("#234361")
	place(track,Rect2(700,382,515,12))
	var fill:=ColorRect.new()
	fill.color=Color("#37e4fb")
	place(fill,Rect2(700,382,515*clampf(bond/100.,0,1),12))
	section_at("Interactions",Vector2(510,452))
	surface("InteractionsGlass",Rect2(510,452,744,242))
	words("///   INTERACTION EVENTS",Rect2(540,462,640,32),19,Color("#9beeff"))
	event_row("Gift","Choose a gift","%d in your bag"%qty,510)
	button("GiveGift","GIVE GIFT   ›",Rect2(1035,520,181,48),open_owned,true)
	if directory:
		for child in section.get_children():
			section.remove_child(child)
			child.queue_free()
		surface("StoryDirectory",Rect2(510,452,744,242))
		button("Close","‹   BACK",Rect2(535,467,110,33),flip)
		words("PERSONAL STORIES",Rect2(669,466,410,35),20)
		var episodes:Array=load("res://oph_new/modules/members/stories/"+member+".json").data
		for idx in 3:
			var card=preload("../story/route/ice.tscn").instantiate()
			place(card,Rect2(530+idx*239,536,230,95))
			card.caption=episodes[idx].title
			card.metadata_text="EPISODE %d"%[idx+1]
			card.disabled=not state.bond_open(member,idx)
			card.modulate.a=.49 if card.disabled else 1.
			card.symbol=preload("../story/layers/lock.svg") if card.disabled else preload("../story/layers/book.svg")
			card.pressed.connect(open_episode.bind(idx))
	else:
		event_row("Memory","Hear Their Side of the Story","Personal stories",598)
		button("ReadMemory","READ STORY   ›",Rect2(1035,606,181,48),flip,true)

var directory:=false
func flip():
	var panel:Control=$Layout/Interactions
	if motion: motion.kill()
	panel.pivot_offset=panel.size*.5
	motion=create_tween()
	motion.tween_property(panel,"scale:x",0.,.12)
	motion.tween_callback(func(): directory=not directory; render())
	motion.tween_property(panel,"scale:x",1.,.14)

func open_episode(idx:int):
	if not state.bond_open(member,idx): return
	get_tree().set_meta("member_selected",member)
	get_tree().set_meta("member_return",source)
	get_tree().set_meta("bond_index",idx)
	get_tree().change_scene_to_file.call_deferred("res://oph_new/modules/members/stories/episode.tscn")

func event_row(id:String,title:String,detail:String,y:int) -> void:
	var icon_path:="res://oph_new/modules/members/%s.png"%id.to_lower()
	var badge:=picture(load(icon_path),Rect2(536,y,64,64))
	var glass:=ShaderMaterial.new()
	glass.shader=preload("badge.gdshader")
	glass.set_shader_parameter("center",Vector2(.445,.445) if id=="Gift" else Vector2(.578,.453))
	glass.set_shader_parameter("radius",.418 if id=="Gift" else .404)
	badge.material=glass
	words(title,Rect2(621,y,405,32),22)
	words(detail,Rect2(622,y+34,400,25),16,Color("#c6eeff"),false)

func go_back() -> void:
	get_tree().change_scene_to_file(BASE if source==BASE else HOME)

func select_member(key:String) -> void:
	if member==key: return
	if response:response.kill()
	directory=false
	$Layout/Interactions.scale.x=1.0
	member=key
	if motion: motion.kill()
	render()
	var face:Control=$Layout/Portrait/SelectionPortrait
	face.position.x+=18
	face.modulate.a=.1
	motion=create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	motion.tween_property(face,"position:x",0.,switch_seconds)
	for layer in [face,$Layout/Identity,$Layout/Profile,$Layout/Bond,$Layout/Interactions]:
		layer.modulate.a=.4
		motion.tween_property(layer,"modulate:a",1.,switch_seconds)


const Shop=preload("../base/shop.gd")
var gifts:=Shop.all_goods()
var picked:=""
var gift_amount:SpinBox
var gift_confirm:Button
var gift_popup:PopupPanel
var response:Tween
func quantity(id:String)->int:
	return int(state.data.inventory.get(id,int(RULES.data.starter_quantity) if id.begins_with("gift_") else 0))
func sheet(title:String,width:int,height:int)->PopupPanel:
	var pop:=PopupPanel.new()
	pop.exclusive=true
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("#e6f4ff")
	style.border_color=Color("#63cce9")
	style.set_border_width_all(2)
	style.set_corner_radius_all(9)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:style.set_content_margin(side,16)
	pop.add_theme_stylebox_override("panel",preload("../daylight/ice.gd").skin(false,22))
	add_child(pop)
	var stack:=VBoxContainer.new()
	stack.name="Paper"
	pop.add_child(stack)
	stack.add_theme_constant_override("separation",10)
	stack.add_child(note(title.to_upper(),26,true))
	stack.add_child(HSeparator.new())
	pop.popup_hide.connect(pop.queue_free)
	preload("../daylight/ice.gd").dim(self,pop)
	pop.popup_centered(Vector2i(mini(width,int(size.x*.94)),mini(height,int(size.y*.91))))
	return pop
func note(value:String,px:int,bold:=false)->Label:
	var l:=Label.new()
	l.text=value
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color",INK)
	l.add_theme_font_size_override("font_size",px)
	if bold:l.add_theme_font_override("font",title_font)
	return l
func paper_button(value:String)->Button:
	var b:=Button.new()
	b.text=value
	b.add_theme_color_override("font_color",INK)
	b.add_theme_color_override("font_hover_color",INK)
	for key in ["normal","pressed","hover"]:
		var style:=StyleBoxFlat.new()
		style.bg_color=Color("#99defa") if key!="normal" else Color("#f7fcff")
		style.border_color=Color("#69b9de")
		style.set_border_width_all(1)
		style.set_corner_radius_all(5)
		b.add_theme_stylebox_override(key,preload("../daylight/ice.gd").skin(key=="pressed",8))
	b.custom_minimum_size.y=38
	return b
func open_owned():
	gift_popup=sheet("Give a gift   /   "+member,640,432)
	var paper=gift_popup.get_node("Paper")
	var scroll:=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	paper.add_child(scroll)
	var grid:=GridContainer.new()
	grid.columns=2
	grid.add_theme_constant_override("h_separation",10)
	grid.add_theme_constant_override("v_separation",8)
	scroll.add_child(grid)
	var group:=ButtonGroup.new()
	picked=""
	for id in gifts:
		if gifts[id].size()<4 or quantity(id)<=0:continue
		var b:=paper_button("%s  ×%d"%[gifts[id][0],quantity(id)])
		b.custom_minimum_size=Vector2(252,60)
		b.icon=Shop.item_icon(id)
		b.add_theme_constant_override("icon_max_width",48)
		b.toggle_mode=true
		b.button_group=group
		grid.add_child(b)
		b.pressed.connect(select_gift.bind(id))
	if grid.get_child_count()==0:grid.add_child(note("Your gift bag is empty.",18))
	var row:=HBoxContainer.new()
	paper.add_child(row)
	row.alignment=BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation",12)
	var qty:=note("Quantity",17)
	qty.autowrap_mode=TextServer.AUTOWRAP_OFF
	row.add_child(qty)
	gift_amount=SpinBox.new()
	gift_amount.custom_minimum_size.x=84
	var quantity_field:=gift_amount.get_line_edit()
	quantity_field.add_theme_stylebox_override("normal",preload("../daylight/ice.gd").skin(false,6))
	quantity_field.add_theme_color_override("font_color",INK)
	gift_amount.min_value=1
	row.add_child(gift_amount)
	var close:=paper_button("Cancel")
	row.add_child(close)
	close.pressed.connect(gift_popup.hide)
	gift_confirm=paper_button("Confirm gift")
	gift_confirm.disabled=true
	row.add_child(gift_confirm)
	gift_confirm.pressed.connect(give_selected)
func select_gift(id:String):
	picked=id
	gift_amount.max_value=quantity(id)
	gift_confirm.text="Give "+str(gifts[id][0])
	gift_confirm.disabled=false
func give_selected():
	gift_amount.apply()
	var n:=int(gift_amount.value)
	if picked.is_empty() or n<1 or quantity(picked)<n:return
	var item:Array=gifts[picked]
	var gain:int=item[4] if item[3]==member else 1
	var before:Dictionary=state.data.duplicate(true)
	state.data.inventory[picked]=quantity(picked)-n
	state.data.affinity[member]=mini(100,int(state.data.affinity[member])+gain*n)
	if not state.save_state():
		state.data=before
		gift_confirm.text="Save failed · Try again"
		return
	gift_popup.hide()
	render()
	var words_by_member={"Luca":"You knew exactly what I wanted!","Lily":"Wow! I love it!","Qi":"Thank you. I’ll treasure it.","Naib":"For me? Thanks…"}
	var line:String=words_by_member[member] if gain==5 else ("Thank you for the gift. I really like it." if gain==3 else "Uh, thanks? I’m not sure it’s quite my thing…")
	section_at("Portrait",Vector2(-22,56))
	var bubble:=picture(preload("../../home_assets/thought_bubble.png"),Rect2(25,65,415,162))
	bubble.stretch_mode=TextureRect.STRETCH_SCALE
	var voice:=words(line,Rect2(75,79,280,84),17,PAPER,false)
	voice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	voice.size=Vector2(280,84)
	voice.clip_text=true
	voice.visible_ratio=0
	if response:response.kill()
	response=create_tween()
	response.tween_property(voice,"visible_ratio",1.,line.length()*.032)
	response.tween_interval(8)
	response.tween_callback(bubble.queue_free)
	response.tween_callback(voice.queue_free)
func show_file():
	var d:Dictionary=RULES.data.roster[member]
	var pop:=sheet("OPH   /   PLAYER DOSSIER",780,530)
	var paper=pop.get_node("Paper")
	var scroll:=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	paper.add_child(scroll)
	var body:=VBoxContainer.new()
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	body.add_theme_constant_override("separation",10)
	var top:=HBoxContainer.new()
	body.add_child(top)
	var photo:=TextureRect.new()
	photo.texture=load("res://oph_new/modules/forum/avatars/%s.png"%member.to_upper())
	photo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	photo.custom_minimum_size=Vector2(155,155)
	top.add_child(photo)
	var fields:=GridContainer.new()
	fields.columns=2
	fields.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	fields.add_theme_constant_override("h_separation",18)
	fields.add_theme_constant_override("v_separation",9)
	top.add_child(fields)
	var info=[["Name",d.name],["Player ID",d.id],["Team","OPH"],["Role",d.role],["Personality type",d.type]]
	if d.main!="":info.append(["Signature survivor",d.main])
	for pair in info:
		var field:=VBoxContainer.new()
		field.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		fields.add_child(field)
		var caption:=note(str(pair[0]).to_upper(),12,true)
		caption.add_theme_color_override("font_color",Color("#386c8e"))
		field.add_child(caption)
		field.add_child(note(pair[1],17,true))
	body.add_child(HSeparator.new())
	body.add_child(note("Career",20,true))
	body.add_child(note(d.bio,16))
	body.add_child(note("Personality",20,true))
	body.add_child(note(d.personality,16))
	var likes={"Naib":["Family-size bags of chips","Sports","Spending time with his teammates"],"Qi":["Cooking","Practice","Felt dolls"],"Luca":["Hamsters","Research","Writing game guides"],"Lily":["Streaming","Sunglasses","Bright colors"]}
	var unlocked:Array=[]
	for i in 3:
		if state.bond_open(member,i) or state.data.flags.get("bond_%s_%d"%[member,i],false):unlocked.append(likes[member][i])
	if not unlocked.is_empty():
		body.add_child(note("Personal preferences",20,true))
		body.add_child(note("   /   ".join(unlocked),17))
	var close:=paper_button("Close dossier")
	paper.add_child(close)
	close.pressed.connect(pop.hide)
