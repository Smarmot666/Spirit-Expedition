extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.start(42)
	var seed_before=g.rng.state
	g.act("motions")
	assert(g.gallery)
	for id in 14:
		var sheet=g.motion.sheet(id)
		assert(sheet and sheet.get_size()==Vector2(2048,1152))
		var img=sheet.get_image()
		for mode in 4:
			var frames={}
			for j in g.motion.COUNT[mode]:
				var rect=g.motion.region(mode,float(j)/g.motion.COUNT[mode])
				var cells=img.get_region(Rect2i(rect))
				var extent=cells.get_used_rect()
				assert(extent.has_area() and extent.position.x>0 and extent.position.y>0 and extent.end.x<256 and extent.end.y<192)
				frames[hash(cells.get_data())]=true
			assert(frames.size()>=5)
		print("PASS ",id," all clips")
	g.act("clip3")
	g.act("evoform")
	g.act("slowmotion")
	g._process(.2)
	assert(g.gallery_mode==3 and g.gallery_bank==6 and is_equal_approx(g.gallery_age,.1))
	g.act("pausemotion")
	g._process(.3)
	assert(is_equal_approx(g.gallery_age,.1))
	g.act("exitmotion")
	assert(not g.gallery and g.phase=="camp" and g.rng.state==seed_before)
	g.act("fight")
	for i in 300:
		g._process(1.0/30)
		for a in g.rt.units:
			var action=g.motion.sample(a,g.rt.tick)
			if a.down>=0:assert(action.mode==3)
			elif a.contact==g.rt.tick:assert(action.mode==2 and action.index==7)
		if g.phase!="fight" and not g.finishing_hit():break
	assert(g.phase=="reward")
	var a=g.rt.units[0].duplicate(true)
	a.dest=a.cell+Vector2i(1,0)
	a.move_at=100
	for gait in 2:
		a.gait=gait
		assert(g.motion.sample(a,102).mode==gait)
	a.down=103
	g.rt.tick=103
	var pos=g.rt.position(a)
	g.rt.tick=120
	assert(pos==g.rt.position(a))
	print("PASS gallery isolation, contact, death, pause, slow motion, gait, stationary defeat")
	quit()
