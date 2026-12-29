extends Node2D
## Temporary build test: every tap leaves a dot. Proves touch and scaling work on a phone.

var dots: Array[Vector2] = []


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		dots.append(event.position)
		queue_redraw()


func _draw() -> void:
	var size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, size), Color("1d2233"))
	draw_rect(Rect2(Vector2(20, 20), size - Vector2(40, 40)), Color("5ad1c8"), false, 8.0)
	draw_string(ThemeDB.fallback_font, Vector2(0, 220), "Tap anywhere: %d" % dots.size(),
			HORIZONTAL_ALIGNMENT_CENTER, size.x, 64)
	for dot in dots:
		draw_circle(dot, 60.0, Color("ffb547"))
