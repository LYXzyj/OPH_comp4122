extends "../daylight/page.gd"

# Display name, price, use description, optional recipient and bond.
const GOODS := {
	"rewind_photo":["Joseph’s Rewind Photo",3000,"If you could start over, would things turn out differently? Restarts at 1-1. Two purchases per player."],
	"training_pass":["Training pass",150,"Adds one rewarded clear at the Training Room."],
	"coffee":["Iced Americano",10,"Health +1."],
	"medicine":["Medicine",50,"Health +5. Five player attributes +2 each."],
	"stimulant":["Stimulant",200,"Health -5. Radar +3 growth tiers. Operation, Awareness, Reaction and Mentality +3. A second purchase ends the session."],
	"family_chips":["Family-size potato chips",20,"Naib · Bond +3","Naib",3],
	"wristband":["Sports wristband",50,"Naib · Bond +5","Naib",5],
	"console":["Game console",70,"Luca · Bond +5","Luca",5],
	"hamster_food":["Hamster treats",50,"Luca · Bond +3","Luca",3],
	"pompoms":["Colourful pom-poms",20,"Lily · Bond +3","Lily",3],
	"shades":["New sunglasses",50,"Lily · Bond +5","Lily",5],
	"xiao":["Xiao flute",70,"Qi Shiyi · Bond +5","Qi",5],
	"phone_charm":["Phone charm",20,"Qi Shiyi · Bond +3","Qi",3]}
var amount:SpinBox
var state
enum Tab { SUPPLIES, GIFTS, OWNED }
var tab:=Tab.SUPPLIES
var return_member:=""
var catalog:=GOODS.duplicate(true)
const MEMBER_RULES=preload("../members/members.json")

var selected:="training_pass"
var ended:=false
var scroll:ScrollContainer
var scroll_y:=0
func _ready():
	state=preload("../player_state.gd").for_scene(self)
	catalog=all_goods()
	catalog.red_pepper_sauce=["Red pepper sauce",0,"A keepsake from your welcome dinner."]
	if get_tree().has_meta("gift_recipient"):
		return_member=get_tree().get_meta("gift_recipient")
		get_tree().remove_meta("gift_recipient")
		tab=Tab.OWNED
		selected=""
		for id in catalog:
			if catalog[id].size()>3 and catalog[id][3]==return_member and quantity(id)>0:
				selected=id
				break
	add_child(canvas)
	canvas.size=Vector2(1280,720)
	resized.connect(fit_layout)
	fit_layout()
	draw_shop()

func btn(caption:String,rect:Rect2,action:Callable,active:=false)->Button:
	var b:=Button.new()
	b.text=caption
	for k in ["normal","hover","pressed","focus","disabled"]:
		var box:=StyleBoxFlat.new()
		box.bg_color=Color("#c3e4ff") if active or k=="hover" else Color("#edf4ff")
		box.border_color=Color("#527bb5")
		box.set_border_width_all(1)
		box.set_corner_radius_all(8)
		if k=="focus": box.draw_center=false
		b.add_theme_stylebox_override(k,box)
	for k in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]: b.add_theme_color_override(k,INK)
	b.add_theme_color_override("font_disabled_color",Color("#425a70"))
	b.pressed.connect(action)
	place(b,rect)
	return b

func quantity(id:String) -> int:
	var fallback:=int(MEMBER_RULES.data.starter_quantity) if id.begins_with("gift_") else 0
	return int(state.data.inventory.get(id,fallback))

func back_from_shop():
	if return_member.is_empty():
		get_tree().change_scene_to_file.call_deferred("res://oph_new/modules/base/base.tscn")
	else:
		get_tree().set_meta("member_selected",return_member)
		get_tree().change_scene_to_file.call_deferred("res://oph_new/modules/members/members.tscn")

