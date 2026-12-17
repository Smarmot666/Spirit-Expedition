extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.start(42)
	assert(g.runtime_skin.arena.resource_path.ends_with("arena-moss.png"))
	var state=g.rng.state
	for k in 3:
		g.clock=[.66,1.35,.38][k]
		assert(g.face_frame(k)==g.expressions[k][3])
		assert(g.face_frame((k+1)%3)==g.basic[(k+1)%3])
		assert(g.face_frame(k).get_size()==g.basic[k].get_size())
		g.clock=2.0
		assert(g.face_frame(k)==g.basic[k])
	assert(g.rng.state==state)
	print("PASS blink and arena")
	quit()
