extends SceneTree
const Stage=preload("res://moonwell.gd")
var failures=0

func _initialize():
	call_deferred("verify")

func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok:failures+=1

func verify():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.start(42)
	g.day=5
	g.camp()
	for k in [1,2,3]:g.party.append(g.pet(k))
	if not g.field:
		g.field=Stage.new()
		g.add_child(g.field)
	for phase in ["camp","fight"]:
		if phase=="fight":g.act("fight")
		var valid=true
		for unit in g.party+g.foes:
			var anchor=g.visual_anchor(g.loc(unit))
			var uv=g.field_uv(anchor)
			var world=Stage.unproject(uv)
			valid=valid and abs(world.y)<.001 and Geometry2D.is_point_in_polygon(uv,PackedVector2Array(Stage.OUTLINE))
			valid=valid and g.field.project(world).distance_to(uv)<.001 and anchor.y+40<76+g.field_height()
		check(valid,phase+" projection and labels")
		g.update_field()
		check(g.field.root3.visible and g.field.root3.position.distance_to(Stage.unproject(g.field_uv(g.visual_anchor(g.loc(g.party[0])))))<.001,phase+" candle position")
		if DisplayServer.get_name()!="headless":
			await process_frame
			await RenderingServer.frame_post_draw
			var dir=OS.get_environment("SPIRIT_STILLS")
			if dir:check(root.get_texture().get_image().save_png(dir.path_join("boss-"+phase+".png"))==OK,"boss "+phase)
	g.set_process(false)
	g.cursor=0
	g.turn()
	g.delay=.43
	var state=[g.rng.state,g.party.duplicate(true),g.foes.duplicate(true),g.fx.duplicate(true),g.gold]
	g.update_field()
	check(g.field.flash_light.light_energy>0,"impact light")
	g.delay=.10
	g.update_field()
	check(g.field.flash_light.light_energy==0,"light reset")
	check(state==[g.rng.state,g.party,g.foes,g.fx,g.gold],"presentation isolation")
	g.party[0].evo=true
	g.update_field()
	check(not g.field.root3.visible,"evolution hides base mesh")
	quit(failures)
