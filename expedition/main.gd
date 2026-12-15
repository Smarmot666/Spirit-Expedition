extends Node2D
const N=["烛尾兽","泡泡鲸","霆光貂","霜角鹿","赤羽隼","苔岩龟"]
const E=["烬冠龙","月海鲸","雷冕兽","冰川灵","焚天凰","森岳灵"]
const C=["ff8452","57cbea","ffda65","b9aaff","fa5870","65d7ab"]
const G=["回响","共振","余烬","冰锋","坚壁","猎手","丰收","龙魂"]
const D=["导电主伤翻倍","闪电波及全体","引爆额外 +32","碎冰额外 +30","全队生命 +36","全队攻击 +7","立刻获得 6 金","进化体攻击 +18"]
const T=["勇猛","坚韧","灵巧"]
const S=["点燃","潮湿","导电","碎冰","引爆","护盾"]
var phase="camp"
var party=[]
var foes=[]
var offers=[]
var gifts=[]
var choices=[]
var gold=10
var day=1
var clock=0.0
var delay=0.0
var speed=1
var cursor=0
var buttons=[]
var fx=[]
var note=""
var flash=0.0
var font=load("res://type.otf")
var rng=RandomNumberGenerator.new()
var run_seed=1
func _ready():
	start(randi()%99999)
func pet(k):
	return {k=k,lv=1,evo=false,trait_id=rng.randi_range(0,2),hp=1,cap=1}
func start(value):
	run_seed=value
	rng.seed=value
	party=[pet(0)]
	day=1
	gold=10
	gifts=[]
	camp()
func pick(pool):
	return pool.pop_at(rng.randi_range(0,pool.size()-1))
func roll():
	var pool=[0,1,2,3,4,5]
	offers=[]
	for i in 3: offers.append(pet(pick(pool)))
func camp():
	phase="camp"
	fx.clear()
	roll()
	foes=[]
	for i in (1 if day==1 else 2 if day<4 else 3):
		var boss=day==5 and i==0
		foes.append({k=5-i,hp=440 if boss else 44+day*27,atk=31 if boss else 8+day*3,boss=boss})
		foes.back().cap=foes.back().hp
	note="3 级免费进化   ·   前排先攻先承伤   ·   勇猛 +5 攻   坚韧 +28 血   灵巧 +0~10 攻"
func owned(k):
	for p in party:
		if p.k==k: return p
	return null
func power(p):
	return 15+5*(p.lv-1)+int(p.trait_id==0)*5+int(gifts.has(5))*7+int(p.evo)*(13+18*int(gifts.has(7)))
func health(p):
	return 65+p.lv*14+int(p.trait_id==1)*28+int(p.evo)*32+int(gifts.has(4))*36
func act(a):
	buttons.clear()
	var i=int(a.right(1))
	if a=="new": start(randi()%99999)
	elif a=="same": start(run_seed)
	elif a=="speed": speed=3 if speed==1 else 1
	elif a=="roll":
		gold-=1
		roll()
	elif a.begins_with("catch"):
		var p=offers.pop_at(i)
		var old=owned(p.k)
		if old:
			old.trait_id=p.trait_id
			note="性格更新为 "+T[p.trait_id]+"  ·  等级保留"
		else:
			party.append(p)
			note=N[p.k]+" 加入队伍"
		gold-=3
	elif a.begins_with("front"): party.push_front(party.pop_at(i))
	elif a.begins_with("train"):
		var p=party[i]
		if p.lv<3:
			gold-=2
			p.lv+=1
		else:
			p.evo=true
			note=N[p.k]+"   →   "+E[p.k]+"    进化完成"
			flash=0.65
	elif a=="fight":
		for p in party:
			p.cap=health(p)
			p.hp=p.cap
		phase="fight"
		cursor=0
		delay=0
	elif a.begins_with("gift"):
		gifts.append(choices[i])
		gold+=6+(6 if choices[i]==6 else 0)
		day+=1
		camp()
func first(team):
	for p in team:
		if p.hp>0:return p
	return null
func loc(p):
	if p.has("boss"):return Vector2(805+foes.find(p)*144,354-foes.find(p)%2*58)
	return Vector2(505-party.find(p)*131,354-party.find(p)%2*58)
func hit(p,q,dmg):
	var loss=min(q.hp,dmg)
	q.hp-=loss
	fx.append([loc(p),loc(q),loss,Color(C[p.k])])
	return loss
