extends SceneTree

var failed=0
func check(ok,label):
	if not ok:
		printerr("FAIL ",label)
		failed+=1
	else:print("PASS ",label)

func _initialize():
	call_deferred("verify")

func verify():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	if g.model==null:
		g.model=load("res://candle.gd").new()
		g.add_child(g.model)
	g.start(42)
	var m=g.model
	var snapshot=[g.rng.state,g.gold,g.party.duplicate(true)]
	g.clock=.2
	g.update_pose()
	var tail=m.tail.rotation.y
	var head=m.skull.rotation.z
	var feet=m.limbs.map(func(leg):return leg[0].global_transform)
	g.clock=1.4
	g.update_pose()
	check(m.tail.rotation.y!=tail and m.skull.rotation.z!=head,"idle motion")
	check(m.limbs.size()==4 and feet==m.limbs.map(func(leg):return leg[0].global_transform),"feet planted")
	g.inspect_pet=true
	g.spin=1.75
	g.demo_start=g.clock-.36
	g.update_pose()
	check(is_equal_approx(m.root3.rotation.y,1.75) or is_equal_approx(m.root3.basis.x.dot(Vector3.RIGHT),cos(1.75)),"rotation")
	check(m.torso.rotation.z<-.1 and m.limbs[0][0].rotation.z<-.5,"preview attack")
	g.demo_hit=true
	g.update_pose()
	check(m.torso.rotation.z>.1 and m.eyes[0].scale.y<.4,"preview impact")
	check(snapshot==[g.rng.state,g.gold,g.party],"preview isolated")
	g.inspect_pet=false
	g.act("fight")
	g.turn()
	g.delay=.58-.14
	g.update_pose()
	check(m.torso.rotation.z<-.08,"battle attack")
	g.turn()
	g.delay=.58-.25
	g.update_pose()
	check(m.torso.rotation.z>.1,"battle recoil")
	g.start(42)
	g.act("train0")
	g.act("skills")
	g.act("train0")
	g.act("train0")
	g.update_pose()
	check(g.owned(0).evo and m.render_target_update_mode==SubViewport.UPDATE_DISABLED,"evolved fallback")
	g.start(42)
	g.update_pose()
	check(m.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"restart")
	# 在取景边缘抽检 24 个角度、三种姿势和不同的呼吸相位。
	inspect_bounds(m)
	quit(failed)

func inspect_bounds(m):
	var meshes=m.find_children("*","MeshInstance3D",true,false)
	var lo=Vector2(99,99)
	var hi=Vector2(-99,-99)
	for i in 144:
		m.pose(i*.123,1 if i%3==1 else 0,1 if i%3==2 else 0,i*TAU/24)
		for obj in meshes:
			var bb=obj.get_aabb()
			for n in 8:
				var p=m.project(obj.to_global(bb.get_endpoint(n)))
				lo=lo.min(p)
				hi=hi.max(p)
	print("BOUNDS ",lo," ",hi)
	check(not meshes.is_empty() and lo.x>0 and lo.y>0 and hi.x<1 and hi.y<1,"camera margins")
