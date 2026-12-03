extends "../story/dialogue.gd"

func _ready():
	state=STATE.for_scene(self)
	player_name=state.data.name
	stage="hospital"
	nodes={
		"start":{"speaker":"Doctor","background":"clinic","text":"How are you feeling today?","options":[{"text":"I’m not feeling well. Could you take a look?","next":"treatment"},{"text":"Just passing by.","next":"leave"}]},
		"treatment":{"speaker":"Doctor","background":"clinic","text":"Of course. Let me take care of you.","next":"recovered"},
		"recovered":{"speaker":"Doctor","background":"clinic","text":"The treatment went well. Remember to take good care of yourself.","next":"leave"}
	}
	add_child(history)
	$Review.pressed.connect(open_history)
	history.popup_hide.connect(func():if typing and typing.is_valid():typing.play())
	$Exit.pressed.connect(leave)
	$Advance.pressed.connect(advance)
	for i in 3:get_node("Choice%d"%i).pressed.connect(choose.bind(i))
	$Entrance.texture=preload("art/hospital.webp")
	for child in get_children():
		if child is Control and child!=$Entrance:child.hide()
	var veil:=ColorRect.new()
	add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.color=Color.BLACK
	var fade:=create_tween().set_trans(Tween.TRANS_SINE)
	fade.tween_property(veil,"modulate:a",0.,.2 if Preferences.values.motion else 1.65)
	fade.tween_callback(func():
		veil.queue_free()
		for widget in [$Review,$Exit,$DialogueGlass,$Nameplate,$Speaker,$Line,$Advance]:widget.show()
		show_node("start"))

func set_background(id:String):
	background=id

func health_blocked()->bool:
	return false

func checkpoint(target:String,_option:Dictionary,_log:Array)->bool:
	if target!="recovered":return true
	var before:int=state.data.stats.health
	state.data.stats.health=mini(100,before+10)
	if state.save_state():return true
	state.data.stats.health=before
	return false

func show_node(target:String,option:Dictionary={}):
	if finishing:return
	if target=="leave":leave()
	else:super.show_node(target,option)

func leave():
	if finishing:return
	finishing=true
	get_tree().set_meta("hospital_return",true)
	get_tree().change_scene_to_file.call_deferred("res://oph_new/modules/explore/explore.tscn")
