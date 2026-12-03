extends Control

const CATALOG = preload("res://oph_new/modules/story/route/chapters.json")
const SUMMER=["season","stream","midnight","regular","finals"]
const BRANCHES=[
 {"flag":"again","source":1,"stage":3,"code":"2-2b","title":"Again","summary":"A familiar account sends a second offer. This time, the price has gone up."},
 {"flag":"wrist","source":2,"stage":2,"code":"2-3A","title":"Wrist Pain","summary":"Your teammate notices your hand shaking outside the training room."},
 {"flag":"summer_win","source":4,"stage":4,"code":"2-5W","title":"Champion","summary":"Gold confetti falls as OPH gather for a photograph with the summer trophy."},
 {"flag":"summer_loss","source":4,"stage":4,"code":"2-5L","title":"Rooftop","summary":"After the final, you find Naib alone on the roof of the team base."}
]
const AUTUMN=preload("../player_state.gd").AUTUMN
const AUTUMN_BRANCHES=[
 {"flag":"autumn_again","source":2,"stage":2,"code":"3-3b","title":"He's Back","summary":"The stranger returns with double the money."},
 {"flag":"autumn_truth","source":3,"stage":3,"code":"3-4B","title":"The Truth","summary":"Qi wants an honest answer about your recent matches."},
 {"flag":"autumn_pain","source":3,"stage":3,"code":"3-4A","title":"Painkillers","summary":"Your teammate finds a box of painkillers in your bag."},
 {"flag":"autumn_win","source":5,"stage":5,"code":"3-6W","title":"Autumn Champion","summary":"OPH lift the autumn trophy in front of Lily's family."},
 {"flag":"autumn_loss","source":5,"stage":5,"code":"3-6L","title":"It's Okay","summary":"After the final, Lily finds something worth keeping."}]
const ABYSS_BRANCHES=[
 {"flag":"abyss_warning","source":0,"stage":0,"code":"4-1W","title":"Warning","summary":"A past boosting job catches up with you."},
 {"flag":"abyss_combo","source":2,"stage":2,"code":"4-3A","title":"One Escape","summary":"Your partner trusts you to make the hatch."}]
func stages() -> Array:
 return state.ABYSS if chapter==3 else AUTUMN if chapter==2 else SUMMER
func branches() -> Array:
 return ABYSS_BRANCHES if chapter==3 else AUTUMN_BRANCHES if chapter==2 else BRANCHES
func stage_available(index:int) -> bool:
 if chapter==3: return state.data.flags.get("abyss_qualified",false) if index==0 else stages()[index-1] in state.data.completed
 if chapter==1: return passed if index==0 else SUMMER[index-1] in state.data.completed
 return "finals" in state.data.completed if index==0 else AUTUMN[index-1] in state.data.completed
var selected_branch:Dictionary={}
var route_lines:=Control.new()
var branch_cards:Dictionary={}
var state
var summer_buttons:Array=[]
var chapter := 0
var selected := -1
var started := false
var complete := false
var training_done:=false
var training_started:=false
var seven_done:=false
var seven_started:=false
var summer_done:=false
var summer_started:=false
var passed:=false
var attempted:=false
var low:=false
var reveal: Tween

