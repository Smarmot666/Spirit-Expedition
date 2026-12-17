extends SceneTree

var failures := 0

func expect(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok: failures += 1

func test_anchor_geometry() -> void:
	var game = load("res://main.tscn").instantiate()
	game.v5=false
	game.start(42)
	if game.has_method("visual_anchor"):
		var ally := []
		var foes := []
		var used := {}
		for i in 4:
			var a: Vector2 = game.visual_anchor(Vector2(505-i*131,354-i%2*58))
			ally.append(a)
			used[a] = true
			expect(a.x>54.0 and a.x<1226.0 and a.y<401.0,"ally anchor in playable viewport")
		for i in 3:
			var a: Vector2 = game.visual_anchor(Vector2(805+i*144,354-i%2*58))
			foes.append(a)
			used[a] = true
			expect(a.x>54.0 and a.x<1226.0 and a.y>145.0,"foe anchor in playable viewport")
		expect(used.size()==7,"all visual anchors are distinct")
		for ally_anchor in ally:
			for foe_anchor in foes:
				expect(foe_anchor.y<ally_anchor.y-70.0,"all foes farther upstage than every ally")
	game.free()

func _initialize() -> void:
	test_anchor_geometry()
	var script = load("res://battle_presentation.gd")
	if script == null:
		printerr("No battle presentation helper")
		quit(2)
		return
	var attacker := Vector2(454, 351)
	var target := Vector2(845, 245)
	var axis := attacker.direction_to(target)
	var before: float = script.IMPACT - .02
	var impact: float = script.IMPACT + .02
	var after: float = script.END + .02
	expect(script.approach(attacker,target,before).dot(axis)>8.0, "attacker advances toward actual target before impact")
	expect(script.recoil(attacker,target,before).is_zero_approx(), "target not moved early")
	expect(script.tint(before)==0.0, "target not tinted early")
	expect(script.recoil(attacker,target,impact).dot(axis)>1.0, "target recoils away at impact")
	expect(script.tint(impact)>.30, "target flashes at impact")
	expect(script.approach(attacker,target,after).is_zero_approx() and script.recoil(attacker,target,after).is_zero_approx(), "units return to anchor")
	expect(is_equal_approx(script.shown_hp(28,43,before),71.0), "pre-impact HUD shows old HP")
	expect(is_equal_approx(script.shown_hp(28,43,after),28.0), "post-impact HUD shows only settled HP")
	for speed in [1,3]:
		var saw_advance := false
		var saw_hit := false
		var saw_settled := false
		for f in range(24):
			var t: float = f * speed / 30.0
			if t< script.IMPACT and script.approach(attacker,target,t).length()>1.0:
				saw_advance=true
			if t>=script.IMPACT and script.active(t):
				saw_hit=true
				if is_equal_approx(script.shown_hp(28,43,t),28.0):
					saw_settled=true
		expect(saw_advance and saw_hit and saw_settled, "30fps samples both motion/impact/settled HP at %sx" % speed)
	print("PRESENTATION_FAILURES=%d" % failures)
	quit(0 if failures==0 else 1)
