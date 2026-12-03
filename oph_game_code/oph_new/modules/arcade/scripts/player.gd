extends CharacterBody2D
const GameState = preload("game_state.gd")
## 玩家（陪伴角色A）。原点在脚底中心。

signal hp_changed(hp: int, max_hp: int)
signal died

const SPEED := 330.0
const ACCEL := 2600.0
const FRICTION := 3200.0
const AIR_FRICTION := 900.0
const GRAVITY := 1800.0
const JUMP_VELOCITY := -760.0   # 跳高约 160px（2.5 格）
const JUMP_CUT := 0.45          # 松开跳跃键时截断上升速度 → 小跳
const STOMP_BOUNCE := -520.0
const MAX_FALL := 1100.0
const COYOTE := 0.1
const JUMP_BUFFER := 0.12
const INVULN := 1.2
const STUN := 0.35
const VIS_SCALE := 0.72

var max_hp := 3
var hp := 3
var controllable := false
var dead := false
var fall_limit := 2000.0
var last_safe := Vector2.ZERO

var _invuln := 0.0
var _stun := 0.0
var _coyote := 0.0
var _buffer := 0.0
var _land := 0.0
var _facing := 1
var _was_on_floor := true
var _cheering := false

var visual: Node2D
var sprite: AnimatedSprite2D
var hurtbox: Area2D


func setup(companion: Dictionary) -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 8.0

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(34, 80)
	shape.shape = rect
	shape.position = Vector2(0, -40)
	add_child(shape)

	visual = Node2D.new()
	visual.scale = Vector2(VIS_SCALE, VIS_SCALE)
	add_child(visual)
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = GameState.frames_for(companion["id"])
	sprite.centered = false
	sprite.offset = -companion["anchor"]
	visual.add_child(sprite)
	sprite.play("idle")

	hurtbox = Area2D.new()
	hurtbox.collision_layer = 0
	hurtbox.collision_mask = 4
	hurtbox.monitorable = false
	var hs := CollisionShape2D.new()
	var hr := RectangleShape2D.new()
	hr.size = Vector2(28, 70)
	hs.shape = hr
	hs.position = Vector2(0, -38)
	hurtbox.add_child(hs)
	add_child(hurtbox)

	last_safe = global_position


func _physics_process(delta: float) -> void:
	_invuln = maxf(_invuln - delta, 0.0)
	_stun = maxf(_stun - delta, 0.0)
	_land = maxf(_land - delta, 0.0)
	_buffer = maxf(_buffer - delta, 0.0)

	var on_floor := is_on_floor()
	_coyote = COYOTE if on_floor else _coyote - delta
	if not on_floor:
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)

	var dir := 0.0
	var can_act := controllable and not dead and _stun <= 0.0
	if can_act:
		dir = Input.get_axis("oph_arcade_move_left", "oph_arcade_move_right")
		if Input.is_action_just_pressed("oph_arcade_jump"):
			_buffer = JUMP_BUFFER
		if _buffer > 0.0 and _coyote > 0.0:
			velocity.y = JUMP_VELOCITY
			_buffer = 0.0
			_coyote = 0.0
		if not Input.is_action_pressed("oph_arcade_jump") and velocity.y < JUMP_VELOCITY * JUMP_CUT:
			velocity.y = JUMP_VELOCITY * JUMP_CUT

	if dir != 0.0:
		velocity.x = move_toward(velocity.x, dir * SPEED, ACCEL * delta)
		_facing = 1 if dir > 0.0 else -1
	else:
		velocity.x = move_toward(velocity.x, 0.0, (FRICTION if on_floor else AIR_FRICTION) * delta)

	move_and_slide()

	if is_on_floor() and not _was_on_floor:
		_land = 0.08
	_was_on_floor = is_on_floor()

	if not dead:
		_check_hits()
		if is_on_floor() and _stun <= 0.0 and _invuln <= 0.0:
			last_safe = global_position
		if global_position.y > fall_limit:
			_on_fell()

	_update_visual()


func _check_hits() -> void:
	for a in hurtbox.get_overlapping_areas():
		if a.is_in_group("drone"):
			# 从上方落下 → 踩爆无人机
			if velocity.y > 0.0 and global_position.y < a.global_position.y:
				a.call("defeat")
				velocity.y = STOMP_BOUNCE
				continue
			take_hit(a.global_position)
		elif a.is_in_group("hazard"):
			take_hit(a.global_position)


func take_hit(from: Vector2) -> void:
	if _invuln > 0.0 or dead:
		return
	hp = maxi(1,hp-1) if get_tree().get_meta("arcade_story","")=="training" else hp-1
	hp_changed.emit(hp, max_hp)
	if hp <= 0:
		_die()
		return
	_invuln = INVULN
	_stun = STUN
	var push := signf(global_position.x - from.x)
	if push == 0.0:
		push = -_facing
	velocity = Vector2(push * 280.0, -460.0)


func _on_fell() -> void:
	hp = maxi(1,hp-1) if get_tree().get_meta("arcade_story","")=="training" else hp-1
	hp_changed.emit(hp, max_hp)
	if hp <= 0:
		velocity = Vector2.ZERO
		set_physics_process(false)
		_die()
		return
	global_position = last_safe
	velocity = Vector2.ZERO
	_invuln = INVULN


func _die() -> void:
	dead = true
	controllable = false
	_stun = 0.0
	velocity.x = 0.0
	visual.modulate.a = 1.0
	sprite.play("down")
	died.emit()


func cheer() -> void:
	controllable = false
	_cheering = true
	velocity.x = 0.0
	sprite.play("cheer")


func _update_visual() -> void:
	visual.scale.x = VIS_SCALE * _facing
	if dead or _cheering:
		return
	visual.modulate.a = 0.35 if (_invuln > 0.0 and int(_invuln * 12.0) % 2 == 0) else 1.0
	var anim := "idle"
	if _stun > 0.0:
		anim = "hurt"
	elif not is_on_floor():
		anim = "rise" if velocity.y < 0.0 else "fall"
	elif _land > 0.0:
		anim = "land"
	elif absf(velocity.x) > 30.0:
		anim = "run"
	if sprite.animation != anim:
		sprite.play(anim)
