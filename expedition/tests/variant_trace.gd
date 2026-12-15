extends SceneTree

var failures := 0
var scene: PackedScene = preload("res://main.tscn")

func expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL ", label)

func escape_to_skip(g) -> void:
	var e := InputEventKey.new()
	e.pressed = true
	e.keycode = KEY_ESCAPE
	g._input(e)

func state(g) -> Array:
	return [g.phase,g.day,g.gold,g.cursor,g.party.duplicate(true),g.foes.duplicate(true),g.choices.duplicate(true),g.gifts.duplicate(true),str(g.rng.state),g.fx.duplicate(true)]

func json_state(g) -> String:
	return JSON.stringify(state(g))

func run(speed: int, skip: bool, seed: int) -> Array:
	var game = scene.instantiate()
	game.v5=false
	game.start(seed)
	game.act("train0")
	expect(game.gold==8 and game.party[0].lv==2, "first training")
	game.act("train0")
	expect(game.gold==6 and game.party[0].lv==3 and not game.party[0].evo, "second training")
	game.act("train0")
	expect(game.gold==6 and game.party[0].evo, "manual evolution")
	expect(game.evolution_feedback_left>=0.65 and game.evolution_feedback_left<=0.85, "0.65–0.85 s feedback")
	if skip:
		escape_to_skip(game)
		expect(is_zero_approx(game.evolution_feedback_left), "Escape closes evolution feedback")
	else:
		game._process(0.9)
		expect(is_zero_approx(game.evolution_feedback_left), "feedback ends automatically")
	if speed==3:
		game.act("speed")
	expect(game.speed==speed,"speed toggle")
	var trace := []
	var elapsed := 0
	var first_day_frames := 0
	for day in range(1,6):
		if game.party.size()<4:
			game.act("catch0")
		# 锁定原始槽位和敌我读取方向，在回归中明确禁止视觉调整写入战斗位置。
		for i in range(game.party.size()):
			expect(game.loc(game.party[i]) == Vector2(505-i*131,354-i%2*58), "player logical slot")
		for i in range(game.foes.size()):
			expect(game.loc(game.foes[i]) == Vector2(805+i*144,354-i%2*58), "enemy logical slot")
		game.act("fight")
		trace.append(json_state(game))
		for frame in range(6000):
			if game.phase!="fight":
				break
			var cursor_before: int = game.cursor
			var before_phase: String = game.phase
			game._process(1.0/60.0)
			elapsed+=1
			if game.cursor!=cursor_before or game.phase!=before_phase:
				trace.append(json_state(game))
		if day==1:
			first_day_frames=elapsed
		if game.phase=="lose":
			break
		if day<5:
			expect(game.phase=="reward","day %s reward" % day)
			if game.phase!="reward":
				break
			game.act("gift0")
	expect(game.phase=="win" and game.day==5,"five-day clear")
	game.free()
	return [trace,first_day_frames]

func _initialize() -> void:
	var normal := run(1, false, 42)
	var skipped := run(1, true, 42)
	var fast := run(3, true, 42)
	expect(normal[0]==skipped[0], "skip preserves combat, resources, rewards and RNG")
	expect(normal[0]==fast[0], "3x preserves hits, HP, turns, resources, rewards and RNG")
	expect(fast[1]<normal[1], "3x advances in fewer frames")
	for line in normal[0]:
		print("TRACE ",line)
	print("VARIANT_FAILURES=%d TRACE_STEPS=%d DAY1_FRAMES_1X=%d DAY1_FRAMES_3X=%d" % [failures,normal[0].size(),normal[1],fast[1]])
	quit(1 if failures else 0)
