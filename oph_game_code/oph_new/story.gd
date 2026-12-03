extends Control

const LINES := [
	"Your journey with OPH begins here.",
	"The Youth Academy story is being prepared."
]
var index := 0

func _ready() -> void:
	var progress := ConfigFile.new()
	if progress.load("user://story_progress.cfg") == OK:
		index = clampi(int(progress.get_value("story", "node", 0)), 0, LINES.size() - 1)
	$Back.pressed.connect(_back)
	$Next.pressed.connect(_next)
	_show_line()

func _show_line() -> void:
	$Dialogue.text = LINES[index]
	$Next.disabled = index >= LINES.size() - 1
	$Status.text = "Story text is a placeholder." if $Next.disabled else ""

func _next() -> void:
	AudioManager.play_click()
	if index >= LINES.size() - 1:
		return
	var next_index := index + 1
	var progress := ConfigFile.new()
	progress.set_value("story", "node", next_index)
	if progress.save("user://story_progress.cfg") != OK:
		$Status.text = "Progress could not be saved. Please try again."
		return
	index = next_index
	_show_line()

func _back() -> void:
	AudioManager.play_click()
	get_tree().change_scene_to_file("res://oph_new/home.tscn")