func turn():
	fx=[]
	var all=party+foes
	var p=all[cursor%all.size()]
	cursor+=1
	if p.hp<=0:return turn()
	if p.has("boss"):
		if p.get("skip",false):
			p.skip=false
			note="冻结  ·  敌人跳过本次行动"
			return
		var q=first(party)
		var loss=hit(p,q,max(1,p.atk-5*int(owned(5)!=null)))
		note="暗影冲击   ·   "+N[q.k]+" 受到 "+str(loss)+" 点伤害"
	else:
		var q=first(foes)
		var dmg=power(p)
		var label=S[p.k]
		var total=0
		if p.trait_id==2: dmg+=rng.randi_range(0,10)
		if p.k==1:q.wet=true
		if p.k==0:q.burn=true
		if p.k==4 and q.get("burn",false):
			dmg+=32+32*int(gifts.has(2))
			q.burn=false
			label="烈焰引爆"
		if p.k==3 and q.get("wet",false):
			dmg+=24+30*int(gifts.has(3))
			q.skip=true
			label="碎冰 · 冻结"
		if p.k==2 and q.get("wet",false):
			dmg+=28*(2 if gifts.has(0) else 1)
			label="潮湿 × 导电"
			for t in foes:
				if t!=q and t.hp>0:
					total+=hit(p,t,14)
					if not gifts.has(1): break
		total+=hit(p,q,dmg)
		note=(E[p.k] if p.evo else N[p.k])+"   /   "+label+"     × "+str(fx.size())+"    实际扣血  "+str(total)
	if not first(party): phase="lose"
	elif not first(foes):
		phase="win" if day==5 else "reward"
		var pool=[]
		for j in 8:
			if not gifts.has(j):pool.append(j)
		choices=[pick(pool),pick(pool),pick(pool)]
func _process(dt):
	clock+=dt
	flash=max(0,flash-dt)
	delay-=dt*speed
	if phase=="fight" and delay<=0:
		turn()
		delay=0.58
	queue_redraw()
const ink=Color("101b28")
const gold_c=Color("ffd788")
const pale=Color("e8f1ed")
const dim=Color("94abba")
func box(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)
func txt(x,y,s,size=18,c=pale):
	draw_string(font,Vector2(x,y),str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)
func poly(coords,c):
	var points=PackedVector2Array()
	for i in range(0,coords.size(),2):points.append(Vector2(coords[i],coords[i+1]))
	if Geometry2D.triangulate_polygon(points).is_empty():
		points=Geometry2D.convex_hull(points)
		points.resize(points.size()-1)
	draw_colored_polygon(points,c)
func btn(x,y,w,label,key,active=true,bright=false):
	var rect=Rect2(x,y,w,39)
	var hover=rect.has_point(get_local_mouse_position())
	var col=gold_c if bright else Color("305263")
	if active:buttons.append([rect,key])
	draw_rect(rect,col.lightened(.22) if active and hover else col if active else Color("1a2835"))
	draw_rect(rect,gold_c if active and hover else Color("57707a"),false,1)
	draw_string(font,Vector2(x,y+26),label,HORIZONTAL_ALIGNMENT_CENTER,w,17,ink if bright and active else pale if active else dim)
func _input(e):
	if e is InputEventMouseButton and e.pressed and e.button_index==1:
		for b in buttons:
			if b[0].has_point(e.position):
				act(b[1])
				return
