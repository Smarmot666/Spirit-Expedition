extends SceneTree

var failures := 0

func expect(actual, expected, label: String) -> void:
	if actual != expected:
		failures += 1
		printerr("FAIL %s: expected %s; got %s" % [label, expected, actual])

func first_hit(evolve: bool) -> void:
	# 使用主场景节点和实际按钮派发函数；无界面模式不检查坐标或画面。
	var g = load("res://main.tscn").instantiate()
	g.v5=false
	g.start(42)
	for level in range(2, 4):
		g.act("train0")
		expect(g.party[0].lv, level, "train raises one level")
		expect(g.gold, 10 - (level - 1) * 2, "train costs two gold")
		expect(g.party[0].evo, false, "training does not auto-evolve")
	var trait_before = g.party[0].trait_id
	var base_hp = g.health(g.party[0])
	if evolve:
		g.act("train0")
		expect(g.phase, "camp", "evolution stays in camp")
		expect(g.party[0].evo, true, "evolution is manual")
		expect(g.party[0].lv, 3, "evolution preserves level")
		expect(g.party[0].trait_id, trait_before, "evolution preserves trait")
		expect(g.gold, 6, "evolution is free")
		expect(g.note.contains("烛尾兽") and g.note.contains("烬冠龙"), true, "evolution notice")
	g.act("fight")
	expect(g.phase, "fight", "first battle starts")
	expect(g.party[0].hp, base_hp + (32 if evolve else 0), "battle starts with correct HP")
	expect(g.foes[0].hp, 71, "unchanged first enemy HP")
	# 相同种子和操作路径，唯一差异是手动进化；用固定期望值锁定首击与反击。
	var enemy_hp = g.foes[0].hp
	g.turn()
	var damage = enemy_hp - g.foes[0].hp
	print("evolved=%s trait=%s first_hit=%s remaining_foe_hp=%s" % [evolve, trait_before, damage, g.foes[0].hp])
	expect(damage, 30 + (13 if evolve else 0), "first player hit")
	expect(g.foes[0].get("burn", false), true, "first hit applies burn")
	expect(g.phase, "fight", "enemy survives first hit")
	var player_hp = g.party[0].hp
	g.turn()
	expect(player_hp - g.party[0].hp, 11, "same enemy counterattack")
	expect(g.foes[0].hp, enemy_hp - damage, "counterattack leaves enemy HP unchanged")
	g.free()

func _initialize() -> void:
	first_hit(false)
	first_hit(true)
	print("FAILURES=%d" % failures)
	quit(0 if failures == 0 else 1)
