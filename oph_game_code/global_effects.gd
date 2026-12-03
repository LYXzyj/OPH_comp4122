extends Control

var particles: Array[Dictionary] = []
var rings: Array[Dictionary] = []
var last_point := Vector2.ZERO
var has_last_point := false
var clock := 0.0
var hovered: Control

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _input(event: InputEvent) -> void:
	if Preferences.values.motion: return
	if event is InputEventMouseMotion:
		var current := get_global_mouse_position()
		if has_last_point:
			var distance := current.distance_to(last_point)
			var count := mini(int(distance / 7.0), 12)
			for i in range(count):
				var point := last_point.lerp(current, float(i + 1) / float(count + 1))
				particles.append({"point": point, "velocity": Vector2(randf_range(-16, 16), randf_range(-20, 20)), "life": 0.32, "total": 0.32})
		last_point = current
		has_last_point = true
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var point := get_global_mouse_position()
		rings.append({"point": point, "life": 0.45, "total": 0.45})
		for i in range(10):
			var direction := Vector2.from_angle(randf_range(0.0, TAU))
			particles.append({"point": point, "velocity": direction * randf_range(55, 150), "life": 0.28, "total": 0.28})

func _process(delta: float) -> void:
	clock += delta
	var candidate := get_viewport().gui_get_hovered_control()
	hovered = null
	while candidate != null:
		if candidate is BaseButton and not candidate.disabled and not (candidate.name == "Hit" and candidate.get_parent().name.begins_with("Card")):
			hovered = candidate
			break
		candidate = candidate.get_parent() as Control
	for i in range(particles.size() - 1, -1, -1):
		var particle := particles[i]
		particle.life -= delta
		if particle.life <= 0:
			particles.remove_at(i)
		else:
			particle.point += particle.velocity * delta
	for i in range(rings.size() - 1, -1, -1):
		rings[i].life -= delta
		if rings[i].life <= 0:
			rings.remove_at(i)
	queue_redraw()

func _draw() -> void:
	if Preferences.values.motion: return
	if is_instance_valid(hovered):
		var rect := hovered.get_global_rect()
		var sweep := fposmod(clock * 0.55, 1.35) - 0.18
		for band in range(12):
			var x := rect.position.x + rect.size.x * sweep + band * 4.0
			if x >= rect.position.x and x <= rect.end.x:
				var alpha := (1.0 - absf(float(band) - 5.5) / 6.0) * 0.08
				draw_line(Vector2(x, rect.position.y + 2), Vector2(x, rect.end.y - 2), Color(0.35, 0.86, 1.0, alpha), 4.0)
		var cursor := get_global_mouse_position()
		var pulse := 0.72 + 0.28 * sin(clock * 3.0)
		for layer in range(6, 0, -1):
			var radius := float(layer) * 11.0 * pulse
			draw_circle(cursor, radius, Color(0.08, 0.65, 1.0, 0.025))
		draw_arc(cursor, 32.0 * pulse, 0, TAU, 48, Color(0.25, 0.85, 1.0, 0.45), 1.5, true)
	for ring in rings:
		var progress: float = 1.0 - ring.life / ring.total
		var radius := 8.0 + progress * 70.0
		draw_arc(ring.point, radius, 0, TAU, 48, Color(0.45, 0.9, 1.0, (1.0 - progress) * 0.8), 2.0, true)
	for particle in particles:
		var fade: float = particle.life / particle.total
		var point: Vector2 = particle.point
		var direction: Vector2 = particle.velocity.normalized()
		draw_line(point, point - direction * 10, Color(0.15, 0.65, 1.0, fade * 0.45), 5.0, true)
		draw_line(point, point - direction * 8, Color(0.8, 0.98, 1.0, fade), 1.5, true)