func _ready():
 state = preload("res://oph_new/modules/player_state.gd").for_scene(self)
 AudioManager.play_music(preload("res://OPH_audio/opening_bgm.ogg"))
 add_child(route_lines)
 move_child(route_lines,$Route.get_index())
 route_lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 route_lines.mouse_filter=Control.MOUSE_FILTER_IGNORE
 route_lines.draw.connect(draw_routes)
 training_done="training" in state.data.completed
 training_started=state.data.has("training_cursor")
 seven_done="teamwork" in state.data.completed
 seven_started=state.data.has("teamwork_cursor")
 summer_done="season" in state.data.completed
 summer_started=state.data.has("season_cursor")
 passed="assessment" in state.data.completed
 attempted=state.data.has("assessment_cursor")
 low=int(state.data.stats.health)<state.STORY_HEALTH_MIN
 complete = state.arrival_done()
 started = state.data.has("arrival_cursor")
 var profile := ConfigFile.new()
 profile.load("user://player_profile.cfg")
 var member := str(profile.get_value("player","member","Naib"))
 if member in ["Naib","Luca","Qi","Lily"]: $Partner.texture = load("res://oph_new/%s.png" % member.to_lower())
 $Contact.text = "CONTACT   /   " + member
 $Home.pressed.connect(func(): get_tree().change_scene_to_file("res://oph_new/home.tscn"))
 $Chapter5.hide()
 $Chapter4.visible=state.data.flags.get("ending_he",false)
 $Chapter4.metadata_text="EXTRA"
 for i in 6:
  var card=preload("route/ice.tscn").instantiate()
  add_child(card)
  move_child(card,$Pointer.get_index())
  card.anchor_left=.204+.155*i
  card.anchor_right=card.anchor_left+.134
  card.anchor_top=.42 if i%2==0 else .35
  card.anchor_bottom=card.anchor_top+.095
  card.pressed.connect(pick.bind(i))
  summer_buttons.append(card)
 for i in CATALOG.data.size():
  var button = get_node("Chapter%d" % i)
  if i==1: button.disabled=not passed
  if i==2: button.disabled="finals" not in state.data.completed
  if i==3: button.disabled=not state.data.flags.get("abyss_qualified",false)
  button.caption = CATALOG.data[i].title
  button.get_node("Caption").add_theme_font_size_override("font_size",14)
  button.symbol = preload("layers/book.svg") if i == 0 or (i in [1,2,3] and not button.disabled) else preload("layers/lock.svg")
  if button.disabled and i in [1,2,3]:
   button.set_meta("locked",true)
   button.disabled=false
   button.modulate.a=.72
   button.pressed.connect(locked_notice)
  else:button.pressed.connect(open_chapter.bind(i))
 for i in 4: get_node("Stage%d" % i).pressed.connect(pick.bind(i))
 $Popup/Enter.pressed.connect(request_entry)
 resized.connect(refit_stages)
 var last:int=get_tree().get_meta("story_menu_chapter",0)
 open_chapter(last if last in [1,2,3] and not get_node("Chapter%d"%last).has_meta("locked") else 0)
 show_ending()
 if state.data.get("ending","") in ["E1","E5"] and not state.data.flags.get("restart_offered",false):
  state.data.flags.restart_offered=true
  state.save_state()
  call_deferred("offer_restart")
 if state.data.has("pending_chapter_notice"): call_deferred("chapter_notice")
 var pulse := create_tween().set_loops()
 pulse.tween_property($Pointer,"modulate:a",0.5,0.65)
 pulse.tween_property($Pointer,"modulate:a",1.0,0.65)

