extends "res://oph_new/modules/daylight/page.gd"
const DISTRICTS := ["Academy District","Team District"]
const PLACES := [
	[["Demori Academy",0.28,0.58,"Visit the grounds of Demori Academy."],["Amusement Park",0.64,0.72,"Visit the amusement park by the river."],["City Arena",0.83,0.21,"Visit the city's esports stage."],["Hospital",0.40,0.20,"Visit the outpatient clinic. Treatment does not use an exploration visit."]],
	[["BLK Team Base",0.23,0.26,"Visit BLK's team headquarters."],["SRE Team Base",0.75,0.22,"Visit SRE's team headquarters."],["Glory Team Base",0.27,0.65,"Visit Glory's team headquarters."],["Wolves Team Base",0.79,0.63,"Visit Wolves' team headquarters."]]
]

const MAP := Rect2(0,65,948,655)
@onready var progress=preload("../player_state.gd").for_scene(self)
const TeamVisit=preload("team_visit.gd")
var entering:=false
var locations:Dictionary={}
var portraits:Array=[]
var district := 0
var selected := [0,0]
var markers: Array[Button] = []
var skins: Array[ColorRect] = []
var artwork: TextureRect
var thumbnail: TextureRect
var heading: Label
var description: Label
var district_label: Label
var waypoint:=preload("waypoint.gd").new()
var animation: Tween

func _ready() -> void:
	locations=TeamVisit.placements(progress.data)
	prepare("res://oph_new/modules/explore/art/district0.webp","EXPLORE")
	artwork=picture(null,MAP)
	artwork.stretch_mode=TextureRect.STRETCH_SCALE
	waypoint.mouse_filter=MOUSE_FILTER_IGNORE
	place(waypoint,Rect2(0,0,200,64))
	plate(Rect2(925,73,353,627))
	plate(Rect2(938,101,330,236),1)
	thumbnail=picture(null,Rect2(944,108,318,221))
	thumbnail.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	heading=label_at("",Rect2(944,343,311,66),29)
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	plate(Rect2(951,412,293,4),2)
	description=label_at("",Rect2(950,433,304,85),21)
	description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	asset("visit",Rect2(944,538,319,68))
	var visit:=hit(Rect2(944,538,319,68),"View location")
	var st=progress
	if int(st.data.stats.health)<30 or get_tree().has_meta("hospital_return"):
		selected[0]=3
		if get_tree().has_meta("hospital_return"):get_tree().remove_meta("hospital_return")
	elif preload("../settings/alerts.gd").opportunities(st)==0:
		dialog_box.call_deferred("Naib","Time to focus on training. You can still visit the hospital.","OK",func():pass,false)
	visit.pressed.connect(show_detail)
	district_label=label_at("",Rect2(953,642,290,24),14)
	district_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	district_label.modulate.a=.72
	render_map()
	for direction in [-1,1]: edge_arrow(direction)

func edge_arrow(direction:int)->void:
	var b:=hit(Rect2(0 if direction<0 else 1234,245,46,190),"Previous map" if direction<0 else "Next map")
	b.z_index=6
	b.text="❮" if direction<0 else "❯"
	b.add_theme_font_size_override("font_size",36)
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]: b.add_theme_color_override(key,Color.WHITE)
	b.add_theme_color_override("font_outline_color",Color("#139dcf"))
	b.add_theme_constant_override("outline_size",6)
	b.modulate.a=0
	b.mouse_entered.connect(pulse.bind(b))
	b.mouse_exited.connect(hide_arrow.bind(b))
	b.focus_entered.connect(pulse.bind(b))
	b.focus_exited.connect(hide_arrow.bind(b))
	b.pressed.connect(turn.bind(direction))

func pulse(b:Button)->void:
	hide_arrow(b)
	b.modulate.a=1
	var t:=create_tween().set_loops()
	b.set_meta("pulse",t)
	t.tween_property(b,"modulate:a",.45,.52).set_trans(Tween.TRANS_SINE)
	t.tween_property(b,"modulate:a",1.,.52).set_trans(Tween.TRANS_SINE)
func hide_arrow(b:Button)->void:
	if b.has_meta("pulse"): (b.get_meta("pulse") as Tween).kill()
	b.modulate.a=0

func turn(step:int)->void:
	district=posmod(district+step,DISTRICTS.size())
	render_map()
	if animation: animation.kill()
	artwork.modulate.a=.65
	animation=create_tween()
	animation.tween_property(artwork,"modulate:a",1.,.22)

