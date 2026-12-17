extends SceneTree
var game
func _initialize():
	call_deferred("record")

func shot(label):
	await RenderingServer.frame_post_draw
	var path=OS.get_environment("SPIRIT_STILLS").path_join(label+".png")
	if root.get_texture().get_image().save_png(path)!=OK:quit(1)
	print("saved ",label)

func action(key):
	for b in game.buttons:
		if b[1]==key:
			var event=InputEventMouseButton.new()
			event.position=b[0].get_center()
			event.button_index=1
			event.pressed=true
			root.push_input(event,true)
			return
	printerr("missing ",key)
	quit(1)

func record():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.start(42)
	await create_timer(.6).timeout
	await shot("camp")
	action("inspect")
	await create_timer(.4).timeout
	await shot("close")
	var state=[game.rng.state,game.party.duplicate(true),game.gold]
	for i in 2:
		action("right")
		await create_timer(.36).timeout
	await shot("angle")
	var press=InputEventMouseButton.new()
	press.position=Vector2(458,365)
	press.button_index=1
	press.pressed=true
	root.push_input(press,true)
	for i in 48:
		var motion=InputEventMouseMotion.new()
		motion.position=Vector2(458+(i+1)*9,365)
		motion.relative=Vector2(9,0)
		root.push_input(motion,true)
		await process_frame
	press.pressed=false
	root.push_input(press,true)
	if abs(game.spin+6.664)>.01:
		printerr("drag failed")
		quit(1)
		return
	await create_timer(.4).timeout
	action("attack")
	await create_timer(.32).timeout
	await shot("strike")
	await create_timer(.64).timeout
	action("hurt")
	await create_timer(.33).timeout
	await shot("hurt")
	await create_timer(.63).timeout
	action("back")
	await create_timer(.5).timeout
	if game.inspect_pet or state!=[game.rng.state,game.party,game.gold]:
		printerr("preview changed simulation")
		quit(1)
		return
	action("fight")
	await create_timer(.16).timeout
	await shot("combat")
	await create_timer(.61).timeout
	await shot("impact")
	await create_timer(5).timeout
	print("phase ",game.phase)
	quit(0 if game.phase=="reward" else 1)
