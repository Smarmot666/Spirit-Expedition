extends SceneTree
const Review = preload("../domain/chain_review.gd")
var failures = 0

func check(ok, title):
	if not ok:
		printerr("FAIL ",title)
		failures += 1

func _initialize():
	var events = [
		{"tick":7,"type":"hit","from":1,"to":4,"damage":35,"hp":180},
		{"tick":7,"type":"conduct","from":1,"to":4,"damage":130,"hp":50},
		{"tick":7,"type":"arc","from":1,"via":4,"to":5,"damage":33,"hp":42},
		{"tick":7,"type":"arc","from":1,"via":4,"to":6,"damage":8,"hp":0},
		{"tick":7,"type":"arc","from":2,"via":4,"to":7,"damage":9,"hp":0},
		{"tick":7,"type":"flare","from":2,"to":7,"damage":5,"hp":0},
		{"tick":8,"type":"arc","from":1,"via":4,"to":6,"damage":20,"hp":1}]
	var before = events.duplicate(true)
	var groups = Review.collect(events)
	check(groups.size()==2,"separate simultaneous reactions")
	if groups.size()==2:
		check(groups[0].total==171 and groups[0].targets.size()==3,"actual HP loss only")
		check(groups[1].total==5,"no cross-event leakage")
	check(events==before,"read-only")
	check(Review.collect([]).is_empty(),"empty")
	for key in ["conduct","flare","nova"]:
		var hit = events[1].duplicate()
		hit.type = key
		check(Review.collect([hit]).size()==1,key)
	var clipped = Review.example(true,true,40)
	check(clipped.primary==40 and clipped.echo_gain==0,"overkill")
	check(Review.example(true,true,500).total==229,"enhanced")
	check(Review.example(false,false,500).total==98,"plain")
	print("FAILURES=",failures)
	quit(1 if failures else 0)