func draw_shop():
	for child in canvas.get_children():
		canvas.remove_child(child)
		child.queue_free()
	picture(preload("counter.png"),Rect2(0,0,1280,720))
	var pane:=ColorRect.new()
	pane.color=Color("#e4effb")
	place(pane,Rect2(769,0,511,720))
	btn("‹  Back",Rect2(10,6,118,43),back_from_shop)
	label_at("Campus Supply Shop",Rect2(791,12,270,45),24)
	label_at("¥ %d"%state.data.salary,Rect2(1090,12,171,45),23)
	btn("Training supplies",Rect2(788,70,178,43),category.bind(Tab.SUPPLIES),tab==Tab.SUPPLIES)
	btn("Gifts",Rect2(974,70,131,43),category.bind(Tab.GIFTS),tab==Tab.GIFTS)
	btn("Owned",Rect2(1113,70,140,43),category.bind(Tab.OWNED),tab==Tab.OWNED)
	scroll=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	place(scroll,Rect2(788,125,473,425))
	var list:=VBoxContainer.new()
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",8)
	scroll.add_child(list)
	if tab==Tab.OWNED and quantity(selected)<=0: selected=""
	for id in catalog:
		var item:Array=catalog[id]
		if tab==Tab.OWNED:
			if quantity(id)<=0: continue
			if selected.is_empty(): selected=id
		elif not GOODS.has(id) or (item.size()>3)!=(tab==Tab.GIFTS): continue
		var card:=btn("",Rect2(),pick.bind(id),id==selected)
		card.reparent(list)
		card.custom_minimum_size.y=126 if id in ["stimulant","rewind_photo"] else 90
		card.accessibility_name="%s, ¥%d"%[item[0],item[1]]
		var icon:=TextureRect.new()
		icon.texture=item_icon(id)
		icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
		card.add_child(icon)
		icon.position=Vector2(10,10)
		icon.size=Vector2(68,68)
		card_label(card,str(item[0]),Rect2(89,6,266,31),19)
		card_label(card,"× %d"%quantity(id) if tab==Tab.OWNED else "¥ %d"%item[1],Rect2(367,7,76,30),17)
		card_label(card,str(item[2]),Rect2(89,36,352,86 if id in ["stimulant","rewind_photo"] else 49),15)
	scroll.set_deferred("scroll_vertical",scroll_y)
	if selected.is_empty():
		label_at("Your bag is empty.",Rect2(792,200,446,60),22)
		return
	var details:Array=catalog[selected]
	label_at("%s   ×%d"%[details[0],quantity(selected)],Rect2(791,563,333,45),19)
	amount=SpinBox.new()
	amount.min_value=1
	var price:int=details[1]
	var owned:=int(quantity(selected))
	amount.max_value=maxi(1,owned if tab==Tab.OWNED else maxi(floori(float(state.data.salary)/price),owned))
	amount.step=1
	amount.value=1
	amount.editable=true
	var field:=amount.get_line_edit()
	var skin:=StyleBoxFlat.new()
	skin.bg_color=Color("#edf4ff")
	skin.border_color=Color("#527bb5")
	skin.set_border_width_all(1)
	skin.set_corner_radius_all(7)
	field.alignment=HORIZONTAL_ALIGNMENT_CENTER
	field.add_theme_stylebox_override("normal",skin)
	var focus_skin:=skin.duplicate() as StyleBoxFlat
	focus_skin.border_color=Color("#217bd1")
	focus_skin.set_border_width_all(2)
	field.add_theme_stylebox_override("focus",focus_skin)
	field.add_theme_color_override("font_color",INK)
	field.add_theme_color_override("caret_color",INK)
	amount.add_theme_color_override("up_icon_modulate",INK)
	amount.add_theme_color_override("down_icon_modulate",INK)
	place(amount,Rect2(1140,566,108,40))
	var buy_btn:=btn("Buy",Rect2(791,634,218,54),confirm.bind(true),true)
	var use_btn:=btn("Give gift" if details.size()>3 else "Use item",Rect2(1020,634,233,54),confirm.bind(false))
	use_btn.visible=details.size()<=3
	buy_btn.visible=tab!=Tab.OWNED
	var update:=func(value:float):
		var n:=int(value)
		buy_btn.text="Buy   ¥%d"%(price*n)
		buy_btn.disabled=not can_transact(selected,true,n)
		use_btn.disabled=not can_transact(selected,false,n)
	amount.value_changed.connect(update)
	update.call(1)

func can_transact(id:String,buy:bool,n:int) -> bool:
	if ended or n<1 or not catalog.has(id): return false
	if buy:
		if not GOODS.has(id) or tab==Tab.OWNED: return false
		if id=="rewind_photo" and n+int(state.data.get("photo_bought",0))>2: return false
		if id=="stimulant" and n>2-int(state.data.get("stimulant_buys",0))%2: return false
		return int(state.data.salary)>=int(GOODS[id][1])*n
	if catalog[id].size()>3:return false
	return id!="red_pepper_sauce" and quantity(id)>=n and (id!="rewind_photo" or n==1)

