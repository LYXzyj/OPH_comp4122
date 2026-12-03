extends PopupPanel
## Feed resolved speaker/text pairs from any chapter. Reading never advances its cursor.
var transcript := RichTextLabel.new()
var scroll := ScrollContainer.new()

func _ready() -> void:
	exclusive = true
	var skin := StyleBoxFlat.new()
	skin.bg_color = Color("#f0fbfffa")
	skin.border_color = Color("#50c9ed")
	skin.set_border_width_all(2)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]: skin.set_content_margin(side,18)
	add_theme_stylebox_override("panel",skin)
	var box := VBoxContainer.new()
	add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	var heading := Label.new()
	heading.text = "DIALOGUE HISTORY"
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_theme_color_override("font_color",Color("#142e48"))
	header.add_child(heading)
	var close := Button.new()
	close.text = "Close   ×"
	var close_skin:=StyleBoxFlat.new()
	close_skin.bg_color=Color("#bce6fa")
	close_skin.set_corner_radius_all(4)
	for side in [SIDE_LEFT,SIDE_RIGHT]: close_skin.set_content_margin(side,10)
	for style_key in ["normal","hover","pressed","focus"]: close.add_theme_stylebox_override(style_key,close_skin)
	for style_key in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]: close.add_theme_color_override(style_key,Color("#142e48"))
	close.pressed.connect(hide)
	header.add_child(close)
	box.add_child(HSeparator.new())
	box.add_child(scroll)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(transcript)
	transcript.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	transcript.add_theme_color_override("default_color",Color("#142e48"))
	transcript.fit_content = true
	transcript.scroll_active = false

func display(entries: Array) -> void:
	transcript.clear()
	for item in entries:
		transcript.push_color(Color("#09658b"))
		transcript.add_text(str(item.speaker)+"\n")
		transcript.pop()
		transcript.push_color(Color("#142e48"))
		transcript.add_text(str(item.text)+"\n\n")
		transcript.pop()
	popup_centered_ratio(.82)
	transcript.modulate.a=0
	create_tween().tween_property(transcript,"modulate:a",1.,.2)
	await get_tree().process_frame
	if visible: scroll.set_deferred("scroll_vertical",int(scroll.get_v_scroll_bar().max_value))