func render_map()->void:
	for badge in portraits:badge.hide(); badge.queue_free()
	portraits.clear()
	for b in markers: b.hide(); b.queue_free()
	for skin in skins: skin.hide(); skin.queue_free()
	markers.clear()
	skins.clear()
	artwork.texture=load("res://oph_new/modules/explore/art/district%d.webp" % district)
	district_label.text="%s   ·   %d visits left" % [DISTRICTS[district],preload("../settings/alerts.gd").opportunities(progress)]
	for i in PLACES[district].size():
		var p:Array=PLACES[district][i]
		var pos:=MAP.position+MAP.size*Vector2(p[1],p[2])
		var rect:=Rect2(pos-Vector2(86,49),Vector2(172,36))
		var skin:=plate(rect,1)
		var b:=hit(rect,p[0])
		b.text=p[0]
		b.add_theme_font_override("font",title_font)
		b.add_theme_font_size_override("font_size",19)
		for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]: b.add_theme_color_override(key,INK)
		b.pressed.connect(pick.bind(i))
		b.mouse_entered.connect(func(): skin.material.set_shader_parameter("energy",1.))
		b.mouse_exited.connect(func(): skin.material.set_shader_parameter("energy",0.))
		markers.append(b)
		skins.append(skin)
		if locations.has(p[0]):
			var guests:Array=locations[p[0]]
			for j in guests.size():
				var guest:String=guests[j]
				var frame:=Panel.new()
				var edge:=StyleBoxFlat.new()
				edge.bg_color=Color("#1c477a")
				edge.border_color=CYAN
				edge.set_border_width_all(2)
				edge.set_corner_radius_all(12)
				frame.add_theme_stylebox_override("panel",edge)
				frame.mouse_filter=MOUSE_FILTER_IGNORE
				place(frame,Rect2(pos+Vector2((j-(guests.size()-1)*.5)*61-21,18),Vector2(43,43)))
				portraits.append(frame)
				var face:=TextureRect.new()
				frame.add_child(face)
				var head:=AtlasTexture.new()
				head.atlas=load(TeamVisit.IMAGES+guest+".webp")
				head.region=Rect2(38,3,116,116)
				face.texture=head
				face.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
				face.mouse_filter=MOUSE_FILTER_IGNORE
				face.position=Vector2(3,3)
				face.size=Vector2(37,37)
				var nameplate:=Label.new()
				nameplate.text=guest
				nameplate.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
				nameplate.mouse_filter=MOUSE_FILTER_IGNORE
				nameplate.add_theme_font_size_override("font_size",14)
				nameplate.add_theme_constant_override("outline_size",4)
				frame.add_child(nameplate)
				nameplate.position=Vector2(-13,41)
				nameplate.size=Vector2(69,23)
				if not preload("../settings/preferences.gd").reduced_motion(self):
					var float_tween:=frame.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
					float_tween.tween_property(frame,"position:y",frame.position.y-3,1.1)
					float_tween.tween_property(frame,"position:y",frame.position.y,1.1)
	pick(selected[district])

func pick(i:int)->void:
	selected[district]=i
	var p:Array=PLACES[district][i]
	heading.text=str(p[0]).to_upper()
	description.text=p[3]
	waypoint.position=MAP.position+MAP.size*Vector2(p[1],p[2])-Vector2(100,8)
	var tex:=AtlasTexture.new()
	tex.atlas=artwork.texture
	var extent:=tex.atlas.get_size()
	var crop:=extent*Vector2(.34,.42)
	tex.region=Rect2((extent*Vector2(p[1],p[2])-crop*.5).clamp(Vector2.ZERO,extent-crop),crop)
	thumbnail.texture=tex
	if district==0 and TeamVisit.BACKGROUNDS.has(p[0]):thumbnail.texture=load(TeamVisit.IMAGES+TeamVisit.BACKGROUNDS[p[0]]+".webp")
	for j in skins.size(): skins[j].material.set_shader_parameter("treatment",2 if j==i else 1)
func show_detail()->void:
	if district==0 and PLACES[0][selected[0]][0]=="Hospital":
		clinic()
		return
	var alerts=preload("../settings/alerts.gd")
	if district==1 and selected[1]>=2:
		dialog_box("Luca","Let's skip this one. The first OPH lineup had a rough history with these teams.","BACK",func():pass,false)
		return
	if alerts.opportunities(progress)<=0:
		dialog_box("Naib","Time to focus on training.","BACK",func():pass,false)
		return
	var place_name:String=PLACES[district][selected[district]][0]
	if not locations.has(place_name):
		dialog_box(place_name,description.text+" No location story is available yet.","BACK",func():pass,false)
		return
	dialog_box(place_name,"Enter this location story? This uses one exploration visit.","ENTER",enter_location.bind(place_name))

func enter_location(place_name:String):
	var alerts=preload("../settings/alerts.gd")
	if entering or not locations.has(place_name) or alerts.opportunities(progress)<=0:return
	var guests:Array=locations[place_name]
	if guests.is_empty():return
	entering=true
	var previous:Dictionary=progress.data.duplicate(true)
	if not progress.data.has("explore_visits"):progress.data.explore_visits={}
	var period=alerts.visit_period(progress)
	progress.data.explore_visits[period]=int(progress.data.explore_visits.get(period,0))+1
	if place_name=="City Arena":progress.data.flags.arena_visit=true
	if place_name=="SRE Team Base":progress.data.flags.sre_visit=true
	if not progress.save_state():
		entering=false
		progress.data=previous
		dialog_box.call_deferred("Save failed","Please try again.","BACK",func():pass,false)
		return
	var shade:=ColorRect.new()
	shade.color=Color.BLACK
	shade.modulate.a=0
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	await create_tween().tween_property(shade,"modulate:a",1.,.4).finished
	var visit:=TeamVisit.new()
	add_child(visit)
	visit.closed.connect(func():
		render_map()
		var reveal:=create_tween()
		reveal.tween_property(shade,"modulate:a",0.,.4)
		reveal.tween_callback(shade.queue_free)
		reveal.tween_callback(func():entering=false))
	var cast:Array=[]
	if TeamVisit.ROSTERS.has(place_name):cast=TeamVisit.roster(place_name,progress.data)
	if progress.data.flags.get("abyss_qualified",false) or progress.data.get("ending","")!="":cast=guests
	visit.setup(place_name,guests,str(progress.data.id),cast)

func clinic():
	get_tree().change_scene_to_file.call_deferred("res://oph_new/modules/explore/hospital.tscn")
