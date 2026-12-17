extends "res://tests/field_view.gd"

# 用五日回归中的同一条选技和捕捉路径推进前四日，录制第五日实战。
func record():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.start(42)
	for key in ["train0","skillpick2","skillset02","skills","train0","train0"]:
		game.act(key)
	for day in 4:
		if game.party.size()<4:game.act("catch0")
		game.act("fight")
		for step in 200:
			if game.phase!="fight":break
			game.turn()
		if game.phase!="reward":
			quit(1)
			return
		game.act("gift0")
	if game.party.size()<4:game.act("catch0")
	await create_timer(1.1).timeout
	await shot("fifth")
	action("fight")
	await create_timer(.18).timeout
	await shot("fire")
	await create_timer(1.3).timeout
	action("speed")
	for i in 380:
		if game.phase!="fight":break
		await process_frame
	await create_timer(.95).timeout
	await shot("result")
	print("phase ",game.phase," day ",game.day)
	quit(0 if game.phase=="win" and game.day==5 else 1)