func valley():
	for i in 80:box(0,i*4,1280,4,Color("456586").lerp(Color("ffc79a"),i/80.0))
	for r in [95,68,46]:draw_circle(Vector2(636,177),r,Color(1,.86,.59,.13))
	draw_circle(Vector2(636,177),38,Color("fff1ba"))
	for j in 3:
		var col=[Color("827996"),Color("455875"),Color("223e54")][j]
		for i in 12:
			var x=i*124-65+j*41
			var y=115+j*54+sin(i*7.3+j)*36+95*exp(-pow((x-640.0)/213,2))
			y=min(y,248)
			poly([x-193,346,x,y,x+40,y+45,x+58,y+43,x+195,346],col)
			poly([x,y,x+40,y+45,x+58,y+43,x+126,310],col.lightened(.078))
	for i in 26:
		var x=i*53
		if x>370 and x<915:continue
		var h=45+abs(sin(i*9))*104
		for j in 3:
			var y=294-h+j*h*.23
			poly([x,y,x-18-j*6,y+h*.55,x+18+j*6,y+h*.55],Color("142d40"))
	poly([0,321,255,252,1025,252,1280,321,1280,480,0,480],Color("314e57"))
	for i in 7:draw_line(Vector2(0,268+i*28),Vector2(1280,268+i*28),Color("43616a"),1)
	for i in 13:draw_line(Vector2(i*85+130,252),Vector2(i*142-210,460),Color("45616a"),1)
	for r in [66,72]:
		draw_set_transform(Vector2(640,338),0,Vector2(1,.44))
		draw_arc(Vector2.ZERO,r,0,TAU,60,Color("b59868"),2)
	draw_set_transform(Vector2.ZERO)
	for i in 54:draw_circle(Vector2(fmod(i*147+clock*9,1280),410-fmod(i*67+clock*13,300)),1.6,Color(1,.85,.55,.54))
func beast(p):
	var pos=loc(p)
	var enemy=p.has("boss")
	var big=p.get("evo",false) or p.get("boss",false)
	var c=Color(C[p.k]) if not enemy else Color("bd78bd")
	var v=1.24 if big else .91
	if p.hp<=0:return
	draw_set_transform(pos,0,Vector2(v,.26*v))
	draw_circle(Vector2.ZERO,51,Color(0,0,0,.4))
	var bob=sin(clock*3+pos.x)*3
	var jump=0.0
	for f in fx:
		if delay>0 and f[0]==pos:jump=sin(delay*PI/.58)*36
		if delay>.33 and f[1]==pos:c=Color.WHITE
	draw_set_transform(pos+Vector2(-jump if enemy else jump,bob-jump*.42),0,Vector2(-v if enemy else v,v))
	var dark=c.darkened(.52)
	if big or p.k==4:
		poly([-18,-34,-68,-119+bob*3,-22,-94,-4,-61,0,-26],dark)
		poly([-13,-39,-81,-98+bob*3,-64,-55,-80,-48,-30,-29],c)
		poly([-13,-39,-81,-98+bob*3,-44,-54],c.lightened(.4))
	if p.k==1:
		poly([-22,-32,-78,-66,-64,-36,-83,-13],c)
		draw_circle(Vector2(-10,-83+bob),6,c)
	else:
		poly([-12,-23,-53,-12,-77,-37,-70,-68+bob,-57,-42,-44,-55,-43,-31],c)
		poly([-53,-12,-77,-37,-70,-68+bob,-64,-37],gold_c)
		for x in [-25,10]:poly([x,-33,x+17,-25,x+7,0,x-7,0],dark)
	poly([-42,-28,-27,-54,8,-61,29,-31,10,-10,-23,-12],dark)
	poly([-42,-28,-27,-54,8,-61,21,-37,-19,-25],c)
	poly([-27,-54,8,-61,-12,-41],c.lightened(.45))
	if p.k==5:poly([-49,-28,-35,-68,-8,-82,12,-65,18,-31,-16,-18],Color("263950"))
	if p.k!=1:
		poly([7,-51,-18,-91,23,-68,35,-91,39,-55],c)
		if p.k==3 or big:poly([13,-59,0,-112,14,-91,24,-117,27,-60],gold_c)
		if p.k==2:poly([4,-55,-42,-84,-25,-62,-46,-59,7,-41],gold_c)
	poly([-2,-53,17,-72,39,-65,49,-50,62,-46,39,-27,14,-29],c)
	poly([14,-29,34,-41,62,-46,39,-27],Color("ffdfae"))
	poly([20,-58,43,-53,32,-45,24,-48],ink)
	draw_circle(Vector2(34,-51),2.8,Color.WHITE)
	draw_set_transform(Vector2.ZERO)
	var x=pos.x-51
	box(x,pos.y+11,102,6,ink)
	box(x,pos.y+11,102.0*p.hp/p.cap,6,Color("ff827d") if enemy else Color("7de6be"))
	txt(x,pos.y+37,("夜魇王" if p.get("boss",false) else "影兽" if enemy else E[p.k] if big else N[p.k])+" "+str(p.hp),15)