func open_chapter(i: int):
 if has_node("Qualification"): $Qualification.free()
 if i in [1,2] and not state.run_ended() and not state.data.flags.get("abyss_qualified",false):
  var prompt:=Label.new()
  prompt.name="Qualification"
  add_child(prompt)
  prompt.anchor_left=.54
  prompt.anchor_right=.98
  prompt.anchor_top=.03
  prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
  prompt.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  prompt.text="Abyss qualification · Enter Training Room %d/3"%mini(3,state.qualifying_training())
 chapter = i
 selected_branch={}
 branch_cards.clear()
 $Route.hide()
 route_lines.queue_redraw()
 selected = -1
 $Popup.hide()
 $Pointer.hide()
 for j in CATALOG.data.size(): get_node("Chapter%d" % j).mark(i == j)
 $Title.text = str(CATALOG.data[i].title).to_upper()
 $Chapter.text = "/  CHAPTER %02d" % (i+1)
 for n in get_children():
  if n.is_in_group("summer_branch"): n.queue_free()
 for j in 4:
  get_node("Stage%d"%j).visible=i==0
  if has_node("Image%d"%j): get_node("Image%d"%j).visible=i==0
 for j in summer_buttons.size():
  var card=summer_buttons[j]
  card.visible=i in [1,2,3] and j<stages().size()
  var step:=.13 if i==2 else .155
  card.anchor_left=.204+step*j
  card.anchor_right=card.anchor_left+step-.011
 if i in [1,2,3]:
  var cleared:=0
  for j in stages().size():
   var key:String=stages()[j]
   var card=summer_buttons[j]
   var can_start:bool=stage_available(j) and not state.run_ended() and not state.story_entry_locked(key)
   card.caption=CATALOG.data[i].stages[j].title
   fit_caption(card.get_node("Caption"),card.caption)
   card.metadata_text="%d-%d  /  %s"%[i+1,j+1,"DONE" if key in state.data.completed else ("CURRENT" if can_start else "LOCKED")]
   card.symbol=preload("layers/book.svg") if can_start else preload("layers/lock.svg")
   card.mark(false)
   if key in state.data.completed: cleared+=1
  for spec in branches():
   var discovered:bool=state.data.flags.get(spec.flag,false) or (spec.flag=="again" and int(state.data.flags.get("boost_count",0))>0)
   if not discovered and not branch_ready(spec): continue
   var branch=preload("route/ice.tscn").instantiate()
   add_child(branch)
   move_child(branch,$Popup.get_index())
   branch.add_to_group("summer_branch")
   var parent_card=summer_buttons[spec.source]
   branch.anchor_left=parent_card.anchor_left-.025
   branch.anchor_right=branch.anchor_left+.15
   branch.anchor_top=parent_card.anchor_top-.14 if spec.flag=="autumn_truth" else parent_card.anchor_bottom+.09
   branch.anchor_bottom=branch.anchor_top+.082
   branch.caption=spec.title
   branch.metadata_text=spec.code+"   /   BRANCH"
   branch.symbol=preload("layers/book.svg")
   branch.pressed.connect(pick_branch.bind(spec))
   branch_cards[spec.flag]=branch
  $Count.text="%d / %d   COMPLETED"%[cleared,stages().size()]
  $Fill.visible=cleared>0
  $Fill.anchor_right=lerpf($Track.anchor_left,$Track.anchor_right,float(cleared)/stages().size())
  return
 if i>3:
  $Count.text=""
  $Fill.hide()
  if i==4: $Chapter.text="/  EXTRA"
  return
 for j in 4:
  var b = get_node("Stage%d" % j)
  b.caption = CATALOG.data[i].stages[j].title
  fit_caption(b.get_node("Caption"),b.caption)
  var available := i == 0 and (j == 0 or (j==1 and complete) or (j==2 and training_done) or (j==3 and seven_done))
  b.metadata_text = "%d-%d   /   %s" % [i+1,j+1,("DONE" if (complete if j==0 else (training_done if j==1 else (seven_done if j==2 else passed))) else "CURRENT") if available else "LOCKED"]
  if i==1 and j==0 and passed:
   available=true
   b.metadata_text="2-1   /   "+("DONE" if summer_done else "CURRENT")
  b.symbol = preload("layers/book.svg") if available else preload("layers/lock.svg")
  b.mark(false)
 $Fill.visible = i == 0 and complete
 $Count.text = "%d / 4   COMPLETED" % ((int(complete)+int(training_done)+int(seven_done)+int(passed)) if i==0 else 0)
 $Fill.anchor_right=$Fill.anchor_left+.042*(int(complete)+int(training_done)+int(seven_done)+int(passed))

 if i==1:
  $Count.text="%d / 4   COMPLETED"%int(summer_done)
  $Fill.visible=summer_done
  $Fill.anchor_right=$Fill.anchor_left+.042

