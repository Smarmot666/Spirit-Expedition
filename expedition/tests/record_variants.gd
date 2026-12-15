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

func record() -> void:
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.v5=false
	game.start(42)
	pointer.z_index=50
	root.add_child(pointer)
	await create_timer(1.30).timeout
	still("camp-01")
	action("train0")
	await create_timer(0.85).timeout
	check(game.gold==8 and game.party[0].lv==2,"first training")
	action("train0")
	await create_timer(0.85).timeout
	check(game.gold==6 and game.party[0].lv==3 and not game.party[0].evo,"level 3 and unevolved")
	capture_one()
	await create_timer(0.65).timeout
	check(game.gold==3 and game.party.size()==2,"rear-row unit captured for visual comparison")
	still("camp-02-two-rows")
	action("train0")
	await create_timer(0.30).timeout
	check(game.evolution_feedback_left>0.0 and game.party[0].evo and game.gold==3,"free evolve with feedback")
	still("evolution-03")
	click_at(game.EVOLUTION_DISMISS_RECT.get_center())
	await create_timer(0.28).timeout
	check(is_zero_approx(game.evolution_feedback_left) and game.party[0].evo and game.gold==3,"click skip preserves progress")
	still("camp-04-evolved-two-rows")
	action("fight")
	var first_flash_seen := false
	for frame in range(45):
		await RenderingServer.frame_post_draw
		var elapsed := 0.58 - float(game.delay)
		if game.phase=="fight" and game.foes[0].hp==28 and elapsed>=0.13 and elapsed<=0.19:
			still("flash-05-1x")
			first_flash_seen=true
			break
	check(first_flash_seen, "1x first strike settles 43 and flash frame captured")
	await create_timer(0.10).timeout
	still("hit-05-1x")
	if mode=="B":
		action("speed")
		await create_timer(0.22).timeout
		check(game.speed==3,"in-combat change to 3x")
		still("hit-06-3x")
	for frame in range(90):
		if game.phase!="fight":
			break
		await process_frame
	check(game.phase=="reward" and game.party[0].evo,"day 1 victory")
	check(not game.fx.is_empty() and game.fx.back()[2]>0,"terminal strike retains a settled damage event")
	var closing_hit_seen := false
	for frame in range(8):
		await RenderingServer.frame_post_draw
		var elapsed := 0.58 - float(game.delay)
		if elapsed>=0.14 and elapsed<=0.30:
			still("terminal-hit-07")
			closing_hit_seen=true
			break
	check(closing_hit_seen,"captured the finishing-hit frame before victory banner")
	var banner_seen := false
	for frame in range(16):
		await RenderingServer.frame_post_draw
		var elapsed := 0.58 - float(game.delay)
		if elapsed>=0.40 and game.result_feedback_left>0.0:
			still("victory-banner-08")
			banner_seen=true
			break
	check(banner_seen,"captured victory-banner window after finishing hit")
	await create_timer(0.72).timeout
	still("reward-08")
	await create_timer(1.10).timeout
	print("RECORD_FAILURES=",errors)
	quit(0 if errors==0 else 1)
