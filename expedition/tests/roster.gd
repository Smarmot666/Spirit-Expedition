extends SceneTree

# 只构造验收阵容，不经过存档或正式随机流程。
func _initialize():
	call_deferred("inspect_roster")

func inspect_roster():
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.start(42)
	game.day=5
	game.camp()
	var failures=0
	for i in 4:
		game.party.clear()
		for k in [[0,2,3,5],[0,1,4,2],[0,2,3,5],[0,4,1,3]][i]:
			var p=game.pet(k)
			p.evo=i>=2
			p.lv=3 if p.evo else 1
			game.party.append(p)
			var art=game.art_for(p)
			if art==null or art.get_width()<80 or art.get_height()<80:failures+=1
		await process_frame
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			var path=OS.get_environment("SPIRIT_STILLS")
			if path and root.get_texture().get_image().save_png(path.path_join("roster%d.png"%i))!=OK:failures+=1
	print("ROSTER_FAILURES=",failures)
	quit(failures)