func card_label(card:Control,words:String,rect:Rect2,pixels:int):
	var label:=Label.new()
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",pixels)
	label.add_theme_color_override("font_color",INK)
	card.add_child(label)
	label.position=rect.position
	label.size=rect.size
	label.text=words

func category(value:Tab):
	scroll.scroll_vertical=0
	tab=value
	pick("" if tab==Tab.OWNED else ("family_chips" if tab==Tab.GIFTS else "training_pass"))
func pick(id:String):
	scroll_y=scroll.scroll_vertical
	selected=id
	draw_shop()
func confirm(buy:bool):
	amount.apply()
	var n:=int(amount.value)
	if not can_transact(selected,buy,n): return
	var item:Array=catalog[selected]
	var message:String="Buy %d × %s for ¥%d?"%[n,item[0],int(item[1])*n] if buy else "Use %d × %s? %s"%[n,item[0],item[2]]
	if selected=="rewind_photo":
		message+=(" Purchases left: %d."%(2-int(state.data.get("photo_bought",0)))) if buy else " All story progress, money, bonds and training gains will reset."
	if buy and selected=="stimulant" and (int(state.data.get("stimulant_buys",0))+n)%2==0:
		message+=" This purchase will close the game."
	dialog_box("Confirm purchase" if buy else "Use item",message,"CONFIRM",transact.bind(selected,buy,n))

func transact(id:String,buy:bool,n:int=1):
	if not can_transact(id,buy,n): return
	if id=="rewind_photo" and not buy:
		if state.rewind_run():
			ended=true
			get_tree().set_meta("story_menu_chapter",0)
			get_tree().change_scene_to_file.call_deferred("res://oph_new/modules/story/dialogue.tscn")
		else: dialog_box("Save failed","Please try again.","OK",func(): pass,false)
		return
	var item:Array=catalog[id]
	var old:Dictionary=state.data.duplicate(true)
	var bag:Dictionary=state.data.inventory
	var qty:int=quantity(id)
	if buy:
		state.data.salary-=int(item[1])*n
		bag[id]=qty+n
		if id=="rewind_photo": state.data.photo_bought=int(state.data.get("photo_bought",0))+n
		if id=="stimulant": state.data.stimulant_buys=int(state.data.get("stimulant_buys",0))+n
	else:
		bag[id]=qty-n
		if id=="training_pass":
			var extensions:Dictionary=state.data.get("training_extensions",{}).duplicate()
			var period:String=state.training_period()
			extensions[period]=int(extensions.get(period,0))+n
			state.data.training_extensions=extensions
		elif id=="coffee": state.data.stats.health=mini(100,state.data.stats.health+n)
		else:
			var stimulant:=id=="stimulant"
			state.data.stats.health=clampi(state.data.stats.health+(-5 if stimulant else 5)*n,0,100)
			for key in ["operation","awareness","reaction","teamwork","mentality"]:
				if not stimulant or key!="teamwork":state.data.stats[key]+=(3 if stimulant else 2)*n
			if stimulant:state.data.match_growth=int(state.data.get("match_growth",0))+3*n
	if not state.save_state():
		state.data=old
		dialog_box("Save failed","Please try again.","OK",func(): pass,false)
		return
	if buy and id=="stimulant" and state.data.stimulant_buys%2==0:
		ended=true
		get_tree().quit.call_deferred()
		return
	draw_shop()
	if buy and item.size()>3:dialog_box.call_deferred("Purchase complete","Your gifts are ready. Open a member profile and select Give Gift.","OK",func():pass,false)

static func all_goods()->Dictionary:
	var all:=GOODS.duplicate(true)
	for who in MEMBER_RULES.data.roster:
		var profile:Dictionary=MEMBER_RULES.data.roster[who]
		all[profile.item]=[profile.gift,0,"%s · Bond +3"%who,who,3]
	return all

static func item_icon(id:String)->Texture2D:
	var icon_id:String="family_chips" if id=="gift_chips" else id
	var path:="res://oph_new/modules/base/goods/%s.svg"%icon_id
	return load(path) if ResourceLoader.exists(path) else preload("../members/gift.png")
