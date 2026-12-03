extends Control

const OPENING_SCENE = preload("res://opening.tscn")

@onready var title_art: TextureRect = $TitleArt

var start_button := Button.new()
var halo := ColorRect.new()
var halo_material := ShaderMaterial.new()
var elapsed := 0.0
var opening := false
var sparks: Array[Dictionary] = []
var mouse_travel := 0.0


func _ready() -> void:
	title_art.z_index = -1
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
	start_button.tooltip_text = "开始游戏"
	add_child(start_button)
	start_button.pressed.connect(_on_start_pressed)

	title_art.resized.connect(_align_start_button)
	_align_start_button()


func _align_start_button() -> void:
	var image_size := title_art.texture.get_size()
	var fit := minf(title_art.size.x / image_size.x, title_art.size.y / image_size.y)
	var displayed_size := image_size * fit
	var image_origin := title_art.position + (title_art.size - displayed_size) * 0.5

	var button_center := image_origin + displayed_size * Vector2(0.507, 0.689)
	start_button.size = displayed_size * Vector2(0.25, 0.075)
	start_button.position = button_center - start_button.size * 0.5

	halo.size = displayed_size * Vector2(0.36, 0.14)
	halo.position = button_center - halo.size * 0.5


func _process(delta: float) -> void:
	for index in range(sparks.size() - 1, -1, -1):
		var spark := sparks[index]
		spark["life"] -= delta
		if spark["life"] <= 0.0:
			sparks.remove_at(index)
		else:
			spark["position"] += spark["velocity"] * delta

	queue_redraw()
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

	opening = true
	start_button.disabled = true
	halo_material.set_shader_parameter("strength", 0.95)
	await get_tree().create_timer(0.14).timeout
	get_tree().change_scene_to_packed(OPENING_SCENE)
	
func _input(event: InputEvent) -> void:
	if opening:
		return

	if event is InputEventMouseMotion:
		mouse_travel += event.relative.length()
		if mouse_travel >= 12.0:
			mouse_travel = 0.0
			_spawn_sparks(get_local_mouse_position(), 2, 85.0)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_spawn_sparks(get_local_mouse_position(), 12, 210.0)


func _spawn_sparks(origin: Vector2, count: int, speed: float) -> void:
	for index in range(count):
		var angle := randf_range(0.0, TAU)
		var lifetime := randf_range(0.12, 0.24)
		sparks.append({
			"position": origin,
			"velocity": Vector2.from_angle(angle) * randf_range(speed * 0.35, speed),
			"life": lifetime,
			"lifetime": lifetime,
		})


func _draw() -> void:
	for spark in sparks:
		var head: Vector2 = spark["position"]
		var velocity: Vector2 = spark["velocity"]
		var direction := velocity.normalized()
		var fade := float(spark["life"]) / float(spark["lifetime"])
		var tail := head - direction * (5.0 + velocity.length() * 0.048)
		var bend := head.lerp(tail, 0.45) + direction.orthogonal() * 3.0
		var bolt := PackedVector2Array([tail, bend, head])

		draw_polyline(bolt, Color(0.05, 0.45, 1.0, fade * 0.45), 7.0, true)
		draw_polyline(bolt, Color(0.15, 0.70, 1.0, fade * 0.8), 3.0, true)
		draw_polyline(bolt, Color(0.86, 0.97, 1.0, fade), 1.3, true)
