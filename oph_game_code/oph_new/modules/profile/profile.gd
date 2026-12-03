extends "res://oph_new/modules/daylight/page.gd"
const Model = preload("ability_preview.gd")
const Radar = preload("radar.gd")
const PROFILE := "user://player_profile.cfg"
const STATE := "user://oph_player_state_v1.cfg"
const NOTE := "Your appearance is permanent\nonce confirmed."
var profile := ConfigFile.new()
var chosen := 0
var locked := false
var portrait: TextureRect
var looks: Array[Button] = []
var confirm: Button
var notice: Label
var editor: LineEdit
var frame := Panel.new()
var tick: Label
var motion: Tween
var confirm_art: TextureRect
var name_action: Button
var lock_text: Label

func _ready() -> void:
	profile.load(PROFILE)
	prepare(ART+"atrium.png","PLAYER PROFILE")
	var saved := int(profile.get_value("player","portrait",-1))
	locked = saved in range(6)
	chosen = saved if locked else 0
	portrait = picture(null,Rect2(28,57,294,598))
	plate(Rect2(320,120,306,516))
	asset("select",Rect2(332,135,155,27),true)
	var skin := StyleBoxFlat.new()
	skin.draw_center=false
	skin.border_color=Color.WHITE
	skin.set_border_width_all(2)
	skin.shadow_color=CYAN
	skin.shadow_size=8
	frame.add_theme_stylebox_override("panel",skin)
	frame.mouse_filter=MOUSE_FILTER_IGNORE
	for i in 6:
		var rect := Rect2(339+(i%3)*92,174+floori(i/3.)*140,89,133)
		plate(rect,1)
		var source:Texture2D=load("res://oph_new/modules/profile/art/look%d.webp" % i)
		var crop := AtlasTexture.new()
		crop.atlas=source
		var w:=minf(source.get_width(),source.get_height()*.22)
		crop.region=Rect2((source.get_width()-w)*.5,0,w,w*1.5)
		picture(crop,rect.grow(-2)).stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		var b := hit(rect,"Look %d" % (i+1))
		b.pressed.connect(select_look.bind(i))
		looks.append(b)
	place(frame,Rect2(0,0,91,135))
	tick=label_at("✓",Rect2(0,0,26,25),23)
	tick.add_theme_color_override("font_color",Color.WHITE)
	tick.add_theme_constant_override("outline_size",3)
	tick.add_theme_color_override("font_outline_color",Color("#008fc6"))
	confirm_art=asset("confirm",Rect2(338,495,272,52))
	confirm=hit(Rect2(338,495,272,52),"Confirm look")
	confirm.mouse_entered.connect(func(): confirm_art.modulate=Color(1.1,1.1,1.1))
	confirm.mouse_exited.connect(func(): confirm_art.modulate=Color.WHITE)
	confirm.pressed.connect(func(): dialog_box("Confirm your appearance?",NOTE+"\n\n无性别区分，因为第五人格只区分你的游戏水平是人类还是猪。","CONFIRM",lock_look))
	lock_text=label_at("✓   LOOK CONFIRMED",Rect2(352,495,253,52),21)
	notice=label_at(NOTE,Rect2(347,557,253,59),15,false)
	notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	notice.size=Vector2(253,65)
	refresh_look()
	plate(Rect2(634,120,621,96))
	editor=LineEdit.new()
	editor.text=str(profile.get_value("player","name","Player"))
	editor.max_length=32
	editor.add_theme_font_override("font",title_font)
	editor.add_theme_font_size_override("font_size",34)
	editor.add_theme_color_override("font_color",INK)
	editor.add_theme_color_override("caret_color",INK)
	editor.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	place(editor,Rect2(663,124,374,47))
	name_action=hit(Rect2(1050,132,79,33),"Edit name")
	name_action.text="✎"
	name_action.add_theme_color_override("font_color",INK)
	name_action.add_theme_font_size_override("font_size",22)
	name_action.pressed.connect(func(): if editor.has_meta("editing"): save_name()
	else: editor.grab_focus())
	editor.focus_entered.connect(func(): editor.set_meta("editing",true); name_action.text="SAVE")
	editor.text_submitted.connect(func(_value: String): save_name())
	asset("academy",Rect2(667,174,212,31),true)
	var brand:=label_at("OPH",Rect2(1132,134,102,52),38)
	brand.modulate.a=.23
	var state:=ConfigFile.new()
	state.load(STATE)
	var data:Dictionary=state.get_value("state","data",{})
	if data.get("ending","") in ["E3","E4"]:
		editor.size.x=240
		var mark:=label_at(preload("../player_state.gd").ENDING_NAMES[data.ending],Rect2(905,130,144,36),16)
		mark.add_theme_color_override("font_color",Color("#a82335"))
	preload("../player_state.gd").refresh_xp(data)
	var stats:Dictionary=data.get("stats",{}).duplicate()
	if not data.has("health_initialized") and int(stats.get("health",0))==0: stats.health=70
	plate(Rect2(635,225,589,114))
	asset("status",Rect2(651,230,173,26),true)
	asset("rank",Rect2(663,264,74,62),true)
	label_at("Lv. %d   /   %s" % [int(data.get("level",1)),data.get("rank","Rookie")],Rect2(760,256,403,43),28)
	var xp:=int(data.get("xp",0))
	var cap:=maxi(1,int(data.get("xp_next",100)))
	label_at("XP   %d / %d     ·     Power  %d" % [xp,cap,int(data.power)],Rect2(766,294,272,19),14)
	bar(Rect2(767,316,401,9),xp,cap)
	plate(Rect2(635,350,620,287))
	asset("attributes",Rect2(652,357,236,28),true)
	for i in 6:
		var key:String=["Operation","Awareness","Reaction","Teamwork","Mentality","Health"][i]
		var y:=394+i*38
		if i==1: label_at("◎",Rect2(654,y,32,32),24)
		else: asset("stat%d" % maxi(0,i-1),Rect2(652,y,33,33),true)
		label_at(key,Rect2(694,y-3,164,24),16)
		bar(Rect2(696,y+21,197,9),int(stats.get(key.to_lower(),0)),100)
		label_at(str(int(stats.get(key.to_lower(),0))),Rect2(902,y,39,29),18)
	label_at("MATCH PROFILE   /   CONTACT",Rect2(954,361,278,25),15)
	var chart:=Radar.new()
	chart.values=preload("contact_metrics.json").data.get(str(profile.get_value("player","member","Luca")),preload("contact_metrics.json").data.Luca).duplicate()
	var increments:=[60.,0.5,1.,0.02,0.02,1.]
	for i in increments.size(): chart.values[i]+=increments[i]*int(data.get("match_growth",0))
	var role:String=str(profile.get_value("player","position","Decoder"))
	var axis:int={"Decoder":5,"Support":3,"Rescuer":4,"Kiter":2,"Disruptor":2}.get(role,5)
	chart.values[axis]+=increments[axis]*int(data.get("primary_growth",0))
	var gains:Dictionary=data.get("extra_training",{})
	var axes:={"kite":2,"assist":3,"rescue":4,"decode":5}
	var power:=float(data.get("training_clears",0))
	for key in axes:
		var n:int=gains.get(key,0)
		var new_points:int=data.get("training_axis_points",{}).get(key,0)
		chart.values[axes[key]]+=increments[axes[key]]*(n+new_points)
		power+=n*(1.0 if axes[key]==axis else 0.8)
	chart.values[0]+=increments[0]*power
	chart.values[1]=minf(100.,chart.values[1]+increments[1]*power)

	place(chart,Rect2(958,385,300,285))
	chart.scale=Vector2(.92,.89)

