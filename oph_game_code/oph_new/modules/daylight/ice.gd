extends RefCounted
static func skin(active:=false,margin:=12)->StyleBoxTexture:
	var s:=StyleBoxTexture.new()
	s.texture=preload("active.svg") if active else preload("ice.svg")
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		s.set_texture_margin(side,14)
		s.set_content_margin(side,margin)
	return s

static func dim(owner:Control,window:Window):
	var scrim:=ColorRect.new()
	owner.add_child(scrim)
	scrim.color=Color("#10264a77")
	scrim.z_index=100
	scrim.mouse_filter=Control.MOUSE_FILTER_IGNORE
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	window.visibility_changed.connect(func():
		if not window.visible and is_instance_valid(scrim):scrim.queue_free())
