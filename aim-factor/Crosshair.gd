extends Control

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Settings.settings_changed.connect(queue_redraw)

func _draw() -> void:
	var center := size * 0.5
	var c := Settings.crosshair_color
	var s := Settings.crosshair_size
	var t := Settings.crosshair_thickness
	var g := Settings.crosshair_gap

	draw_line(center + Vector2(-g - s, 0), center + Vector2(-g, 0), c, t)
	draw_line(center + Vector2(g, 0), center + Vector2(g + s, 0), c, t)
	draw_line(center + Vector2(0, -g - s), center + Vector2(0, -g), c, t)
	draw_line(center + Vector2(0, g), center + Vector2(0, g + s), c, t)

	if Settings.crosshair_dot:
		draw_circle(center, max(1.5, t * 0.75), c)