func bar(rect:Rect2,value:int,maximum:int) -> void:
	plate(rect,1)
	var width:=rect.size.x*clampf(float(value)/maximum,0,1)
	if width>0: plate(Rect2(rect.position,Vector2(width,rect.size.y)),2)

func select_look(i:int) -> void:
	if locked or i==chosen: return
	var shift:=12 if i>chosen else -12
	chosen=i
	refresh_look()
	if motion: motion.kill()
	portrait.position.x=28+shift
	portrait.modulate.a=.28
	motion=create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	motion.tween_property(portrait,"position:x",28.,.24)
	motion.tween_property(portrait,"modulate:a",1.,.2)

func refresh_look() -> void:
	portrait.texture=load("res://oph_new/modules/profile/art/look%d.webp" % chosen)
	frame.position=looks[chosen].position-Vector2.ONE
	tick.position=frame.position+Vector2(64,101)
	for b in looks: b.disabled=locked
	confirm.disabled=locked
	confirm_art.visible=not locked
	lock_text.visible=locked

func lock_look() -> void:
	if locked: return
	profile.set_value("player","portrait",chosen)
	if profile.save(PROFILE) != OK:
		profile.erase_section_key("player","portrait")
		notice.text = "Could not save. Please try again."
		return
	locked = true
	refresh_look()

func save_name() -> void:
	var updated := editor.text.strip_edges()
	if updated.is_empty():
		notice.text = "Enter a name first.\n\n"+NOTE
		return
	var previous = profile.get_value("player","name","Player")
	profile.set_value("player","name",updated)
	if profile.save(PROFILE) != OK:
		profile.set_value("player","name",previous)
		notice.text = "Could not save. Please try again."
		return
	var shared := get_node_or_null("/root/PlayerState")
	if shared: shared.data["name"] = updated
	editor.text = updated
	editor.release_focus()
	if editor.has_meta("editing"): editor.remove_meta("editing")
	name_action.text="✎"
	notice.text = "Name saved.\n\n"+NOTE
