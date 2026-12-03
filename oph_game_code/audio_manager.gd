extends Node

var click_player: AudioStreamPlayer
var music_player: AudioStreamPlayer

func _ready() -> void:
	click_player = AudioStreamPlayer.new()
	click_player.bus = "Effects"
	click_player.stream = preload("res://OPH_audio/click.mp3")
	add_child(click_player)
	music_player = AudioStreamPlayer.new()
	music_player.bus = "Music"
	music_player.volume_db = -8.0
	add_child(music_player)
	music_player.finished.connect(_repeat_music)

func play_click() -> void:
	click_player.play()

func play_music(stream: AudioStream, volume_db: float = -8.0) -> void:
	if stream == null:
		push_warning("Music resource is missing.")
		return
	music_player.volume_db = volume_db
	if music_player.stream != stream:
		music_player.stream = stream
		music_player.play()
	elif not music_player.playing:
		music_player.play()

func stop_music() -> void:
	music_player.stop()

func _repeat_music() -> void:
	if music_player.stream != null:
		music_player.play()
