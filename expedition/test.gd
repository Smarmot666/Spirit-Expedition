extends SceneTree
func _initialize():
	var g=load("res://main.gd").new()
	g.v5=false
	g.start(42)
	g.act("train0")
	g.act("train0")
	g.act("train0")
	assert(g.party[0].evo)
	for day in 5:
		if g.party.size()<4: g.act("catch0")
		g.act("fight")
		for step in 200:
			if g.phase!="fight": break
			g.turn()
		print(day+1," ",g.phase)
		if day<4: g.act("gift0")
	assert(g.phase=="win")
	g.free()
	quit()
