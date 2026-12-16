extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.start(42)
	for k in [1,2]:game.party.append(game.pet(k))
	if OS.get_environment("PET_OUT"):
		game.basic[0].get_image().save_png(OS.get_environment("PET_OUT"))
	game.act("fight")
	var frames=[]
	while game.phase=="fight" and frames.size()<32:
		game.turn()
		var event=game.fx[0]
		frames.append([int(event[0].x>600),event[2],game.party[0].hp,game.foes[0].hp,game.note])
	print(JSON.stringify([[game.party[0].cap,game.foes[0].cap],frames]))
	quit(0 if game.phase=="reward" else 1)
