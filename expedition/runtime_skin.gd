extends RefCounted

const ART_DIR := "res://runtime_art/"
const FIELD := Rect2(0,76,1280,354)
var arena: Texture2D
var shadow: Texture2D
var boss: Texture2D
var falcon: Texture2D
var whale: Texture2D

func optional(name: String) -> Texture2D:
	var path := ART_DIR+name
	return ResourceLoader.load(path,"Texture2D") as Texture2D if ResourceLoader.exists(path,"Texture2D") else null

func load_assets() -> void:
	arena=optional("arena-ruins.png")
	shadow=optional("shadow-beast.png")
	boss=optional("nightmare-king.png")
	falcon=optional("crimson-falcon.png")
	whale=optional("bubble-whale.png")

func draw_arena(c: CanvasItem) -> bool:
	if arena==null:return false
	# 把前沿稍向下放，单位脚圈留在台面而不踩在石栏上。HUD 覆盖下缘。
	c.draw_texture_rect(arena,FIELD,false)
	c.draw_rect(FIELD,Color(.04,.09,.13,.11))
	for i in 12:
		var alpha := float(i+1)/12.0
		c.draw_rect(Rect2(0,365+i*4,1280,4),Color(.035,.07,.10,.19*alpha))
	return true

func draw_enemy(c: CanvasItem, is_boss: bool, foot: Vector2, hit_whiten: float) -> bool:
	return draw_sprite(c,boss if is_boss else shadow,foot,hit_whiten,122.0 if is_boss else 92.0,183.0 if is_boss else 124.0)

func draw_ally(c: CanvasItem, kind: int, foot: Vector2, hit_whiten: float) -> bool:
	var art: Texture2D
	match kind:
		1:art=whale
		4:art=falcon
		_:return false
	return draw_sprite(c,art,foot,hit_whiten,85.0,116.0)

func draw_sprite(c: CanvasItem, art: Texture2D, foot: Vector2, hit_whiten: float, max_h: float, max_w: float) -> bool:
	if art==null:return false
	var scale := minf(max_h/art.get_height(),max_w/art.get_width())
	var size := art.get_size()*scale
	var bright := 1.0+1.65*hit_whiten
	c.draw_texture_rect(art,Rect2(foot-Vector2(size.x*.5,size.y),size),false,Color(bright,bright,bright))
	return true
