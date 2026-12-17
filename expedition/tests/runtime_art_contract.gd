extends SceneTree

var failures := 0

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures+=1

func translucent_perimeter(image: Image) -> float:
	var hits := 0
	var total := 0
	var width := image.get_width()
	var height := image.get_height()
	for x in width:
		hits += int(image.get_pixel(x,0).a < 0.05)
		hits += int(image.get_pixel(x,height-1).a < 0.05)
		total += 2
	for y in height:
		hits += int(image.get_pixel(0,y).a < 0.05)
		hits += int(image.get_pixel(width-1,y).a < 0.05)
		total += 2
	return float(hits)/float(total)

func _initialize() -> void:
	call_deferred("check_game")

func check_game() -> void:
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	var skin: Variant = game.get("runtime_skin")
	check(skin!=null,"actual main scene exposes runtime skin")
	if skin!=null:
		for key in ["arena","shadow","boss","falcon","whale"]:
			var tex = skin.get(key) as Texture2D
			var required: bool = key=="arena" or key=="shadow"
			if tex==null and not required:
				print("NOT LOADED optional ",key)
				continue
			check(tex!=null,"actual main scene loaded "+key)
			if tex==null:
				continue
			var img: Image = tex.get_image()
			check(img!=null and not img.is_empty(),"non-empty imported image "+key+ " " + str(tex.get_size()))
			if key!="arena" and img!=null:
				if img.is_compressed():
					img.decompress()
				var alpha_edge := translucent_perimeter(img)
				check(alpha_edge>=.98,"%s perimeter alpha clear %.4f" % [key,alpha_edge])
	print("ART_RESOURCE_FAILURES=%d" % failures)
	quit(0 if failures==0 else 1)
