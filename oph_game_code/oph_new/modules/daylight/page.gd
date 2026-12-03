extends Control

const INK := Color("#153572")
const CYAN := Color("#20e6ff")
const ART := "res://oph_new/modules/daylight/art/"
var canvas := Control.new()
var title_font := FontVariation.new()

func prepare(background: String, heading: String) -> void:
	var family := SystemFont.new()
	family.font_names = PackedStringArray(["Arial", "Segoe UI"])
	family.font_weight = 650
	family.font_italic = true
	title_font.base_font = family
	title_font.spacing_glyph = 0
	var backdrop := TextureRect.new()
	add_child(backdrop)
	backdrop.texture = load(background)
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.mouse_filter = MOUSE_FILTER_IGNORE
	backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(canvas)
	canvas.size = Vector2(1280,720)
	resized.connect(fit_layout)
	fit_layout()
	var is_map := heading == "EXPLORE"
	var nav := asset("explore_nav" if is_map else "profile_nav",Rect2(0,0,1280,73) if is_map else Rect2(8,7,558,42))
	nav.z_index = 3
	var back := hit(Rect2(5,3,213,54) if is_map else Rect2(10,6,125,43),"Back")
	back.z_index = 4
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://oph_new/home.tscn"))

func fit_layout() -> void:
	var factor := minf(size.x/1280.,size.y/720.)
	canvas.scale = Vector2.ONE*factor
	canvas.position = (size-canvas.size*factor)*.5

func place(node: Control, rect: Rect2) -> void:
	canvas.add_child(node)
	node.position = rect.position
	node.size = rect.size

func plate(rect: Rect2, mode:=0) -> ColorRect:
	var p := ColorRect.new()
	var mat := ShaderMaterial.new()
	mat.shader = preload("prism.gdshader")
	mat.set_shader_parameter("extent",rect.size)
	mat.set_shader_parameter("treatment",mode)
	p.material = mat
	p.mouse_filter = MOUSE_FILTER_IGNORE
	place(p,rect)
	return p

func picture(tex: Texture2D, rect: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = MOUSE_FILTER_IGNORE
	place(t,rect)
	return t

func asset(id: String,rect: Rect2, ink:=false) -> TextureRect:
	var t := picture(load(ART+id+".png"),rect)
	if ink:
		var mat := ShaderMaterial.new()
		mat.shader = preload("ink.gdshader")
		t.material = mat
	return t

func label_at(value: String,rect: Rect2,pixels: int,italic:=true) -> Label:
	var l := Label.new()
	l.text = value
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = MOUSE_FILTER_IGNORE
	l.add_theme_color_override("font_color",INK)
	l.add_theme_font_size_override("font_size",pixels)
	if italic: l.add_theme_font_override("font",title_font)
	place(l,rect)
	return l

func hit(rect: Rect2, caption: String) -> Button:
	var b := Button.new()
	b.flat = true
	for key in ["normal","hover","pressed","disabled"]:
		b.add_theme_stylebox_override(key,StyleBoxEmpty.new())
	b.accessibility_name = caption
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	place(b,rect)
	return b

func dialog_box(title: String, body: String, action: String, accepted: Callable, cancellable:=true) -> PopupPanel:
	var pop := PopupPanel.new()
	pop.exclusive = true
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#e3f5ff")
	style.border_color = Color("#53d9ff")
	style.set_border_width_all(3)
	style.set_corner_radius_all(8)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]: style.set_content_margin(side,20)
	pop.add_theme_stylebox_override("panel",preload("ice.gd").skin(false,22))
	add_child(pop)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",14)
	pop.add_child(box)
	var h := Label.new()
	h.text=title.to_upper()
	h.add_theme_font_override("font",title_font)
	h.add_theme_color_override("font_color",INK)
	h.add_theme_font_size_override("font_size",25)
	box.add_child(h)
	var line := ColorRect.new()
	line.color=CYAN
	line.custom_minimum_size.y=2
	box.add_child(line)
	var msg := Label.new()
	msg.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	msg.text=body
	msg.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	msg.custom_minimum_size.x=380
	msg.add_theme_color_override("font_color",INK)
	box.add_child(msg)
	var row := HBoxContainer.new()
	row.alignment=BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	var captions := ["CANCEL",action] if cancellable else [action]
	for caption in captions:
		var b := Button.new()
		b.custom_minimum_size=Vector2(120,39)
		b.text=caption
		b.add_theme_font_override("font",title_font)
		for key in ["font_color","font_pressed_color","font_focus_color","font_hover_color"]: b.add_theme_color_override(key,INK)
		for key in ["normal","hover","pressed"]:
			var s := style.duplicate() as StyleBoxFlat
			s.bg_color=Color("#72edff") if caption==action or key=="hover" else Color("#f7fdff")
			s.set_border_width_all(1)
			for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]: s.set_content_margin(side,5)
			b.add_theme_stylebox_override(key,preload("ice.gd").skin(caption==action,8))
			if caption==action:b.add_theme_color_override("font_color",Color.WHITE)
		row.add_child(b)
		if cancellable and caption==action: b.pressed.connect(accepted)
		b.pressed.connect(pop.hide)
	if not cancellable:
		pop.popup_hide.connect(accepted,CONNECT_ONE_SHOT)
	pop.popup_hide.connect(pop.queue_free)
	preload("ice.gd").dim(self,pop)
	pop.popup_centered()
	return pop
