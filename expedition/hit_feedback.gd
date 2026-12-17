extends RefCounted

const BADGE_FONT_SIZE := 26
const BADGE_PADDING := Vector2(12.0, 4.0)
const BADGE_FILL := Color("101b28")
const BADGE_EDGE := Color("ffd788")
const BADGE_TEXT := Color("fff0bc")

# 只读取已经结算的扣血量；数字始终锚定在受击者上方。
static func draw_damage_badge(canvas: CanvasItem, font: Font, impact: Vector2, loss: int, remaining: float) -> void:
	var label := "-" + str(loss)
	var text_size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, BADGE_FONT_SIZE)
	var badge_size := Vector2(maxf(58.0, text_size.x + BADGE_PADDING.x * 2.0), text_size.y + BADGE_PADDING.y * 2.0)
	var lift := 13.0 * (1.0 - clampf(remaining / 0.58, 0.0, 1.0))
	var badge := Rect2(impact.x - badge_size.x * 0.5, impact.y - 66.0 - lift, badge_size.x, badge_size.y)
	var opacity := clampf(remaining / 0.14, 0.0, 1.0)
	canvas.draw_rect(badge, Color(BADGE_FILL, 0.94 * opacity))
	canvas.draw_rect(badge, Color(BADGE_EDGE, 0.85 * opacity), false, 1.0)
	var baseline := badge.position.y + BADGE_PADDING.y + font.get_ascent(BADGE_FONT_SIZE)
	canvas.draw_string(font, Vector2(badge.position.x, baseline), label, HORIZONTAL_ALIGNMENT_CENTER, badge_size.x, BADGE_FONT_SIZE, Color(BADGE_TEXT, opacity))
