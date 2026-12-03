extends Control
const P=preload("preferences.gd")
const Alerts=preload("alerts.gd")
const INK=Color("#16366b")
const SECTIONS=["Audio","Display","Dialogue","Controls"]
const WALLS=["IVL Arena","At the Lounge","Meeting Room","Training Room","Afternoon Café","Generation III"]
var tab:="Overview"
var stage:=Control.new()
var content:VBoxContainer
var status:Label
var draft:Dictionary
var saved:Dictionary
var st
var is_messages:=false
var dialog:ConfirmationDialog
var revert_deadline:=0
var preview_tween:Tween
var last_entries:Array=[]
func box(color:Color,border:Color,radius:=9)->StyleBoxFlat:
	var skin:=StyleBoxFlat.new()
	skin.bg_color=color
	skin.border_color=border
	skin.set_border_width_all(2)
	skin.set_corner_radius_all(radius)
	for side in [SIDE_LEFT,SIDE_RIGHT]:skin.set_content_margin(side,14)
	for side in [SIDE_TOP,SIDE_BOTTOM]:skin.set_content_margin(side,8)
	return skin
func place(node:Control,x,y,w,h):
	stage.add_child(node)
	node.position=Vector2(x,y)
	node.size=Vector2(w,h)
func text_label(caption:String,points:=18)->Label:
	var l:=Label.new()
	l.text=caption
	l.add_theme_font_size_override("font_size",points)
	l.add_theme_color_override("font_color",INK)
	return l
func button(caption:String,callback:Callable,primary:=false)->Button:
	var b:=Button.new()
	b.text=caption
	b.custom_minimum_size.y=39
	b.add_theme_color_override("font_color",Color.WHITE if primary else INK)
	b.add_theme_color_override("font_hover_color",INK)
	b.add_theme_stylebox_override("normal",preload("../daylight/ice.gd").skin(primary,7))
	b.add_theme_stylebox_override("hover",box(Color("#9defff"),Color("#2bccef")))
	b.pressed.connect(callback)
	return b
func _ready():
	st=preload("../player_state.gd").for_scene(self)
	is_messages=get_tree().get_meta("utility","Settings")=="Messages"
	saved=Preferences.values.duplicate()
	draft=saved.duplicate()
	add_child(stage)
	resized.connect(fit)
	fit()
	render()
func fit():
	var factor=minf(size.x/1152.,size.y/648.)
	stage.scale=Vector2.ONE*factor
	stage.position=(size-Vector2(1152,648)*factor)*.5