func pick(i: int):
 if selected == i and selected_branch.is_empty():
  open_chapter(chapter)
  return
 selected_branch={}
 for branch in branch_cards.values(): branch.mark(false)
 selected = i
 var b = summer_buttons[i] if chapter in [1,2,3] else get_node("Stage%d" % i)
 for j in (stages().size() if chapter in [1,2,3] else 4):
  var card=summer_buttons[j] if chapter in [1,2,3] else get_node("Stage%d"%j)
  card.mark(i==j)
 var center: float = (b.anchor_left+b.anchor_right)*0.5
 $Pointer.anchor_left = center-.012
 $Pointer.anchor_right = center+.012
 $Pointer.anchor_top = b.anchor_top - (.157 if i in [0,3] else .05)
 $Pointer.anchor_bottom = $Pointer.anchor_top+.039
 $Pointer.show()
 $Popup.anchor_left = clampf(center-.1625,.192,.665)
 $Popup.anchor_right = $Popup.anchor_left+.325
 $Popup.anchor_top = b.anchor_bottom+.04
 $Popup.anchor_bottom = $Popup.anchor_top+.24
 var item = CATALOG.data[chapter].stages[i]
 $Popup/Heading.text = "%d-%d   /   %s" % [chapter+1,i+1,str(item.title).to_upper()]
 $Popup/Synopsis.add_theme_color_override("font_color",$Popup/Heading.get_theme_color("font_color"))
 $Popup/Synopsis.text = item.summary
 var playable := chapter == 0 and (i==0 or (i==1 and complete) or (i==2 and training_done) or (i==3 and seven_done))
 if chapter in [1,2,3]: playable=stage_available(i)
 var stage_key:String=stages()[i] if chapter in [1,2,3] else ["arrival","training","teamwork","assessment"][i]
 if not playable and not state.run_ended() and not state.story_entry_locked(stage_key):locked_notice()
 if state.run_ended() or state.story_entry_locked(stage_key):
  playable=false
  $Popup/Synopsis.text="This run has ended. Use Joseph’s Rewind Photo to start again." if state.run_ended() else "Replay limit reached for this stage."
 low=not state.health_allows(stage_key)
 if low and playable:
  $Popup/Synopsis.add_theme_color_override("font_color",Color("#ad182d"))
  $Popup/Synopsis.text="Health too low. Rest at the Team Base dormitory or seek treatment outside immediately."
  playable=false
 $Popup/Enter.disabled = not playable
 $Popup/Enter.caption = ("Replay" if (complete if i==0 else (training_done if i==1 else (seven_done if i==2 else passed))) else ("Continue Story" if (started if i==0 else (training_started if i==1 else (seven_started if i==2 else attempted))) else "Start")) if playable else "Locked"
 if playable and chapter in [1,2,3]: $Popup/Enter.caption="Replay" if stages()[i] in state.data.completed else ("Continue Story" if state.data.has(stages()[i]+"_cursor") else "Start")
 if chapter==1 and i==0 and state.data.get("ending","") in ["E1","E2","E5"]:
  playable=true
  $Popup/Enter.disabled=false
  $Popup/Enter.caption="New Game +"
  $Popup/Synopsis.text="Restart at Season Opening with your current bonds. No photo or replay attempt is consumed."
 $Popup/Enter.modulate.a = 1.0 if playable else 0.58
 $Popup.show()
 if reveal: reveal.kill()
 $Popup.modulate.a = 0
 $Popup.offset_top = 10
 reveal = create_tween().set_parallel(true)
 reveal.tween_property($Popup,"modulate:a",1.0,.17)
 reveal.tween_property($Popup,"offset_top",0,.17)

func fit_caption(label:Label, caption:String) -> void:
 var font:=label.get_theme_font("font")
 var pixels:=18
 var width:=label.get_parent_control().size.x*(label.anchor_right-label.anchor_left)-4
 while pixels>8 and font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x>width:
  pixels-=1
 label.add_theme_font_size_override("font_size",pixels)

func refit_stages() -> void:
 route_lines.queue_redraw()
 for card in summer_buttons: fit_caption(card.get_node("Caption"),card.caption)
 for i in 4:
  var card=get_node("Stage%d"%i)
  fit_caption(card.get_node("Caption"),card.caption)

func summer_scene(index:int) -> String:
 return "res://oph_new/modules/story/season/opening.tscn" if index==0 else "res://oph_new/modules/story/season/summer/%s.tscn"%SUMMER[index]


func draw_routes() -> void:
 if chapter>3: return
 var cards:Array=summer_buttons.slice(0,stages().size()) if chapter in [1,2,3] else [$Stage0,$Stage1,$Stage2,$Stage3]
 var points:=PackedVector2Array()
 for card in cards: points.append(card.get_rect().get_center())
 draw_connection(points)
 for spec in branches():
  if not branch_cards.has(spec.flag): continue
  var origin:Vector2=cards[spec.source].get_rect().get_center()
  var tip:Vector2=branch_cards[spec.flag].get_rect().get_center()
  draw_connection(PackedVector2Array([origin,Vector2(origin.x,tip.y-16),tip]))

