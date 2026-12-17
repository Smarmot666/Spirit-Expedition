extends RefCounted
# 奇数行偏移六角格。每秒 30 个模拟步，渲染帧和倍速只决定推进多少步。
const HZ=30
const ROLES=["战士","法师","刺客","辅助","射手","坦克"]
const RANGE=[1,4,1,3,4,1]
const PERIOD=[35,40,29,42,33,44]
const MOVE=[10,13,7,12,10,12]
const HOME=[Vector2i(2,3),Vector2i(1,3),Vector2i(4,3),Vector2i(5,3)]
const AWAY=[Vector2i(4,0),Vector2i(5,0),Vector2i(2,0)]
const ACTIONS=["","水球","雷爪","霜华","羽箭","岩甲撞击"]
var units=[]
var impacts=[]
var log=[]
var tick=0
var bank=0.0
var ending=-1
var ultimate=-100

func _init(game):
	for p in game.party+game.foes:
		var enemy=p.has("boss")
		var cell=AWAY[game.foes.find(p)] if enemy else HOME[game.party.find(p)]
		if units.is_empty() and game.party.size()>1:cell=Vector2i(2,2)
		units.append({pet=p,enemy=enemy,id=units.size(),cell=cell,dest=cell,gait=0,move_at=0,
			travel=13 if enemy else MOVE[p.k],reach=1 if enemy else RANGE[p.k],
			period=(36 if p.get("boss",false) else 43) if enemy else PERIOD[p.k],
			target=-1,ready=6,cast=-1,contact=-1,last_end=-1,due=-1,skill=-1,hit_at=-99,down=-1,frozen=0,
			facing=-1 if enemy else 1,source=cell,skill_name=""})

static func screen(cell):
	return Vector2(167+145*cell.x+72*(cell.y%2),218+76*cell.y)

static func dist(a,b):
	var x=a.x-(a.y>>1)-b.x+(b.y>>1)
	var y=a.y-b.y
	return maxi(absi(x+y),maxi(absi(x),absi(y)))

func position(a):
	var point=screen(a.cell).lerp(screen(a.dest),smoothstep(0,a.travel,(a.down if a.down>=0 else tick)-a.move_at))
	if units.size()==2:point.x+=34 if a.enemy else -34
	return point

func reserve():
	var blocked={}
	for a in units:
		if a.pet.hp>0:
			blocked[a.cell]=true
			blocked[a.dest]=true
	return blocked

# 寻找能攻击目标的最近空格。锁住起点和终点，避免对穿与抢格。
func path(a,q,blocked):
	var queue=[a.cell]
	var first={a.cell:a.cell}
	while not queue.is_empty():
		var at=queue.pop_front()
		if dist(at,q.dest)<=a.reach:return first[at]
		var choices=[]
		for dir in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN,Vector2i(-1+2*(at.y%2),1),Vector2i(-1+2*(at.y%2),-1)]:
			var cell=at+dir
			if cell.x<0 or cell.x>=7 or cell.y<0 or cell.y>=4:continue
			if blocked.has(cell) or first.has(cell):continue
			first[cell]=cell if at==a.cell else first[at]
			choices.append(cell)
		choices.sort_custom(func(x,y):return dist(x,q.dest)*1000+screen(x).distance_to(screen(q.dest))<dist(y,q.dest)*1000+screen(y).distance_to(screen(q.dest)))
		queue.append_array(choices)
	return null

func acquire(a):
	var best=999
	var chosen=-1
	var blocked=reserve()
	for q in units:
		if q.enemy==a.enemy or q.pet.hp<=0:continue
		var score=dist(a.cell,q.dest)*10
		if not a.enemy and a.pet.k==2:score+=q.cell.y*13+int(q.pet.get("boss",false))*16
		if a.target==q.id:score-=5
		if score>=best:continue
		if dist(a.cell,q.dest)>a.reach and path(a,q,blocked)==null:continue
		best=score
		chosen=q.id
	return chosen

func begin(game,a,q):
	a.cast=tick
	a.source=a.cell
	a.skill=-1
	a.skill_name="暗影扑击" if a.enemy else ACTIONS[a.pet.k]
	if not a.enemy and a.pet.k==0:
		a.skill=game.kit.select_skill(a.pet,q.pet)
		a.skill_name="火焰撕咬" if a.skill==7 else game.Skills.NAMES[a.skill]
		if a.skill==6:ultimate=tick
	a.due=tick+(15 if a.skill in [0,1,6] else 10 if a.reach>1 else 7)
	a.contact=a.due
	a.last_end=a.due+9
	a.ready=tick+a.period

func step(game):
	tick+=1
	impacts=impacts.filter(func(e):return tick-e.time<15)
	if ending>=0:return
	for k in game.kit.cooldown:game.kit.cooldown[k]=maxi(0,game.kit.cooldown[k]-1)
	for a in units:
		if a.pet.hp>0 and a.cell!=a.dest and tick-a.move_at>=a.travel:a.cell=a.dest
	# 同步推进，先收集本步已出手的行动，同步命中时按稳定编号结算。
	var due=[]
	for a in units:
		if a.pet.hp<=0:continue
		if a.pet.get("skip",false):
			a.pet.skip=false
			a.frozen=tick+30
			a.due=-1
			a.cast=-1
		if a.frozen>tick or a.cell!=a.dest:continue
		if a.due>=0:
			if tick>=a.due:
				a.due=-1
				if units[a.target].pet.hp>0:due.append(a)
				else:a.ready=tick
			continue
		a.target=acquire(a)
		if a.target<0:continue
		var q=units[a.target]
		var dx=position(q).x-position(a).x
		if absf(dx)>1:a.facing=1 if dx>0 else -1
		if dist(a.cell,q.dest)>a.reach:
			var next=path(a,q,reserve())
			if next!=null:
				a.dest=next
				a.gait=1 if a.travel<=8 or dist(a.cell,q.dest)>a.reach+1 else 0
				a.move_at=tick
			continue
		if tick>=a.ready:begin(game,a,q)
	for a in due:
		var q=units[a.target]
		if q.pet.hp<=0:
			a.ready=tick+1
			continue
		if dist(a.cell,q.dest)>a.reach:
			a.ready=tick+1
			continue
		game.resolve_action(a.pet,q.pet,a.skill)
		log.append([tick,a.id,a.skill_name,a.cell,q.id,q.cell,q.pet.hp])
		for f in game.fx:
			for victim in units:
				if game.loc(victim.pet)!=f[1]:continue
				victim.hit_at=tick
				if victim.pet.hp<=0 and victim.down<0:victim.down=tick
				impacts.append({time=tick,at=position(victim),loss=f[2],source=position(a),
					tone=game.fx_color(f),label=game.chain_label if victim.id==q.id else "",slot=victim.id})
		if not game.chain_label.is_empty():
			game.note="  ·  ".join([a.skill_name,game.chain_label,"伤害 "+str(game.fx.back()[2])])
		elif a.skill==7:game.note=game.note.replace("火花","火焰撕咬")
	game.finish_battle()
	if tick>=HZ*90 and game.phase=="fight":
		game.phase="lose"
		game.note="战斗超时"
	if game.phase!="fight":
		ending=tick
		game.result_feedback_left=.48

func advance(game,delta):
	bank+=delta*HZ
	while bank>=.999999:
		bank-=1.0
		step(game)
		if ending>=0 and tick-ending>=16:
			bank=0.0
			break
