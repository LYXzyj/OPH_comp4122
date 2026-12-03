extends Node2D
const GameState = preload("game_state.gd")
## 闯关主场景：根据 levels.gd 的文本地图生成整个关卡。
## 规则：在限时内到达终点门，且收集的数据芯片 ≥ 要求数量 → 通过；
##       生命耗尽或时间到 → 失败。结果只有 通过/失败。

const TILE := 64
const LevelsScript = preload("res://oph_new/modules/arcade/scripts/levels.gd")
const PlayerScript = preload("res://oph_new/modules/arcade/scripts/player.gd")
const DroneScript = preload("res://oph_new/modules/arcade/scripts/drone.gd")
const PickupScript = preload("res://oph_new/modules/arcade/scripts/pickup.gd")
const HudScript = preload("res://oph_new/modules/arcade/scripts/hud.gd")

const TEX_THICK = preload("res://oph_new/modules/arcade/assets/ui/platform_thick.png")
const TEX_THIN = preload("res://oph_new/modules/arcade/assets/ui/platform_thin.png")
const TEX_SPIKE = preload("res://oph_new/modules/arcade/assets/ui/spike_trap.png")
const TEX_CHIP = preload("res://oph_new/modules/arcade/assets/ui/data_chip.png")
const TEX_DRONE = preload("res://oph_new/modules/arcade/assets/ui/training_drone.png")
const TEX_GATE = preload("res://oph_new/modules/arcade/assets/ui/finish_gate.png")

var data: Dictionary
var rows: Array = []
var map_w := 0
var map_h := 0
var player  # player.gd
var hud  # hud.gd
var gate  # pickup.gd

var chips_total := 0
var chips_got := 0
var need := 0
var time_limit := 0.0
var time_left := 0.0
var running := false
var finished := false

var _world: Node2D
var _start := Vector2.ZERO


func _ready() -> void:
	GameState._setup_input()
	data = LevelsScript.LEVELS[GameState.level_index]
	rows = data["rows"]
	map_h = rows.size()
	map_w = (rows[0] as String).length()
	need = data["need"]
	time_limit = float(data["time"])
	time_limit={"semi":50.0,"grand":40.0}.get(get_tree().get_meta("arcade_story",""),time_limit)
	time_left = time_limit

	_build_background()
	_world = Node2D.new()
	add_child(_world)
	_build_solids()
	_build_objects()
	_build_player()

	hud = HudScript.new()
	add_child(hud)
	hud.setup(self)
	_refresh_hud()
	_intro()


func _intro() -> void:
	hud.show_banner("%s\nCollect %d data chips, then reach the gate" % [data["name"], need])
	await get_tree().create_timer(1.4).timeout
	if finished:
		return
	hud.show_banner("START!")
	player.controllable = true
	running = true


func _process(delta: float) -> void:
	if not running or finished:
		return
	if get_tree().get_meta("arcade_story","")!="training": time_left -= delta
	if time_left <= 0.0:
		time_left = 0.0
		_finish(false, "Time's up")
	_refresh_hud()


func _refresh_hud() -> void:
	hud.update_stats(player.hp, player.max_hp, chips_got, chips_total, need, time_left)


# ---------------- 结束 ----------------

func _on_gate_touched() -> void:
	if finished:
		return
	if chips_got >= need:
		_finish(true, "")
	else:
		hud.show_message("Not enough chips: %d / %d" % [chips_got, need])


func _on_player_died() -> void:
	_finish(false, "Out of HP")