func draw_connection(points:PackedVector2Array) -> void:
 route_lines.draw_polyline(points,Color("#28689c"),6,true)
 route_lines.draw_polyline(points,Color("#8be8ff"),2.5,true)

func branch_ready(spec:Dictionary) -> bool:
 var key:String=stages()[spec.stage]
 if state.run_ended() or state.story_entry_locked(key): return false
 if key in state.data.completed or stages()[spec.stage-1] not in state.data.completed: return false
 var cursor:String=state.data.get(key+"_cursor","start")
 if chapter==3: return false
 if chapter==2:
  match spec.flag:
   "autumn_again": return cursor=="again"
   "autumn_truth": return cursor.begins_with("truth") or (cursor=="start" and (state.data.flags.get("fixed_match",false) or state.data.flags.get("leaked_tactics",false)))
   "autumn_pain": return cursor=="pain" or cursor.begins_with("rest") or cursor.begins_with("injury")
   "autumn_win","autumn_loss": return bool(state.data.flags.get(spec.flag,false))
 match spec.flag:
  "again": return cursor=="again" or (cursor=="start" and int(state.data.flags.get("boost_count",0))>0)
  "wrist": return cursor in ["wrist","doctor","hide"] or (cursor=="start" and int(state.data.stats.health)<50)
  "summer_win","summer_loss": return bool(state.data.flags.get(spec.flag,false))
 return false

func pick_branch(spec:Dictionary) -> void:
 if selected_branch==spec:
  open_chapter(chapter)
  return
 selected=-1
 selected_branch=spec
 for card in summer_buttons: card.mark(false)
 for flag in branch_cards: branch_cards[flag].mark(flag==spec.flag)
 var branch:Control=branch_cards[spec.flag]
 $Pointer.hide()
 $Popup.anchor_left=clampf(branch.anchor_left-.08,.192,.64)
 $Popup.anchor_right=$Popup.anchor_left+.34
 $Popup.anchor_top=.67
 $Popup.anchor_bottom=.91
 $Popup/Heading.text=spec.code+"   /   "+spec.title.to_upper()
 $Popup/Synopsis.add_theme_color_override("font_color",$Popup/Heading.get_theme_color("font_color"))
 $Popup/Synopsis.text=spec.summary
 if branch_ready(spec) and not state.health_allows(stages()[spec.stage]):
  $Popup/Synopsis.text="Health too low. Rest in the dormitory or seek treatment."
  $Popup/Synopsis.add_theme_color_override("font_color",Color("#ad182d"))
 var enterable:bool=branch_ready(spec) and state.health_allows(stages()[spec.stage])
 $Popup/Enter.disabled=not enterable
 $Popup/Enter.caption="Enter branch" if enterable else "Story preview"
 $Popup/Enter.modulate.a=1.0 if enterable else .6
 $Popup.show()

func request_entry() -> void:
 if $Popup/Enter.disabled: return
 if chapter==1 and selected==0 and state.data.get("ending","") in ["E1","E2","E5"]:
  offer_restart()
  return
 if state.run_ended(): return
 var index:=selected
 if not selected_branch.is_empty():
  if not branch_ready(selected_branch): return
  index=int(selected_branch.stage)
 if index<0: return
 var key:String=stages()[index] if chapter in [1,2,3] else ["arrival","training","teamwork","assessment"][index]
 if state.story_entry_locked(key) or not state.health_allows(key): return
 var destination:="res://oph_new/modules/story/abyss/%s.tscn"%key if chapter==3 else "res://oph_new/modules/story/autumn/%s.tscn"%key if chapter==2 else summer_scene(index) if chapter==1 else "res://oph_new/modules/story/%s.tscn"%["dialogue","training/day1","training/day7","assessment/assessment"][index]
 var enter:=func(): get_tree().change_scene_to_file.call_deferred(destination)
 if key not in state.data.completed and not (key=="arrival" and state.arrival_done()):
  enter.call()
  return
 var sheet:=preload("../daylight/page.gd").new()
 add_child(sheet)
 sheet.add_child(sheet.canvas)
 var popup:=sheet.dialog_box("Replay this stage?", "Start again from this stage? Later story stages and branches you have unlocked will be locked again.", "Replay",enter)
 popup.popup_hide.connect(sheet.queue_free)

