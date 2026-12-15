extends Node2D

const BASE = preload("res://art_preview/base.png")
const EVOLVED = preload("res://art_preview/evolved.png")
var evolved := false
var silhouette := false

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE:
			evolved = not evolved
		elif event.keycode == KEY_S:
			silhouette = not silhouette
		else:
			return
		queue_redraw()

func _tile(origin: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 6:
		var angle := TAU * float(i) / 6.0
		points.append(origin + Vector2(cos(angle) * 66.0, sin(angle) * 40.0))
	draw_colored_polygon(points, color)
	points.append(points[0])
	draw_polyline(points, Color("536780"), 1.5, true)

func _pose(tex: Texture2D, foot: Vector2, height: float) -> void:
	var size := Vector2(height * tex.get_width() / tex.get_height(), height)
	var tint := Color.BLACK if silhouette else Color.WHITE
	draw_texture_rect(tex, Rect2(foot - Vector2(size.x * 0.5, size.y), size), false, tint)

func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(0, 0, 1280, 720), Color("16202d"))
	draw_string(font, Vector2(36, 58), "FIRE CREATURE  |  candidate art", HORIZONTAL_ALIGNMENT_LEFT, -1, 31)
	draw_string(font, Vector2(36, 100), "Space: swap front unit  |  S: silhouette  |  Same board, same anchors", HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
	_pose(BASE, Vector2(144, 388), 104)
	_pose(EVOLVED, Vector2(426, 388), 152)
	draw_string(font, Vector2(74, 434), "Base form", HORIZONTAL_ALIGNMENT_LEFT, -1, 21)
	draw_string(font, Vector2(361, 434), "Evolved form", HORIZONTAL_ALIGNMENT_LEFT, -1, 21)
	for row in 3:
		for col in 4:
			_tile(Vector2(688 + col * 103 + (row % 2) * 51, 325 + row * 67), Color("293b4c") if row % 2 else Color("344b58"))
	var rear := Vector2(895, 325)
	var front := Vector2(947, 392)
	draw_circle(rear - Vector2(0, 25), 22, Color("49d9f3"))
	draw_rect(Rect2(rear - Vector2(31, 55), Vector2(62, 6)), Color("aaffac"))
	_pose(EVOLVED if evolved else BASE, front, 132.0 if evolved else 85.0)
	draw_string(font, Vector2(665, 478), "Can you read the rear marker and its health bar?", HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
	draw_string(font, Vector2(665, 516), "Front unit: EVOLVED" if evolved else "Front unit: BASE", HORIZONTAL_ALIGNMENT_LEFT, -1, 23)
