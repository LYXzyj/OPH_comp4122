@tool
extends Button
@export var caption := "Arrival":
 set(value):
  caption = value
  if is_node_ready(): $Caption.text = value
@export var metadata_text := "STAGE 1-1":
 set(value):
  metadata_text = value
  if is_node_ready(): $Metadata.text = value
@export var symbol: Texture2D:
 set(value):
  symbol = value
  if is_node_ready(): $Icon.texture = value
var selected := false
func _ready():
 $Caption.text = caption
 $Metadata.text = metadata_text
 $Icon.texture = symbol
 for event in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
  event.connect(_refresh)
 _refresh()
func mark(value: bool):
 selected = value
 _refresh()
func _refresh():
 $Halo.visible = selected or is_hovered() or has_focus()
 $Halo.modulate.a = 1.0 if selected else 0.5
 $Glass.modulate = Color(1.2,1.35,1.55) if selected else Color.WHITE