func render():
	for n in stage.get_children():
		stage.remove_child(n)
		n.queue_free()
	var bg:=TextureRect.new()
	bg.texture=preload("wall4.webp") if is_messages else preload("settings_frame.webp")
	bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	place(bg,0,0,1152,648)
	if is_messages:place(button("❮  BACK     /     "+("MESSAGES" if is_messages else "SETTINGS"),leave),12,12,270,42)
	if is_messages:place(text_label("OPH",24),1060,12,70,42)
	else:
		var back:=Button.new()
		back.flat=true
		back.tooltip_text="Back"
		place(back,6,4,144,52)
		back.pressed.connect(func():
			if tab=="Overview":leave()
			else:select("Overview"))
	var plate:=Panel.new()
	plate.add_theme_stylebox_override("panel",preload("../daylight/ice.gd").skin())
	place(plate,262,72,870,550)
	var tabs:Array=["Inbox"] if is_messages else SECTIONS
	for i in tabs.size():
		var category_name:String=tabs[i]
		if is_messages:place(button(category_name,select.bind(category_name),true),20,101+i*59,213,50)
		else:
			var nav:=Button.new()
			nav.flat=true
			nav.tooltip_text=category_name
			if tab==category_name:nav.add_theme_stylebox_override("normal",box(Color("#3ac9ff48"),Color("#56deff")))
			place(nav,20,110+i*70,215,61)
			nav.pressed.connect(select.bind(category_name))
	var title:=text_label("MESSAGES" if is_messages else ("SETTINGS" if tab=="Overview" else tab.to_upper()),32)
	var typeface:=SystemFont.new()
	typeface.font_names=PackedStringArray(["Segoe UI","Arial"])
	typeface.font_italic=true
	typeface.font_weight=750
	title.add_theme_font_override("font",typeface)
	place(title,288,86,710,49)
	var scroll:=ScrollContainer.new()
	place(scroll,290,147,812,400)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	content=VBoxContainer.new()
	content.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation",10)
	scroll.add_child(content)
	if is_messages:
		inbox()
		place(button("Return to Game",leave,true),922,561,177,43)
		return
	match tab:
		"Overview":
			content.add_child(text_label("Make yourself comfortable."))
			var grid:=GridContainer.new()
			grid.columns=2
			content.add_child(grid)
			var summaries=["Master %d%%  ·  Music %d%%"%[draft.Master,draft.Music],"%s   ·   %d × %d"%["Fullscreen" if draft.fullscreen else "Windowed",P.SIZES[draft.resolution].x,P.SIZES[draft.resolution].y],"Text speed   ·   "+["Slow","Normal","Fast"][draft.speed],"Keyboard & Mouse"]
			for i in 4:
				var card:=button(SECTIONS[i].to_upper()+"\n"+summaries[i]+"\nOpen   ›",select.bind(SECTIONS[i]))
				grid.add_child(card)
				card.custom_minimum_size=Vector2(390,112)
				card.icon=load("res://oph_new/modules/settings/category%d.webp"%i)
				card.alignment=HORIZONTAL_ALIGNMENT_LEFT
				card.add_theme_constant_override("h_separation",14)
			content.add_child(button("Restart game from the beginning",restart))
		"Audio":
			for key in ["Master","Music","Effects","Voice"]:slider(key,key+" volume",0,100)
			toggle("mute","Mute when the game loses focus")
			content.add_child(button("Preview sound effect",AudioManager.play_click))
			content.add_child(button("Preview crowd voices",func():
				var sound:=AudioStreamPlayer.new()
				sound.bus="Voice"
				sound.stream=preload("res://OPH_audio/cheer.mp3")
				add_child(sound)
				sound.finished.connect(sound.queue_free)
				sound.play()))
		"Display":
			toggle("fullscreen","Fullscreen")
			options("resolution","Window resolution",["1152 × 648","1280 × 720","1600 × 900","1920 × 1080"])
			slider("scale","Interface scale (%)",80,125)
			toggle("vsync","Vertical sync")
			toggle("motion","Reduce motion")
			content.add_child(text_label("Home background",22))
			var grid:=GridContainer.new()
			grid.columns=3
			content.add_child(grid)
			for i in range(-1,6):
				var b:=button(("✓  " if draft.wall==i else "")+("Default" if i<0 else WALLS[i]),wall.bind(i))
				if i>=0:
					b.icon=load("res://oph_new/modules/settings/thumb%d.webp"%i)
					b.add_theme_constant_override("icon_max_width",86)
				grid.add_child(b)
		"Dialogue":
			options("speed","Text speed",["Slow","Normal","Fast"])
			toggle("auto","Auto advance")
			slider("delay","Auto delay (seconds)",1,10)
			toggle("read_only","Skip previously read lines only")
			toggle("pause_choice","Pause auto mode at choices")
			var preview:=text_label("Meet you in the training room.")
			content.add_child(preview)
			content.add_child(button("Preview text speed",func():
				if preview_tween:preview_tween.kill()
				preview.visible_ratio=0
				preview_tween=create_tween()
				preview_tween.tween_property(preview,"visible_ratio",1.,preview.text.length()/float([22,42,80][draft.speed]))))
		"Controls":
			for line in ["Click  /  Space     Advance dialogue","Enter     Confirm the focused choice","Esc     Close history or leave the story","A     Toggle auto advance","Hold Ctrl     Skip dialogue","H     Open dialogue history"]:
				var parts:PackedStringArray=line.split("     ")
				var shortcut:=row(parts[1])
				var keycap:=PanelContainer.new()
				keycap.add_theme_stylebox_override("panel",preload("../daylight/ice.gd").skin(false,7))
				shortcut.add_child(keycap)
				var label:=text_label(parts[0],18)
				label.custom_minimum_size.x=135
				label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
				keycap.add_child(label)
	if tab=="Controls":
		place(button("Back to Settings",select.bind("Overview"),true),896,561,203,44)
		return
	place(button("Restore defaults",defaults),290,561,165,44)
	place(button("Return to Game" if tab=="Overview" else "Cancel",leave if tab=="Overview" else cancel_page),752,561,172,44)
	place(button("Apply",apply,true),937,561,162,44)
	status=text_label("",15)
	place(status,464,564,285,40)
