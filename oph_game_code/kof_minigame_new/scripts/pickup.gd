extends Area2D
## 数据芯片 / 终点门 共用：玩家进入时发信号。

signal touched
signal left

var collect_on_touch := false
var _done := false


func _ready() -> void:
	collision_layer = 8
	collision_mask = 2
	monitorable = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(b: Node) -> void:
	if _done or not b.is_in_group("player") or b.get("dead"):
		return
	touched.emit()
	if collect_on_touch:
		_done = true
		set_deferred("monitoring", false)
		var tw := create_tween().set_parallel()
		tw.tween_property(self, "scale", Vector2(1.8, 1.8), 0.25)
		tw.tween_property(self, "modulate:a", 0.0, 0.25)
		tw.tween_property(self, "position:y", position.y - 30.0, 0.25)
		tw.chain().tween_callback(queue_free)


func _on_body_exited(b: Node) -> void:
	if b.is_in_group("player"):
		left.emit()
