extends SceneTree

# 无窗口检查实际资源和站位。仅导出底图、角色和静态血条，不替代图形端验收。
func _initialize():
	call_deferred("run")

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	for full in [false,true]:
		g.start(42)
		if full:
			g.day=5
			g.camp()
			for k in [1,2,3]:g.party.append(g.pet(k))
			for p in g.party:
				p.lv=3
				p.evo=true
		for stage in ["camp","fight"]:
			if stage=="fight":g.act("fight")
			var bg=g.runtime_skin.arena.get_image().duplicate()
			bg.convert(Image.FORMAT_RGBA8)
			bg.resize(1280,int(g.field_height()),Image.INTERPOLATE_NEAREST)
			var rects=[]
			for p in g.foes+g.party:
				var tex=g.art_for(p)
				var foot=Vector2i(g.visual_anchor(g.loc(p)))-Vector2i(0,76)
				var extent=Vector2i(g.sprite_extent(p,tex))
				var at=foot-Vector2i(extent.x/2,extent.y)
				if not p.has("boss") and (p.k==1 or (p.k==4 and p.evo)):at.y-=11
				var rect=Rect2i(at,extent)
				if not Rect2i(Vector2i.ZERO,bg.get_size()).encloses(rect) or foot.y+39>=bg.get_height():
					printerr("Outside field ",rect)
					quit(1)
					return
				for prev in rects:
					if rect.intersects(prev):
						printerr("Overlap ",rect,prev)
						quit(1)
						return
				rects.append(rect)
				var sprite=tex.get_image().duplicate()
				sprite.convert(Image.FORMAT_RGBA8)
				sprite.resize(extent.x,extent.y,Image.INTERPOLATE_NEAREST)
				bg.blend_rect(sprite,Rect2i(Vector2i.ZERO,extent),at)
				bg.fill_rect(Rect2i(foot.x-49,foot.y+12,98,11),Color("10121f"))
				bg.fill_rect(Rect2i(foot.x-47,foot.y+14,94,7),Color("ff455d" if p.has("boss") else "40e7a3"))
			print("PASS ",stage," ",rects.size()," units")
			var path=OS.get_environment("SPIRIT_STILLS")
			if path and stage=="fight":
				if bg.save_png(path.path_join("full.png" if full else "first.png"))!=OK:
					quit(1)
					return
	quit(0)
