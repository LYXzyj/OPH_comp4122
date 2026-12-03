extends Control

const COPY = preload("rooms.json")
const ROOM_NAMES := ["Cafeteria","Dormitories","Shop","Lounge","Main Hall","Training Room"]
const HOTSPOTS := ["Kitchen","Dorm","Shop","Lounge","Hall","Training"]
const PINS := [Vector2(657,225),Vector2(1295,222),Vector2(221,478),Vector2(593,546),Vector2(1132,620),Vector2(1560,557)]
const MEMBERS := ["Luca","Qi","Naib","Lily"]
var residents := {}
var hovered := -1
var animation: Tween

func _ready():
 resized.connect(_fit)
 _fit()
 var progress=preload("../player_state.gd").for_scene(self)
 if progress.data.flags.get("free_chat",false):
  for member in MEMBERS: add_chat(member)
 var slots := range(ROOM_NAMES.size())
 slots.shuffle()
 for i in MEMBERS.size():
  var location: int = slots[i]
  residents[location] = MEMBERS[i]
  $Board.get_node(MEMBERS[i]).position = PINS[location]
 var profile := ConfigFile.new()
 profile.load("user://player_profile.cfg")
 $Board/Contact.text = "TEAM CONTACT   /   " + str(profile.get_value("player","member","Naib"))
 for i in HOTSPOTS.size():
  var area = $Board.get_node(HOTSPOTS[i])
  if progress.barred_from_team() and HOTSPOTS[i] in ["Hall","Dorm","Kitchen","Training"]:
   area.disabled=true
   area.tooltip_text="Locked for this ending."
   continue
  area.mouse_entered.connect(_show.bind(i))
  area.mouse_exited.connect(_leave.bind(i))
  area.focus_entered.connect(_show.bind(i))
  area.focus_exited.connect(_leave.bind(i))
  if HOTSPOTS[i] in ["Dorm","Kitchen"]: area.pressed.connect(visit.bind(HOTSPOTS[i]))
  elif HOTSPOTS[i]=="Shop": area.pressed.connect(func(): get_tree().change_scene_to_file.call_deferred("res://oph_new/modules/base/shop.tscn"))
  elif HOTSPOTS[i]=="Hall": area.pressed.connect(_open_dossiers)
  elif HOTSPOTS[i]=="Training" and progress.data.has("training_plan"): area.pressed.connect(func(): get_tree().change_scene_to_file("res://oph_new/modules/story/season/practice.tscn"))
  else: area.pressed.connect(_show.bind(i))
 $Board/Back.pressed.connect(func(): get_tree().change_scene_to_file("res://oph_new/home.tscn"))

func _open_dossiers():
 get_tree().set_meta("member_return",scene_file_path)
 get_tree().change_scene_to_file("res://oph_new/modules/members/members.tscn")

func _fit():
 var factor := minf(size.x/2048.0,size.y/1152.0)
 $Board.scale = Vector2.ONE * factor
 $Board.position = (size - Vector2(2048,1152)*factor)*0.5

func _show(i: int):
 hovered = i
 var area: Control = $Board.get_node(HOTSPOTS[i])
 var hint: Control = $Board/Hint
 var title: String = ROOM_NAMES[i]
 $Board/Hint/Room.text = title
 $Board/Hint/Body.text = str(COPY.data.get(title,"123"))
 $Board/Destination.text = title
 $Board/Residents.text = str(residents.get(i,"No teammates here"))
 hint.position = Vector2(clampf(area.position.x,12,2048-hint.size.x-12),maxf(8,area.position.y-hint.size.y-8))
 hint.show()
 if animation: animation.kill()
 hint.modulate.a = 0.25
 animation = create_tween()
 animation.tween_property(hint,"modulate:a",1.0,0.14)

func _leave(i: int):
 if hovered != i: return
 hovered = -1
 $Board/Hint.hide()
 $Board/Destination.text = "TEAM BASE"
 $Board/Residents.text = "Choose a destination."

func _process(_delta: float) -> void:
 var seconds := Time.get_ticks_msec() * 0.001
 for i in MEMBERS.size():
  var pin = $Board.get_node(MEMBERS[i])
  var wave := (1.0 + sin(seconds * 2.0 + i * 1.57)) * 0.5
  pin.get_node("Face").position.y = -8.0 * wave
  pin.get_node("Tip").position.y = -8.0 * wave
  pin.get_node("Name").position.y = 105.0 - 8.0 * wave
  pin.get_node("GroundGlow").modulate.a = 0.92 - 0.32 * wave

const CHAT_LINES = {"Naib":"Practice is over. Sit down. There's enough in this bag for two.","Luca":"I rewrote the last jump. Want to try it before the others get here?","Qi":"I saved you some dinner. You can tell me how practice went while it warms up.","Lily":"I'm going live in five. Stay for a match? You can pick my first character."}

func add_chat(member:String):
 var pin:Control=$Board.get_node(member)
 var talk:=Button.new()
 talk.name="Talk"
 talk.flat=true
 talk.tooltip_text="Talk to "+member
 talk.accessibility_name=talk.tooltip_text
 talk.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
 pin.add_child(talk)
 talk.size=Vector2(128,130)
 talk.pressed.connect(func():
  get_tree().set_meta("chat_member",member)
  get_tree().change_scene_to_file("res://oph_new/modules/story/dialogue.tscn")
 )

func visit(room:String):
 get_tree().set_meta("base_visit",room)
 get_tree().change_scene_to_file.call_deferred("res://oph_new/modules/story/dialogue.tscn")