func _finish(passed: bool, reason: String) -> void:
	if finished:
		return
	finished = true
	running = false
	if passed:
		player.cheer()
	else:
		player.controllable = false
	var perfect := passed and chips_got >= chips_total
	var result := {
		"passed": passed,
		"perfect": perfect,


		"level": GameState.level_index,
		"level_name": data["name"],
		"chips": chips_got,
		"chips_total": chips_total,
		"need": need,
		"time_used": time_limit - time_left,
		"reason": reason,
		"companion": GameState.companion_index,
	}
	var state = preload("../../player_state.gd").for_scene(self)
	var old_level := int(state.data.level)
	var story:String=get_tree().get_meta("arcade_story","")
	var saved:bool=state.record_arcade_result(result) if story.is_empty() else state.record_story_game(story,passed)
	if not saved:
		hud.show_message("Could not save this result. Return to the room and try again.")
	elif state.data.level > old_level:
		get_tree().set_meta("arcade_level_up",state.data.level)
	if story.is_empty():
		get_tree().set_meta("training_feedback","perfect" if perfect and passed else ("win" if passed else "loss"))
	_refresh_hud()
	await get_tree().create_timer(1.2).timeout
	hud.show_result(result)


# ---------------- 生成关卡 ----------------

func _cell(r: int, c: int) -> String:
	if r < 0 or r >= map_h or c < 0 or c >= map_w:
		return "."
	return (rows[r] as String)[c]


func _build_background() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -10
	add_child(layer)
	var g := Gradient.new()
	g.set_color(0, Color("#08122b"))
	g.set_color(1, Color("#1b3a6e"))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 8
	gt.height = 256
	var backdrop := TextureRect.new()
	backdrop.texture = gt
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_SCALE
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(backdrop)

	var grid := GridBg.new()
	grid.size = Vector2(map_w * TILE, map_h * TILE)
	grid.z_index = -5
	add_child(grid)


func _build_solids() -> void:
	for r in map_h:
		var c := 0
		while c < map_w:
			var ch := _cell(r, c)
			if ch != "#" and ch != "=":
				c += 1
				continue
			var top := ch == "=" or _cell(r - 1, c) != "#"
			var start := c
			while c < map_w and _cell(r, c) == ch and (ch == "=" or (_cell(r - 1, c) != "#") == top):
				c += 1
			_add_platform(ch, top, r, start, c - start)


func _add_platform(ch: String, top: bool, r: int, c: int, n: int) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.position = Vector2(c * TILE, r * TILE)
	_world.add_child(body)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	var w := float(n * TILE)

	if ch == "=":
		rect.size = Vector2(w, 20)
		cs.position = Vector2(w / 2.0, 10)
		cs.one_way_collision = true
		var np := _nine(TEX_THIN, Vector2(w, 30), 14)
		body.add_child(np)
	else:
		rect.size = Vector2(w, TILE)
		cs.position = Vector2(w / 2.0, TILE / 2.0)
		if top:
			body.add_child(_nine(TEX_THICK, Vector2(w, TILE), 16))
		else:
			var fill := ColorRect.new()
			fill.color = Color("#0e1d3d")
			fill.size = Vector2(w, TILE)
			fill.z_index = -1
			body.add_child(fill)
	cs.shape = rect
	body.add_child(cs)


func _nine(tex: Texture2D, size: Vector2, margin: int) -> NinePatchRect:
	var np := NinePatchRect.new()
	np.texture = tex
	np.size = size
	np.patch_margin_left = margin
	np.patch_margin_right = margin
	np.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE_FIT
	np.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return np


func _build_objects() -> void:
	for r in map_h:
		for c in map_w:
			var ch := _cell(r, c)
			var base := Vector2(c * TILE, r * TILE)
			match ch:
				"^":
					_add_spike(base)
				"c":
					_add_chip(base + Vector2(TILE / 2.0, TILE / 2.0))
				"d":
					_add_drone(r, c)
				"P":
					_start = base + Vector2(TILE / 2.0, TILE)
				"G":
					_add_gate(base)


func _add_spike(base: Vector2) -> void:
	var a := Area2D.new()
	a.add_to_group("hazard")
	a.collision_layer = 4
	a.collision_mask = 0
	a.monitoring = false
	a.position = base
	var s := Sprite2D.new()
	s.texture = TEX_SPIKE
	s.centered = false
	s.scale = Vector2(float(TILE) / TEX_SPIKE.get_width(), 40.0 / TEX_SPIKE.get_height())
	s.position = Vector2(0, TILE - 40)
	a.add_child(s)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(52, 22)
	cs.shape = rect
	cs.position = Vector2(TILE / 2.0, TILE - 16)
	a.add_child(cs)
	_world.add_child(a)


