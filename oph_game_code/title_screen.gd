extends Control

const OPENING_SCENE = preload("res://opening.tscn")

@onready var title_art: TextureRect = $TitleArt

var start_button := Button.new()
var halo := ColorRect.new()
var halo_material := ShaderMaterial.new()
var elapsed := 0.0
var opening := false
var video := VideoStreamPlayer.new()


func _ready() -> void:
	title_art.hide()
	video.stream = load("res://assets/title_video.ogv")
	video.expand = true
	video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	video.z_index = -1
	add_child(video)
	video.finished.connect(_restart_video)
	video.play()
	resized.connect(_align_start_button)
	var halo_shader := Shader.new()
	halo_shader.code = """
shader_type canvas_item;
render_mode blend_add;

uniform float strength = 0.28;

void fragment() {
	vec2 p = abs(UV - vec2(0.5));
	vec2 q = p - vec2(0.31, 0.135);
	float edge = length(max(q, vec2(0.0)))
		+ min(max(q.x, q.y), 0.0) - 0.055;
	float distance_to_ring = abs(edge);

	float blue = 1.0 - smoothstep(0.0, 0.085, distance_to_ring);
	float white_core = 1.0 - smoothstep(0.002, 0.016, distance_to_ring);
	vec3 color = mix(vec3(0.04, 0.40, 1.0), vec3(0.78, 0.95, 1.0), white_core);
	COLOR = vec4(color, (blue * 0.65 + white_core * 0.35) * strength);
}
"""
	halo_material.shader = halo_shader
	halo.material = halo_material
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(halo)

	start_button.flat = true
	start_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	start_button.tooltip_text = "Start game"
	add_child(start_button)
	start_button.pressed.connect(_on_start_pressed)

	title_art.resized.connect(_align_start_button)
	_align_start_button()


func _align_start_button() -> void:
	var image_size := Vector2(1152, 668)
	var fit := minf(size.x / image_size.x, size.y / image_size.y)
	var displayed_size := image_size * fit
	var image_origin := (size - displayed_size) * 0.5

	video.position = image_origin
	video.size = displayed_size
	var button_center := image_origin + displayed_size * Vector2(0.51, 0.742)
	start_button.size = displayed_size * Vector2(0.29, 0.075)
	start_button.position = button_center - start_button.size * 0.5
	halo.size = displayed_size * Vector2(0.40, 0.14)
	halo.position = button_center - halo.size * 0.5


func _restart_video() -> void:
	if not opening:
		video.play()

func _process(delta: float) -> void:
	if opening:
		return

	elapsed += delta
	var strength := 0.42 + sin(elapsed * TAU / 2.4) * 0.20
	if start_button.is_hovered() or start_button.has_focus():
		strength += 0.28

	halo_material.set_shader_parameter("strength", strength)


func _on_start_pressed() -> void:
	if opening:
		return

	get_tree().set_meta("home_arrival",true)
	opening = true
	AudioManager.play_click()
	start_button.disabled = true
	halo_material.set_shader_parameter("strength", 0.95)
	await get_tree().create_timer(0.14).timeout
	var profile := ConfigFile.new()
	if profile.load("user://player_profile.cfg") == OK and profile.has_section_key("player", "member"):
		get_tree().change_scene_to_file("res://oph_new/home.tscn")
	else:
		get_tree().change_scene_to_packed(OPENING_SCENE)
