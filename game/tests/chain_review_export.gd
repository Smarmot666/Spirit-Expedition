extends SceneTree
const Review = preload("../domain/chain_review.gd")

func _initialize():
	var data = {}
	for hp in [500,85,40]:
		for mode in 4:
			data["%d-%d"%[hp,mode]] = Review.example(mode&1,mode&2,hp)
	var output = FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
	output.store_string("const samples = "+JSON.stringify(data)+";\n")
	output.close()
	quit()