func show_ending() -> void:
 var caption:String=state.ending_caption()
 if caption.is_empty(): return
 var banner:=VBoxContainer.new()
 add_child(banner)
 move_child(banner,$Popup.get_index())
 banner.mouse_filter=Control.MOUSE_FILTER_IGNORE
 banner.anchor_left=.20
 banner.anchor_right=.99
 banner.anchor_top=.74
 var title:=Label.new()
 banner.add_child(title)
 title.text=caption
 title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 var ending:String=state.data.ending
 var tint:=Color("#ff6767") if state.barred_from_team() else (Color.WHITE if ending=="E5" else Color("#ffd274"))
 title.add_theme_color_override("font_color",tint)
 title.add_theme_font_size_override("font_size",32 if ending=="E5" else 25)
 title.add_theme_constant_override("outline_size",5)
 var hint:=Label.new()
 banner.add_child(hint)
 hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 hint.add_theme_constant_override("outline_size",4)
 if state.barred_from_team():
  hint.text="If only you had another chance… Joseph's Rewind Photo in the base shop can take you back to the beginning."
 elif ending in ["E1","E2","E5"]:
  hint.text="Select 2-1 · Season Opening to start a free New Game + with your bonds intact."

func chapter_notice() -> void:
 var number:int=state.data.pending_chapter_notice
 var page:=preload("../daylight/page.gd").new()
 add_child(page)
 page.add_child(page.canvas)
 var popup:=page.dialog_box("Chapter unlocked","Congratulations! You unlocked Chapter %d · %s."%[number,CATALOG.data[number-1].title],"Continue",func():
  state.data.erase("pending_chapter_notice")
  if not state.save_state(): state.data.pending_chapter_notice=number
 ,false)
 popup.popup_hide.connect(page.queue_free)

func offer_restart():
 var new_game_dialog:=preload("../daylight/page.gd").new()
 add_child(new_game_dialog)
 new_game_dialog.add_child(new_game_dialog.canvas)
 var popup:=new_game_dialog.dialog_box("New Game +","Return to the start of Season Opening and keep all four bonds? Later progress will reset.","Restart",func():
  if state.second_season(): get_tree().change_scene_to_file.call_deferred(summer_scene(0)))
 popup.popup_hide.connect(new_game_dialog.queue_free)

var toast:Panel
func locked_notice():
 if is_instance_valid(toast):toast.free()
 toast=Panel.new()
 add_child(toast)
 toast.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var glass:=StyleBoxFlat.new()
 glass.bg_color=Color("#def4fff2")
 glass.border_color=Color("#7de6ff")
 glass.set_border_width_all(2)
 glass.set_corner_radius_all(12)
 glass.shadow_size=8
 glass.shadow_color=Color("#24477b77")
 toast.add_theme_stylebox_override("panel",glass)
 toast.size=Vector2(minf(size.x*.74,560),94)
 var gradient:=Gradient.new()
 gradient.colors=PackedColorArray([Color("#8dd8ff55"),Color("#ffffffaa")])
 var tex:=GradientTexture2D.new()
 tex.gradient=gradient
 var sheen:=TextureRect.new()
 sheen.texture=tex
 sheen.mouse_filter=Control.MOUSE_FILTER_IGNORE
 toast.add_child(sheen)
 sheen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT,Control.PRESET_MODE_MINSIZE,4)
 var caption:=Label.new()
 toast.add_child(caption)
 caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT,Control.PRESET_MODE_MINSIZE,12)
 caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 caption.add_theme_color_override("font_color",Color("#183c71"))
 caption.text="The IVL season hasn’t started yet. Keep training and build your skills."
 var center:Vector2=(size-toast.size)*.5
 toast.position=center if preload("../settings/preferences.gd").reduced_motion(self) else center+Vector2(0,size.y*.17)
 toast.modulate.a=0
 var t:=toast.create_tween()
 t.tween_property(toast,"modulate:a",1.,.28)
 t.parallel().tween_property(toast,"position",center,.55).set_trans(Tween.TRANS_SINE)
 t.tween_interval(2.5)
 t.tween_property(toast,"modulate:a",0.,.25)
 t.tween_callback(toast.queue_free)
