extends SceneTree
var g
func _initialize():
	call_deferred("run")
func simulate(value,rate):
	g.start(value)
	g.speed=rate
	g.day=3+value%3
	g.camp()
	g.party.clear()
	for k in 4:
		var pet=g.pet((value+k)%6)
		pet.lv=3
		pet.evo=true
		g.party.append(pet)
	if g.owned(0):
		g.kit.learned.append(1)
		g.kit.evolve()
	g.act("fight")
	var live=g.rt
	for frame in 4500:
		g._process(1.0/48.0)
		var used={}
		for a in live.units:
			if a.pet.hp<=0:continue
			assert(not used.has(a.cell))
			used[a.cell]=true
			if a.cell!=a.dest:
				assert(not used.has(a.dest) and live.dist(a.cell,a.dest)==1)
				used[a.dest]=true
		if g.phase!="fight":break
	assert(g.phase!="fight" and live.tick<2700)
	for event in live.log:
		assert(live.dist(event[3],event[5])<=live.units[event[1]].reach+1)
	return [g.phase,live.log,g.choices,g.rng.state]
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var wins=0
	for value in 24:
		var reference=simulate(value,1)
		assert(reference==simulate(value,3))
		if reference[0]!="lose":wins+=1
	print("PASS 24 seeds x 2 speeds, wins=",wins)
	quit()
