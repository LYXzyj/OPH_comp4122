extends Area2D
## 训练无人机：在 left_x ~ right_x 之间巡逻，上下浮动。碰到会扣血，从上方踩可击破。

var left_x := 0.0
var right_x := 0.0
var speed := 90.0
var base_y := 0.0
var _dir := 1
var _t := 0.0
var _alive := true
var sprite: Sprite2D


func setup(tex: Texture2D, min_x: float, max_x: float) -> void:
	add_to_group("drone")
	collision_layer = 4
	collision_mask = 0
	monitoring = false
	left_x = min_x
	right_x = max_x
	base_y = position.y
	_t = randf() * TAU
	_dir = 1 if randf() < 0.5 else -1

	sprite = Sprite2D.new()
	sprite.texture = tex
	sprite.scale = Vector2.ONE * (60.0 / tex.get_height())
	add_child(sprite)

	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 24.0
	cs.shape = c
	add_child(cs)


func _physics_process(delta: float) -> void:
	if not _alive:
		return
	_t += delta
	position.x += _dir * speed * delta
	if position.x >= right_x:
		position.x = right_x
		_dir = -1
	elif position.x <= left_x:
		position.x = left_x
		_dir = 1
	position.y = base_y + sin(_t * 3.0) * 6.0
	sprite.flip_h = _dir < 0


func defeat() -> void:
	if not _alive:
		return
	_alive = false
	remove_from_group("drone")
	set_deferred("monitorable", false)
	var tw := create_tween().set_parallel()
	tw.tween_property(sprite, "scale", sprite.scale * Vector2(1.5, 0.3), 0.18)
	tw.tween_property(self, "modulate", Color(0.6, 0.9, 1.6, 0.0), 0.3)
	tw.chain().tween_callback(queue_free)
