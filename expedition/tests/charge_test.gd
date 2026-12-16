extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.start(42)
	g.act("fight")
	g._process(.001)
	assert(g.charging and g.charge_sheet.get_size()==Vector2(1740,1410))
	var hp=g.foes[0].hp
	var seed_before=g.rng.state
	var a=g.visual_anchor(g.fx[0][0])
	var b=g.visual_anchor(g.fx[0][1])
	g._process(.51)
	assert(g.stage_zoom()>1 and g.animation_time()<.125)
	assert(g.presented_loss(g.fx[0][1],g.animation_time())==71-hp)
	g._process(.17)
	assert(absf(g.animation_time()-.125)<.0001)
	assert(g.charge_pose(a,b).point.distance_to(b)<a.distance_to(b)*.60)
	g.act("camera")
	assert(g.stage_zoom()==1)
	assert(g.rng.state==seed_before and g.foes[0].hp==hp)
	g._process(.59)
	assert(g.charge_pose(a,b).point.distance_to(a)<1)
	g._process(.11)
	assert(not g.charging)
	g._process(.60)
	assert(not g.charging and g.kit.history.back()==7)
	g.start(42)
	g.act("camera")
	g.party.append(g.pet(1))
	g.act("fight")
	g._process(.01)
	g._process(.54)
	assert(g.charging and g.stage_zoom()==1)
	g.start(42)
	assert(not g.charging and g.stage_zoom()==1)
	var results=[]
	for rate in [1,3]:
		g.start(42)
		g.speed=rate
		g.act("fight")
		var hits=[]
		for step in 500:
			var cursor=g.cursor
			g._process(1.0/30)
			if g.cursor!=cursor:hits.append([g.party[0].hp,g.foes[0].hp])
			if g.phase=="reward":break
		assert(g.phase=="reward" and hits.size()==7 and g.finishing_hit())
		g._process(.6)
		assert(not g.finishing_hit())
		results.append([hits,g.choices.duplicate(),g.rng.state])
	assert(results[0]==results[1])
	g.start(42)
	for k in [1,2]:g.party.append(g.pet(k))
	g.act("fight")
	for j in 3:g.turn()
	assert(g.chain_label=="潮湿 × 导电" and g.fx[0][2]==32)
	print("PASS charge timing, camera, contact, reset and ranged fallback")
	quit()