func select(which):
	if which==tab:return
	navigate(func():tab=which;render())
func cancel_page():
	discard()
	tab="Overview"
	render()
func row(caption:String)->HBoxContainer:
	var r:=HBoxContainer.new()
	content.add_child(r)
	var l:=text_label(caption)
	l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	r.add_child(l)
	return r
func slider(key:String,caption:String,low:int,high:int):
	var r:=row(caption)
	var v:=HSlider.new()
	v.add_theme_stylebox_override("slider",box(Color("#b1c8e5"),Color("#97accd"),4))
	v.add_theme_stylebox_override("grabber_area",box(Color("#188fdf"),Color("#51cfff"),4))
	v.min_value=low
	v.max_value=high
	v.value=draft[key]
	if key=="delay":v.editable=draft.auto
	v.custom_minimum_size.x=245
	r.add_child(v)
	var l:=text_label(str(int(v.value)))
	l.custom_minimum_size.x=55
	r.add_child(l)
	v.value_changed.connect(func(n):
		draft[key]=int(n)
		l.text=str(int(n))
		if key in ["Master","Music","Effects","Voice"]:
			Preferences.values[key]=int(n)
			Preferences.apply_audio())
func toggle(key:String,caption:String):
	var r:=row(caption)
	var b:=button("ON   ●" if draft[key] else "○   OFF",func():pass,draft[key])
	b.custom_minimum_size.x=94
	r.add_child(b)
	b.pressed.connect(func():
		draft[key]=not draft[key]
		render())
func options(key:String,caption:String,choices:Array):
	var r:=row(caption)
	for i in choices.size():
		var option:=button(choices[i],func():draft[key]=i;render(),i==draft[key])
		r.add_child(option)
func wall(i):
	draft.wall=i
	render()
func ask(title:String,body:String,ok:String,yes:Callable,no:=Callable(),danger:=false):
	var d:=ConfirmationDialog.new()
	dialog=d
	add_child(d)
	d.title=title
	d.dialog_text=body
	d.ok_button_text=ok
	if danger:d.get_label().add_theme_color_override("font_color",Color("#ff6666"))
	d.confirmed.connect(func():d.hide();dialog=null;yes.call();d.queue_free())
	d.canceled.connect(func():
		d.hide()
		dialog=null
		if no.is_valid():no.call()
		d.queue_free())
	d.get_cancel_button().text="Revert" if title=="Keep display settings?" else "Cancel"
	var panel=preload("../daylight/ice.gd").skin(false,22)
	d.add_theme_stylebox_override("panel",panel)
	d.get_label().add_theme_color_override("font_color",Color("#b51e39") if danger else INK)
	d.borderless=true
	d.get_label().horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	d.get_label().autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	d.get_label().custom_minimum_size=Vector2(450,76)
	var headline:=text_label(title.to_upper(),27)
	d.add_child(headline)
	headline.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	d.move_child(headline,0)
	var stack:=VBoxContainer.new()
	d.add_child(stack)
	headline.reparent(stack)
	d.get_label().reparent(stack)
	for b in [d.get_ok_button(),d.get_cancel_button()]:
		b.add_theme_stylebox_override("normal",preload("../daylight/ice.gd").skin(b==d.get_ok_button(),9))
		b.add_theme_color_override("font_color",Color.WHITE if b==d.get_ok_button() else INK)
	preload("../daylight/ice.gd").dim(self,d)
	d.popup_centered()
func defaults():
	ask("Restore defaults?","Restore "+("all preferences" if tab=="Overview" else tab.to_lower()+" settings")+" to their original values?","Restore defaults",func():
		var keys:Array=P.DEFAULT.keys() if tab=="Overview" else {"Audio":["Master","Music","Effects","Voice","mute"],"Display":["fullscreen","resolution","scale","vsync","motion","wall"],"Dialogue":["speed","auto","delay","read_only","pause_choice"]}[tab]
		for key in keys:draft[key]=P.DEFAULT[key]
		for_defaults()
		if tab=="Overview":apply())
func apply():
	Preferences.values=draft.duplicate()
	Preferences.apply_audio()
	if draft.fullscreen!=saved.fullscreen or draft.resolution!=saved.resolution or draft.scale!=saved.scale or draft.vsync!=saved.vsync:
		Preferences.apply_display()
		revert_deadline=Time.get_ticks_msec()+15000
		ask("Keep display settings?","Reverting in 15 seconds.","Keep changes",commit,revert_display)
	else:commit()
