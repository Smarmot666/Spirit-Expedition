extends SceneTree
# 只在测试脚本内拦截绘制调用。主场景负责战斗、布局、贴图、文字与所有逐帧状态。
func _initialize():
	call_deferred("run")

func run():
	var out=OS.get_environment("SPIRIT_CAPTURE")
	if out.is_empty():
		quit(2)
		return
	var program=GDScript.new()
	var code=FileAccess.get_file_as_string("res://main.gd")
	var feedback=FileAccess.get_file_as_string("res://hit_feedback.gd")
	code=code.replace("HitFeedback.draw_damage_badge(self,","damage_badge(")
	code+="\n"+feedback.substr(feedback.find("const BADGE")).replace("static func draw_damage_badge(canvas: CanvasItem, ","func damage_badge(").replace("canvas.draw_","draw_")
	code=code.replace("func _draw():","func paint():")
	for op in ["arc","circle","colored_polygon","line","polygon","polyline","rect","set_transform","set_transform_matrix","string","texture_rect","texture_rect_region"]:
		code=code.replace("draw_"+op+"(","paint_"+op+"(")
		code+="\nfunc paint_"+op+"(...args):\n\tlog_call('"+op+"',args)\n"
	code+="""
var commands=[]
var tex_ids={}
func log_call(op,args):
	var entry=[op]
	for v in args:
		if v is Vector2:entry.append([v.x,v.y])
		elif v is Transform2D:entry.append([v.x.x,v.x.y,v.y.x,v.y.y,v.origin.x,v.origin.y])
		elif v is Color:entry.append("#"+v.to_html())
		elif v is Rect2:entry.append([v.position.x,v.position.y,v.size.x,v.size.y])
		elif v is PackedVector2Array:
			var pts=[]
			for p in v:pts.append([p.x,p.y])
			entry.append(pts)
		elif v is PackedColorArray:entry.append("#"+v[0].to_html())
		elif v is Texture2D:
			if not tex_ids.has(v):
				var key=str(tex_ids.size())+".png"
				v.get_image().save_png(OS.get_environment("SPIRIT_CAPTURE")+"/"+key)
				tex_ids[v]=key
			entry.append(tex_ids[v])
		elif v is Font:entry.append(null)
		else:entry.append(v)
	commands.append(entry)
"""
	program.source_code=code
	if program.reload()!=OK:
		quit(1)
		return
	var g=program.new()
	root.add_child(g)
	g.set_process(false)
	var file=FileAccess.open(out+"/frames.jsonl",FileAccess.WRITE)
	g.start(42)
	g.act("motions")
	for bank in ["baseform","evoform"]:
		g.act(bank)
		for m in 4:
			g.act("clip"+str(m))
			for j in 42:
				g._process([.8*2,.46*3,1.1,1.45][m]/42)
				g.commands.clear()
				g.paint()
				file.store_line(JSON.stringify(g.commands))
	g.act("exitmotion")
	for multi in [true]:
		g.start(42)
		g.clock=0
		if multi:
			g.day=3
			g.camp()
			for k in [1,2,5]:g.party.append(g.pet(k))
		for i in (216 if multi else 218):
			if i==23:g.act("fight")
			g._process(1.0/30)
			g.commands.clear()
			g.paint()
			file.store_line(JSON.stringify(g.commands))
		print("CAPTURE ",multi," ",g.phase," ",g.foes[0].hp)
	file.close()
	quit()
