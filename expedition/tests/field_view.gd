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
	action("fight")
	await create_timer(.15).timeout
	await shot("combat")
	await create_timer(.62).timeout
	await shot("impact")
	for i in 160:
		if game.phase=="reward":break
		await process_frame
	if game.phase!="reward":
		printerr("missing first reward")
		quit(1)
		return
	await create_timer(.76).timeout
	await shot("reward")
	action("gift0")
	await create_timer(.65).timeout
	action("catch0")
	await create_timer(.78).timeout
	await shot("team")
	action("fight")
	await create_timer(3.1).timeout
	await shot("day2")
	print("phase ",game.phase," day ",game.day)
	quit(0 if game.day==2 else 1)
