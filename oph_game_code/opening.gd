extends Control

var video := VideoStreamPlayer.new()
var phone := TextureRect.new()
var notify_btn := Button.new()
var invitation := Label.new()
var next_button := Button.new()
var cheer := AudioStreamPlayer.new()

func _ready() -> void:
	video.stream = load("res://oph_new/opening_new.ogv")
	video.expand = true
	video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(video)
	video.finished.connect(_show_phone)

	phone.texture = load("res://assets/opening_phone.png")
	phone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	phone.stretch_mode = TextureRect.STRETCH_SCALE
	phone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	phone.hide()
	add_child(phone)

	notify_btn.text = "OPH  ·  You have a new message  ›"
	notify_btn.add_theme_font_size_override("font_size", 18)
	notify_btn.pressed.connect(_open_message)
	notify_btn.hide()
	add_child(notify_btn)

	invitation.text = "Dear OPH Youth Academy Player,\n\nYour outstanding performance during your time in the academy has impressed us. We are delighted to invite you to join OPH as an official player and compete with us in the Identity V league, a 1v4 asymmetrical competitive game.\n\nWe believe that together we can grow stronger and achieve new heights.\n\nOPH Team"
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Times New Roman"])
	invitation.add_theme_font_override("font", serif)
	invitation.add_theme_color_override("font_color", Color("#173d68"))
	invitation.add_theme_font_size_override("font_size", 14)
	invitation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	invitation.mouse_filter = Control.MOUSE_FILTER_IGNORE
	invitation.hide()
	add_child(invitation)

	next_button.text = "Accept"
	next_button.pressed.connect(_continue_story)
	next_button.hide()
	add_child(next_button)

	cheer.bus = "Voice"
	cheer.stream = load("res://OPH_audio/cheer.mp3")
	cheer.volume_db = -6.0
	add_child(cheer)
	resized.connect(_layout)
	_layout()
	video.play()
	AudioManager.play_music(load("res://OPH_audio/opening_bgm.ogg"))
	cheer.play()

func _layout() -> void:
	var video_size := Vector2(1440, 1080)
	var video_scale := minf(size.x / video_size.x, size.y / video_size.y)
	video.size = video_size * video_scale
	video.position = (size - video.size) / 2.0

	var image_size := Vector2(1143, 636)
	var image_scale := minf(size.x / image_size.x, size.y / image_size.y)
	var displayed := image_size * image_scale
	var origin := (size - displayed) / 2.0
	phone.position = origin
	phone.size = displayed
	notify_btn.position = origin + displayed * Vector2(0.372, 0.19)
	notify_btn.size = displayed * Vector2(0.255, 0.09)
	invitation.position = origin + displayed * Vector2(0.38, 0.22)
	invitation.size = displayed * Vector2(0.24, 0.40)
	next_button.position = origin + displayed * Vector2(0.43, 0.72)
	next_button.size = displayed * Vector2(0.14, 0.07)

func _show_phone() -> void:
	phone.show()
	notify_btn.modulate.a = 0.0
	notify_btn.show()
	create_tween().tween_property(notify_btn, "modulate:a", 1.0, 1.0)

func _open_message() -> void:
	AudioManager.play_click()
	notify_btn.hide()
	invitation.modulate.a = 0.0
	invitation.show()
	next_button.show()
	create_tween().tween_property(invitation, "modulate:a", 1.0, 0.8)

func _continue_story() -> void:
	AudioManager.play_click()
	get_tree().change_scene_to_file("res://oph_new/setup.tscn")
