extends Node
const FILE = "user://oph_settings.cfg"
const DEFAULT = {"Master":100,"Music":100,"Effects":100,"Voice":100,"mute":false,"fullscreen":false,"resolution":0,"scale":100,"vsync":true,"motion":false,"speed":1,"auto":false,"delay":3,"read_only":true,"pause_choice":true,"wall":-1}
const SIZES = [Vector2i(1152,648),Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080)]
var values := DEFAULT.duplicate()
var read_lines:Dictionary={}
var focused:=true
func _ready():
	var cfg:=ConfigFile.new()
	if cfg.load(FILE)==OK:
		values.merge(cfg.get_value("settings","values",{}),true)
		read_lines=cfg.get_value("dialogue","read",{})
	for bus in ["Music","Effects","Voice"]:
		if AudioServer.get_bus_index(bus)<0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count-1,bus)
	apply_audio()
	if cfg.has_section("settings"): apply_display()
func save()->bool:
	var cfg:=ConfigFile.new()
	cfg.set_value("settings","values",values)
	cfg.set_value("dialogue","read",read_lines)
	return cfg.save(FILE)==OK
func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		focused=what==NOTIFICATION_APPLICATION_FOCUS_IN
		if is_node_ready():apply_audio()
func apply_audio():
	for bus in ["Master","Music","Effects","Voice"]:
		var index:=AudioServer.get_bus_index(bus)
		var level:=float(values[bus])/100.0
		AudioServer.set_bus_volume_db(index,linear_to_db(maxf(.0001,level)))
		AudioServer.set_bus_mute(index,level==0 or (bus=="Master" and values.mute and not focused))
func apply_display():
	var win:=get_window()
	win.mode=Window.MODE_FULLSCREEN if values.fullscreen else Window.MODE_WINDOWED
	if not values.fullscreen:win.size=SIZES[values.resolution]
	win.content_scale_factor=float(values.scale)/100.0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values.vsync else DisplayServer.VSYNC_DISABLED)

static func reduced_motion(host:Node)->bool:
	var settings=host.get_node_or_null("/root/Preferences")
	return bool(settings.values.motion) if settings else bool(DEFAULT.motion)
