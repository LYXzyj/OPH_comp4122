extends Control
var phase:=0.
func _process(delta:float)->void:
	phase=fmod(phase+delta*2,TAU)
	queue_redraw()
func _draw()->void:
	var aqua:=Color("#20ffff")
	draw_set_transform(Vector2(100,32),0,Vector2(1,.26))
	for k in 3:
		var radius:=67.+k*7.+sin(phase)*2.
		draw_arc(Vector2.ZERO,radius,0,TAU,96,Color(0.2,1,1,.18),9,true)
		for j in 3:
			var ang:=phase*.34+j*TAU/3+k*.12
			draw_arc(Vector2.ZERO,radius,ang,ang+1.63,32,aqua if k==1 else Color.WHITE,2,true)
	draw_set_transform(Vector2(100,27+sin(phase)*2),0,Vector2.ONE)
	draw_colored_polygon(PackedVector2Array([Vector2(-8,-11),Vector2(8,-11),Vector2(0,1)]),Color.WHITE)
	draw_circle(Vector2(0,-16),11,Color.WHITE)
	draw_circle(Vector2(0,-16),6,aqua)