func _draw():
	buttons.clear()
	valley()
	box(0,0,1280,76,ink)
	txt(30,47,"幻 灵 远 征",26,gold_c)
	txt(208,45,"暮光山谷    /    第 "+str(day)+" 天",19)
	for i in 5:
		draw_circle(Vector2(486+i*56,37),10 if i+1==day else 6,gold_c if i<day else dim)
		if i<4:box(497+i*56,36,34,2,dim)
	txt(852,45,"种子  "+str(run_seed),16,dim)
	txt(1045,47,"金币   "+str(gold),22,gold_c)
	btn(1172,19,82,str(speed)+" 倍速","speed")
	for p in party:
		if phase=="camp":
			p.hp=health(p)
			p.cap=p.hp
		beast(p)
	for p in foes:beast(p)
	if phase=="fight" and delay>0:
		for f in fx:
			var a=f[0]-Vector2(0,45)
			var b=f[1]-Vector2(0,45)
			var end=a.lerp(b,min(1,(.58-delay)*6))
			draw_line(a,end,Color(f[3],.32),13,true)
			draw_line(a,end,f[3],4,true)
			draw_circle(end,8,pale)
			txt(b.x-26,b.y-55+delay*60,"-"+str(f[2]),29,gold_c)
	box(0,413,1280,307,ink)
	txt(32,446,note,19,gold_c)
	for i in gifts.size():txt(915+i*85,446,"◆ "+G[gifts[i]],16,gold_c)
	if phase=="camp":
		txt(32,496,"荒野邂逅   /   每日刷新",21)
		btn(369,468,115,"刷新  1 金","roll",gold>0)
		txt(536,496,"出战队伍   "+str(party.size())+" / 4",21)
		btn(1022,466,225,"挑战夜魇王  →" if day==5 else "开始战斗  →","fight",true,true)
		for i in offers.size():
			var p=offers[i]
			var y=515+i*61
			box(32,y,452,55,Color("1d3040"))
			box(32,y,4,55,Color(C[p.k]))
			txt(48,y+23,N[p.k]+" · "+T[p.trait_id],17,Color(C[p.k]))
			txt(48,y+45,["点燃目标，为赤羽隼蓄势","施加潮湿，配合雷与冰","潮湿时导电并弹射","潮湿时碎冰并冻结","引爆点燃，额外伤害 32","全队受击减伤 5"][p.k],15,dim)
			btn(333,y+8,141,"换性格  3 金" if owned(p.k) else "捕捉  3 金","catch"+str(i),gold>=3 and (party.size()<4 or owned(p.k)!=null))
		for i in 4:
			var y=515+i*48
			box(535,y,712,44,Color("1b2c3b"))
			if i>=party.size():
				txt(552,y+28,"＋    等待幻灵加入",16,dim)
				continue
			var p=party[i]
			txt(550,y+29,(E[p.k] if p.evo else N[p.k])+"   Lv."+str(p.lv)+"   "+T[p.trait_id]+"   "+S[p.k]+"   攻 "+str(power(p)),17,Color(C[p.k]))
			btn(966,y+2,96,"前排" if i==0 else "调前排","front"+str(i),i>0)
			btn(1070,y+2,170,"已进化" if p.evo else "进化" if p.lv==3 else "训练  2 金","train"+str(i),not p.evo and (p.lv==3 or gold>=2),p.lv==3)
	else:
		txt(45,520,{"fight":"自动战斗中","reward":"胜利   /   选择一份祝福，次日获得 6 金","win":"远征成功   /   夜魇王已倒下","lose":"队伍倒下了   /   调整阵容再试一次"}[phase],26)
		if phase=="reward":
			for i in 3:
				var k=choices[i]
				btn(45+402*i,558,380,G[k]+"   ·   "+D[k],"gift"+str(i),true,true)
		elif phase=="fight":
			for i in party.size():
				var p=party[i]
				txt(47+i*302,596,N[p.k]+"   "+S[p.k]+"   "+str(p.hp)+" / "+str(p.cap),19,Color(C[p.k]))
		else:
			btn(45,562,200,"重玩同一种子","same")
			btn(260,562,200,"新的远征","new",true,true)
		txt(45,670,"泡泡鲸 → 霆光貂 / 霜角鹿     ·     烛尾兽 → 赤羽隼     ·     同伴按队伍顺序出手",18,dim)
	if flash>0:box(0,0,1280,720,Color(1,.83,.5,flash))
