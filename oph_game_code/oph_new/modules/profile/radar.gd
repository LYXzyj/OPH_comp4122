extends Control
const Model = preload("ability_preview.gd")
var values: Array
var hovered := -1
var vertices := PackedVector2Array()
const CENTER := Vector2(145,132)
const RADIUS := 86.0
func direction(i: int) -> Vector2:
	return Vector2.UP.rotated(i * TAU / 6)
func _ready() -> void:
	mouse_exited.connect(func(): hovered = -1; queue_redraw())
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		hovered = -1
		for i in vertices.size():
			if event.position.distance_to(vertices[i]) < 15 or event.position.distance_to(CENTER+direction(i)*RADIUS) < 15:
				hovered = i
				break
		queue_redraw()
func _draw() -> void:
	if values.size() != 6: return
	var f := ThemeDB.fallback_font
	for ring in range(1,5):
		var line := PackedVector2Array()
		for i in 7: line.append(CENTER + direction(i%6)*RADIUS*ring/4)
		draw_polyline(line,Color("#83b5d3"),1,true)
	vertices.clear()
	for i in 6:
		var d := direction(i)
		draw_line(CENTER,CENTER+d*RADIUS,Color("#91bfd7"),1,true)
		vertices.append(CENTER + d*RADIUS*clampf(float(values[i])/Model.LIMITS[i],0,1))
		var anchor := CENTER+d*(RADIUS+20)
		draw_string(f,anchor+Vector2(-48,5),Model.AXES[i],HORIZONTAL_ALIGNMENT_CENTER,96,14,Color("#163d68"))
	draw_colored_polygon(vertices,Color("#24c9f578"))
	var edge := vertices.duplicate()
	edge.append(edge[0])
	draw_polyline(edge,Color("#009cc7"),2,true)
	for i in 6:
		draw_circle(vertices[i],6 if i==hovered else 4,Color("#0072ae"))
		draw_circle(vertices[i],2,Color.WHITE)
	if hovered >= 0:
		var v := float(values[hovered])
		var formatted := "%.2f" % v
		var msg: String = Model.AXES[hovered]+"   "+formatted+Model.UNITS[hovered]
		draw_rect(Rect2(20,248,250,30),Color("#ceefff"))
		draw_string(f,Vector2(20,269),msg,HORIZONTAL_ALIGNMENT_CENTER,250,16,Color("#11386a"))

