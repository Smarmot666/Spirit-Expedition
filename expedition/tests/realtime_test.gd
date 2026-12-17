extends SceneTree
var g
func _initialize():
	call_deferred("run")
func setup(kinds,rate=1):
	g.start(42)
	g.speed=rate
	g.party.clear()
	for k in kinds:g.party.append(g.pet(k))
	g.act("fight")
func fight():
	var rt=g.rt
	for i in 3600:
		g._process(1.0/30)
		var taken={}
		for a in rt.units:
			if a.pet.hp<=0:continue
			assert(not taken.has(a.cell))
			taken[a.cell]=true
			if a.dest!=a.cell:
				assert(not taken.has(a.dest))
				taken[a.dest]=true
		if g.phase!="fight":break
	assert(g.phase!="fight")
	return [rt.log.duplicate(true),g.phase,g.choices.duplicate(),g.rng.state]
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	setup([0])
	assert(g.rt!=null)
	var first=g.rt.units[0].cell
	var normal=fight()
	assert(g.phase=="reward")
	var attacks=normal[0].filter(func(a):return a[1]==0)
	assert(attacks.size()>=2 and attacks[0][2]=="火焰冲撞" and attacks[1][2]=="火焰撕咬")
	assert(attacks[0][3]!=first and attacks[0][3]==attacks[1][3])
	setup([0],3)
	assert(fight()==normal)
	print("PASS 接敌留位、撕咬与倍速一致 ",attacks)
	setup([1])
	first=g.rt.units[0].cell
	g.foes[0].hp=200
	fight()
	assert(g.rt.units[0].cell==first)
	print("PASS 远程进入射程停步，被贴脸不来回退让")
	setup([0,1,2])
	normal=fight()
	setup([0,1,2],3)
	assert(fight()==normal)
	print("PASS 三宠独立攻击与倍速一致 ",normal[0])
	g.start(42)
	g.act("train0")
	g.act("skillpick2")
	g.act("skills")
	g.act("train0")
	g.act("train0")
	for day in 5:
		if g.party.size()<4:g.act("catch0")
		if day>0 and g.party.size()>1 and g.gold>=4:
			for j in 2:
				if g.party[1].lv<3:g.act("train1")
			if g.party[1].lv==3 and not g.party[1].evo:g.act("train1")
		g.act("fight")
		fight()
		print("DAY ",day+1," ",g.phase," ",g.rt.tick)
		if day<4:
			assert(g.phase=="reward")
			g.act("gift0")
	assert(g.phase=="win")
	quit()
