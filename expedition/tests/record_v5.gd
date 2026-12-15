extends SceneTree

class ClickIndicator extends Node2D:
	var elapsed := 1.0
	func _process(delta: float) -> void:
		elapsed += delta
		queue_redraw()
	func _draw() -> void:
		var alpha := 1.0 - clampf(elapsed / 0.42, 0.0, 1.0)
		if alpha>0.0:
			draw_arc(Vector2.ZERO, 9.0+elapsed*28.0, 0.0, TAU, 36, Color(1,0.92,0.4,alpha), 2.6, true)
			draw_circle(Vector2.ZERO, 3.0, Color(1.0,0.92,0.4,alpha))

var game
var pointer := ClickIndicator.new()
var errors := 0
var mode := "A"

func _initialize() -> void:
	if OS.get_cmdline_user_args().has("B"):
		mode = "B"
	call_deferred("record")

func check(ok: bool, name: String) -> void:
	print(("PASS " if ok else "FAIL ") + name)
	if not ok:
		errors += 1

func click_at(point: Vector2) -> void:
	pointer.position=point
	pointer.elapsed=0.0
	var e := InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	e.position=point
	root.push_input(e, true)

func action(name: String) -> void:
	for button in game.buttons:
		if button[1]==name:
			click_at(button[0].get_center())
			return
	check(false,"missing button "+name)

func capture_one() -> void:
	for i in range(game.offers.size()):
		if game.offers[i].k != 0:
			action("catch"+str(i))
			return
	check(false,"no non-fire offer in seed 42")

func still(tag: String) -> void:
	var outdir := OS.get_environment("SPIRIT_STILLS")
	if not outdir.is_empty():
		var out := outdir.path_join(tag+".png")
		check(root.get_texture().get_image().save_png(out)==OK,"saved frame "+tag)

func record():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.start(42)

	pointer.z_index=50
	root.add_child(pointer)
	await create_timer(1).timeout
	still("camp")
	action("train0")
	await create_timer(2).timeout
	still("draft")
	action("skillpick2")
	await create_timer(1).timeout
	action("skillset02")
	await create_timer(1).timeout
	action("skills")
	await create_timer(.6).timeout
	action("train0")
	await create_timer(.8).timeout
	action("train0")
	await create_timer(1).timeout
	action("skills")
	await create_timer(2).timeout
	still("gear")
	check(game.kit.slots==[2,5],"loadout")
	action("skills")
	await create_timer(.6).timeout
	capture_one()
	await create_timer(.7).timeout
	still("team")
	action("fight")
	await create_timer(.4).timeout
	still("combat")
	await create_timer(2.5).timeout
	check(game.phase=="reward","victory")
	action("gift0")
	await create_timer(1).timeout
	action("fight")
	await create_timer(3.5).timeout
	quit(errors)