func commit():
	revert_deadline=0
	if Preferences.save():
		saved=draft.duplicate()
		status.text="Settings saved"
		if after_apply.is_valid():
			var action:=after_apply
			after_apply=Callable()
			action.call()
	else:status.text="Could not save settings"
func revert_display():
	after_apply=Callable()
	revert_deadline=0
	for key in ["fullscreen","resolution","scale","vsync"]:draft[key]=saved[key]
	Preferences.values=draft.duplicate()
	Preferences.apply_display()
	render()
func leave():navigate(home)
func discard():
	draft=saved.duplicate()
	Preferences.values=saved.duplicate()
	Preferences.apply_audio()
func navigate(destination:Callable):
	if draft==saved:
		destination.call()
		return
	ask("Unsaved changes","You have changes that have not been applied.","Apply & Leave",func():after_apply=destination;apply())
	var d:=dialog
	d.get_cancel_button().text="Keep Editing"
	var drop:=d.add_button("Discard Changes",true)
	drop.pressed.connect(func():
		d.hide()
		d.queue_free()
		dialog=null
		discard()
		destination.call())
func home():get_tree().change_scene_to_file("res://oph_new/home.tscn")
func restart():
	ask("Restart the game?","Return to the opening and create a new player profile?","Continue",func():
		ask("Final confirmation","ALL PLAYER DATA WILL BE ERASED. This cannot be undone.","Erase data and restart",erase,Callable(),true))
func erase():
	var directory:=DirAccess.open("user://")
	var moved:Array=[]
	for f in ["player_profile.cfg","oph_player_state_v1.cfg","oph_tutorial_state.cfg","oph_settings.cfg"]:
		if not directory.file_exists(f):continue
		if directory.rename(f,f+".restart")!=OK:
			for prior in moved:directory.rename(prior+".restart",prior)
			status.text="Restart failed."
			return
		moved.append(f)
	for f in moved:directory.remove(f+".restart")
	Preferences.values=P.DEFAULT.duplicate()
	Preferences.read_lines.clear()
	Preferences.apply_audio()
	Preferences.apply_display()
	AudioManager.stop_music()
	for key in get_tree().get_meta_list():get_tree().remove_meta(key)
	get_tree().change_scene_to_file.call_deferred("res://title_screen.tscn")
func inbox():
	last_entries=Alerts.collect(st)
	if last_entries.is_empty():content.add_child(text_label("You’re all caught up."))
	for section in ["Forum","ContactButton","TeamBase","Explore"]:
		var first:=true
		for item in last_entries:
			if item[0]!=section:continue
			if first:
				content.add_child(text_label({"Forum":"Team Forum","ContactButton":"Your teammates","TeamBase":"Team Base","Explore":"Explore"}[section],22))
				first=false
			var entry:=button(item[1]+"    ›",follow.bind(item))
			entry.alignment=HORIZONTAL_ALIGNMENT_LEFT
			content.add_child(entry)
func follow(item):
	var path:String
	match item[0]:
		"Forum":
			get_tree().set_meta("notification_thread",item[2])
			path="forum/forum"
		"Explore":path="explore/explore"
		"ContactButton":
			get_tree().set_meta("member_selected",item[2][0])
			get_tree().set_meta("bond_index",item[2][1])
			path="members/stories/episode"
		"TeamBase":
			if item[2] is int:
				get_tree().set_meta("base_visit","Kitchen")
				get_tree().set_meta("cafeteria_event",item[2])
				path="story/dialogue"
			else:path="story/season/practice"
	get_tree().change_scene_to_file("res://oph_new/modules/"+path+".tscn")
var after_apply:=Callable()
var poll:=0.
func _process(delta):
	if revert_deadline and is_instance_valid(dialog):
		var remaining:=ceili((revert_deadline-Time.get_ticks_msec())/1000.)
		dialog.dialog_text="Reverting in %d seconds."%remaining
		if remaining<=0:
			dialog.hide()
			dialog.canceled.emit()
	if is_messages:
		poll+=delta
		if poll>=1:
			poll=0
			if last_entries!=Alerts.collect(st):render()

func for_defaults():
	for key in ["Master","Music","Effects","Voice","mute"]:Preferences.values[key]=draft[key]
	Preferences.apply_audio()
	render()