func _add_chip(pos: Vector2) -> void:
	chips_total += 1
	var a = PickupScript.new()
	a.collect_on_touch = true
	a.position = pos
	var s := Sprite2D.new()
	s.texture = TEX_CHIP
	s.scale = Vector2.ONE * (46.0 / TEX_CHIP.get_height())
	a.add_child(s)
	var cs := CollisionShape2D.new()
	var circ := CircleShape2D.new()
	circ.radius = 22.0
	cs.shape = circ
	a.add_child(cs)
	_world.add_child(a)
	a.touched.connect(_on_chip)
	# 上下浮动 + 呼吸光
	var tw := s.create_tween().set_loops()
	tw.tween_property(s, "position:y", -6.0, 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_property(s, "position:y", 6.0, 0.7).set_trans(Tween.TRANS_SINE)
	var tw2 := s.create_tween().set_loops()
	tw2.tween_property(s, "modulate", Color(1.4, 1.4, 1.6), 0.6)
	tw2.tween_property(s, "modulate", Color.WHITE, 0.6)


func _on_chip() -> void:
	chips_got += 1
	_refresh_hud()
	if chips_got == need:
		gate.modulate = Color(1.3, 1.5, 1.8)
	if chips_got == chips_total:
		hud.show_message("All chips collected! Go for a perfect clear!")
	elif chips_got == need:
		hud.show_message("Chips collected — head to the gate!")


func _add_drone(r: int, c: int) -> void:
	# 巡逻范围：沿脚下平台向左右延伸，直到没有地面或撞墙
	var support := r + 1
	var lo := c
	while lo - 1 >= 0 and _cell(support, lo - 1) in ["#", "="] and not (_cell(r, lo - 1) in ["#", "="]):
		lo -= 1
	var hi := c
	while hi + 1 < map_w and _cell(support, hi + 1) in ["#", "="] and not (_cell(r, hi + 1) in ["#", "="]):
		hi += 1
	var d = DroneScript.new()
	d.position = Vector2(c * TILE + TILE / 2.0, r * TILE + 30)
	_world.add_child(d)
	d.setup(TEX_DRONE, lo * TILE + 32.0, hi * TILE + 32.0)


func _add_gate(base: Vector2) -> void:
	gate = PickupScript.new()
	gate.position = base + Vector2(TILE, TILE)  # 门底部中心
	var s := Sprite2D.new()
	s.texture = TEX_GATE
	s.centered = false
	var sc := 140.0 / TEX_GATE.get_width()
	s.scale = Vector2(sc, sc)
	s.position = Vector2(-70, -TEX_GATE.get_height() * sc)
	gate.add_child(s)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(70, 120)
	cs.shape = rect
	cs.position = Vector2(0, -60)
	gate.add_child(cs)
	gate.modulate = Color(0.75, 0.8, 0.9)
	_world.add_child(gate)
	gate.touched.connect(_on_gate_touched)


func _build_player() -> void:
	player = PlayerScript.new()
	player.position = _start
	_world.add_child(player)
	player.setup(GameState.get_companion())
	player.fall_limit = map_h * TILE + 120
	player.hp_changed.connect(func(_hp: int, _m: int): _refresh_hud())
	player.died.connect(_on_player_died)

	var cam := Camera2D.new()
	cam.offset = Vector2(0, -80)
	cam.limit_left = 0
	cam.limit_top = -TILE * 2
	cam.limit_right = map_w * TILE
	cam.limit_bottom = map_h * TILE
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 7.0
	player.add_child(cam)


class GridBg extends Node2D:
	var size := Vector2.ZERO

	func _draw() -> void:
		var col := Color(0.4, 0.75, 1.0, 0.06)
		var x := 0.0
		while x <= size.x:
			draw_line(Vector2(x, -256), Vector2(x, size.y), col, 1.0)
			x += 64.0
		var y := -256.0
		while y <= size.y:
			draw_line(Vector2(0, y), Vector2(size.x, y), col, 1.0)
			y += 64.0
