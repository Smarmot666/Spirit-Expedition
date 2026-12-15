extends SceneTree

var failures := 0

func expect(label: String, actual: Variant, expected: Variant) -> void:
	if actual != expected:
		failures += 1
		printerr("FAIL %s: expected %s; got %s" % [label, expected, actual])

func snap(g) -> Array:
	return [g.phase, g.day, g.gold, g.party.duplicate(true), g.foes.duplicate(true), g.gifts.duplicate(true), g.choices.duplicate(true), g.cursor, g.rng.state]

func model(g) -> Array:
	return [g.day, g.gold, g.party.duplicate(true), g.rng.state]

func key(g, code: int) -> void:
	var e := InputEventKey.new()
	e.pressed = true
	e.keycode = code
	g._input(e)

func click(g, position: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.pressed = true
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = position
	g._input(e)

func run(mode: String) -> Array:
	var g = load("res://main.tscn").instantiate()
	g.v5=false
	g.start(42)
	var player = g.party.front()
	var trait_id_at_start = player.trait_id
	expect("initial funds", g.gold, 10)
	for step in [1,2]:
		g.act("train0")
		expect("training level", player.lv, step + 1)
		expect("training cost", g.gold, 10 - 2 * step)
		expect("no automatic evolution", player.evo, false)
		expect("no feedback on training", g.evolution_feedback_left, 0.0)
	var power_before = g.power(player)
	var hp_before = g.health(player)
	g.act("train0")
	expect("manual evolution", player.evo, true)
	expect("free evolution", g.gold, 6)
	expect("unchanged level", player.lv, 3)
	expect("unchanged personality", player.trait_id, trait_id_at_start)
	expect("evolution attack increment", g.power(player) - power_before, 13)
	expect("evolution health increment", g.health(player) - hp_before, 32)
	var post_evo = model(g)
	expect("first feedback starts and lasts <=1s", g.evolution_feedback_left > 0.0 and g.evolution_feedback_left <= 1.0, true)
	match mode:
		"wait":
			g._process(1.01)
		"escape":
			key(g, KEY_ESCAPE)
		"click":
			click(g, g.EVOLUTION_DISMISS_RECT.get_center())
		"fight":
			g.act("fight")
	expect(mode + " effects only once", model(g), post_evo if mode != "fight" else [
		post_evo[0], post_evo[1], [{"k": 0, "lv": 3, "evo": true, "trait_id": trait_id_at_start, "hp": g.health(player), "cap": g.health(player)}], post_evo[3]
	])
	# 直接重派发同一动作，覆盖用户双击情况下的额外保护；不应改变数据。
	if mode != "fight":
		expect(mode + " closes feedback", g.evolution_feedback_left, 0.0)
		g.act("train0")
		expect(mode + " cannot replay feedback", g.evolution_feedback_left, 0.0)
		expect(mode + " redundant dispatch has no numerical effects", model(g), post_evo)
		g.act("fight")
	expect(mode + " battle not blocked", g.phase, "fight")
	expect("unchanged enemy HP", g.foes[0].hp, 71)
	var trace := []
	for step in range(12):
		if g.phase != "fight":
			break
		g.turn()
		var losses := []
		for fx in g.fx:
			losses.append(fx[2])
		trace.append([snap(g), losses])
	expect("first hit damage", trace[0][1], [43])
	expect("counterattack damage", trace[1][1], [11])
	expect(mode + " first-stage victory", g.phase, "reward")
	g.free()
	return trace

func _initialize() -> void:
	var normal := run("wait")
	for mode in ["escape","click","fight"]:
		expect("same first battle when " + mode, run(mode), normal)
	print("CONTRACT_FAILURES=%s" % failures)
	quit(1 if failures else 0)
