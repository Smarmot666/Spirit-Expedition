extends Node2D
const N=["烛尾兽","泡泡鲸","霆光貂","霜角鹿","赤羽隼","苔岩龟"]
const E=["烬冠龙","月海鲸","雷冕兽","冰川灵","焚天凰","森岳灵"]
const C=["ff8452","57cbea","ffda65","b9aaff","fa5870","65d7ab"]
const G=["回响","共振","余烬","冰锋","坚壁","猎手","丰收","龙魂"]
const D=["导电主伤翻倍","闪电波及全体","引爆额外 +32","碎冰额外 +30","全队生命 +36","全队攻击 +7","立刻获得 6 金","进化体攻击 +18"]
const T=["勇猛","坚韧","灵巧"]
const S=["点燃","潮湿","导电","碎冰","引爆","护盾"]
const FIRE_BASE=preload("res://art_preview/base.png")
const FIRE_EVOLVED=preload("res://art_preview/evolved.png")
const EVOLUTION_FEEDBACK_SECONDS=0.78
const EVOLUTION_DISMISS_RECT=Rect2(330,88,54,37)
const Skills=preload("res://skills.gd")
var v5=true
var kit=Skills.new()
var draft=[]
var panel=false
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
var evolution_feedback_left=0.0
var result_feedback_left=0.0
var font=load("res://type.otf")
var rng=RandomNumberGenerator.new()
var run_seed=1
func _ready():
	runtime_skin.load_assets()
	start(randi()%99999)
func pet(k):
	return {k=k,lv=1,evo=false,trait_id=rng.randi_range(0,2),hp=1,cap=1}
func start(value):
	kit=Skills.new()
	draft=[]
	panel=false
	evolution_feedback_left=0.0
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
	if v5:
		for unit in party:unit.shield=0
	result_feedback_left=0.0
	phase="camp"
	fx.clear()
	roll()
	foes=[]
	for i in (1 if day==1 else 2 if day<4 else 3):
		var boss=day==5 and i==0
		foes.append({k=5-i,hp=440 if boss else 44+day*27,atk=31 if boss else 8+day*3,boss=boss})
		foes.back().cap=foes.back().hp
	note="训练 2 金   ·   3 级手动免费进化   ·   前排先攻先承伤"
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
	if v5 and a.begins_with("skill"):
		if phase!="camp":return
		if a=="skills":panel=not panel
		elif panel:
			if a.begins_with("skillpick") and i in draft:
				kit.learned.append(i)
				draft.clear()
			elif a.begins_with("skillset"):kit.equip(i,int(a.substr(8,1)))
			elif a=="skillpass" and owned(0).evo:kit.passive=1-kit.passive
		return
	if panel:return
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
			if v5 and p.k==0:
				if p.lv==2:
					draft=kit.candidates(run_seed)
					panel=not draft.is_empty()
				else:
					kit.learned.append(1)
					if not kit.manual:kit.slots[0]=1
		else:
			var first_fire_evolution = p.k==0 and not p.evo
			p.evo=true
			note=N[p.k]+"   →   "+E[p.k]+"    进化完成"
			if first_fire_evolution:
				if v5:kit.evolve()
				evolution_feedback_left=EVOLUTION_FEEDBACK_SECONDS
			elif p.k!=0:
				flash=0.65
	elif a=="fight":
		if v5:kit.reset()
		for p in party:
			if v5:p.shield=0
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
		var damage=max(1,p.atk-5*int(owned(5)!=null))
		var absorbed=min(q.get("shield",0),damage)
		if absorbed:q.shield-=absorbed
		var loss=hit(p,q,damage-absorbed)
		note="暗影冲击   ·   "+N[q.k]+" 受到 "+str(loss)+" 点伤害"
		if absorbed:note+="   ·   护盾吸收 "+str(absorbed)
	else:
		var q=first(foes)
		var dmg=power(p)
		var label=S[p.k]
		var total=0
		if p.trait_id==2: dmg+=rng.randi_range(0,10)
		if v5 and p.k==0:
			note=(E[0] if p.evo else N[0])+"   /   "+kit.cast(self,p,q,dmg)
		else:
			var bonus=0
			if p.k==1:q.wet=true
			if p.k==0:q.burn=true
			if p.k==4 and q.get("burn",false):
				bonus=32+32*int(gifts.has(2))
				dmg+=bonus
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
			var effective=bonus>0 and q.hp>dmg-bonus
			total+=hit(p,q,dmg)
			if v5 and effective:kit.spread(foes)
			note=(E[p.k] if p.evo else N[p.k])+"   /   "+label+"     × "+str(fx.size())+"    实际扣血  "+str(total)
			if v5 and bonus:note+="   引爆实扣 "+str(max(0,total-(dmg-bonus)))

	if not first(party):
		phase="lose"
		result_feedback_left=.48
	elif not first(foes):
		phase="win" if day==5 else "reward"
		result_feedback_left=.48
		var pool=[]
		for j in 8:
			if not gifts.has(j):pool.append(j)
		choices=[pick(pool),pick(pool),pick(pool)]
func _process(dt):
	clock+=dt
	flash=max(0,flash-dt)
	evolution_feedback_left=maxf(0.0,evolution_feedback_left-dt)
	delay-=dt*speed
	if result_feedback_left>0.0 and (fx.is_empty() or not BattlePresentation.active(BattlePresentation.elapsed(delay))):
		result_feedback_left=maxf(0.0,result_feedback_left-dt)
	if phase=="fight" and delay<=0:
		turn()
		delay=0.58
	queue_redraw()
const ink=Color("101b28")
const gold_c=Color("ffd788")
const pale=Color("e8f1ed")
const dim=Color("94abba")
const HitFeedback=preload("res://hit_feedback.gd")
const ArenaStage=preload("res://arena_stage.gd")
const BattlePresentation=preload("res://battle_presentation.gd")
const RuntimeSkin=preload("res://runtime_skin.gd")
var runtime_skin := RuntimeSkin.new()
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
	if panel and e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
		act("skills")
		return
	if evolution_feedback_left>0.0 and e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:
		evolution_feedback_left=0.0
		return
	if e is InputEventMouseButton and e.pressed and e.button_index==1:
		if not panel and evolution_feedback_left>0.0 and EVOLUTION_DISMISS_RECT.has_point(e.position):
			evolution_feedback_left=0.0
			return
		for b in buttons:
			if b[0].has_point(e.position):
				act(b[1])
				return
# 映射只服务绘制，不改 loc、战斗事件的坐标键或队伍顺序。
func visual_anchor(logical: Vector2) -> Vector2:
	if logical.x>=805.0:
		match roundi((logical.x-805.0)/144.0):
			0:return Vector2(762,216)
			1:return Vector2(910,197)
			2:return Vector2(436,199)
	else:
		match roundi((505.0-logical.x)/131.0):
			0:return Vector2(610,350)
			1:return Vector2(455,356)
			2:return Vector2(823,354)
			3:return Vector2(997,356)
	return logical

func presented_loss(position: Vector2, progress: float) -> int:
	if not BattlePresentation.active(progress):return 0
	var loss := 0
	for f in fx:
		if f[1]==position:loss+=int(f[2])
	return loss

func beast(p):
	var logical: Vector2=loc(p)
	var pos := visual_anchor(logical)
	var enemy=p.has("boss")
	var big=p.get("evo",false) or p.get("boss",false)
	var c=Color(C[p.k]) if not enemy else Color("bd78bd")
	var v=1.24 if big else .91
	var progress := BattlePresentation.elapsed(delay)
	var received := presented_loss(logical,progress)
	if p.hp<=0 and (received==0 or progress>BattlePresentation.IMPACT+.13):return
	var nudge := Vector2.ZERO
	var hit_whiten := BattlePresentation.tint(progress) if received>0 else 0.0
	if BattlePresentation.active(progress):
		var attacked := false
		for f in fx:
			if f[0]==logical and not attacked:
				nudge+=BattlePresentation.approach(pos,visual_anchor(f[1]),progress)
				attacked=true
			if f[1]==logical:
				nudge+=BattlePresentation.recoil(visual_anchor(f[0]),pos,progress)
	ArenaStage.contact(self,pos+nudge*.46,v,enemy)
	var bob=sin(clock*3+pos.x)*3
	var foot := pos+nudge+Vector2(0,bob-absf(nudge.x)*.12)
	if enemy and runtime_skin.draw_enemy(self,p.get("boss",false),foot,hit_whiten):return
	if not enemy and not big and runtime_skin.draw_ally(self,p.k,foot,hit_whiten):return
	if not enemy and p.k==0:
		# 演出只缩放显示用纹理，跳过或开战均不影响已完成进化。
		var cut: float = 1.0-evolution_feedback_left/EVOLUTION_FEEDBACK_SECONDS
		var showing_evolved: bool=big and cut>=.34
		var sprite: Texture2D=FIRE_EVOLVED if showing_evolved else FIRE_BASE
		var crop_top := 7.0 if showing_evolved else 0.0
		var region := Rect2(0.0,crop_top,sprite.get_width(),sprite.get_height()-crop_top)
		var height := 116.0 if showing_evolved else 76.0
		if evolution_feedback_left>0 and big:
			height*=lerpf(1.0,.48,smoothstep(0.0,.34,cut)) if not showing_evolved else lerpf(.43,1.0,smoothstep(.34,.83,cut))
			var cover := sin(clampf(cut,0.0,1.0)*PI)
			draw_set_transform(foot,0.0,Vector2(1.0,.31))
			draw_circle(Vector2.ZERO,40.0+cover*14.0,Color(1,.73,.33,.20*cover))
			draw_arc(Vector2.ZERO,47.0+cover*13.0,0,TAU,40,Color(1,.79,.44,.72*cover),3.0,true)
			draw_set_transform(Vector2.ZERO)
			draw_line(foot,foot-Vector2(0,100.0+cover*21.0),Color(1,.70,.26,.14*cover),18.0,true)
			for k in 8:
				var angle := TAU*float(k)/8.0+cut
				var spark := foot+Vector2(cos(angle)*62.0,sin(angle)*36.0)-Vector2(0,cut*65.0+16.0)
				draw_circle(spark,1.5+2.2*cover,Color(1,.82,.45,.78*cover))
		var size := Vector2(height*region.size.x/region.size.y,height)
		var bright := 1.0+1.65*hit_whiten
		draw_texture_rect_region(sprite,Rect2(foot-Vector2(size.x*.5,size.y),size),region,Color(bright,bright,bright))
		return
	c=c.lerp(Color.WHITE,hit_whiten)
	draw_set_transform(foot,0,Vector2(-v if enemy else v,v))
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
func beast_hud(p):
	var logical: Vector2=loc(p)
	var pos := visual_anchor(logical)
	var progress := BattlePresentation.elapsed(delay)
	var received := presented_loss(logical,progress)
	if p.hp<=0 and (received==0 or progress>BattlePresentation.IMPACT+.13):return
	var enemy=p.has("boss")
	var x=pos.x-51
	var shown := BattlePresentation.shown_hp(int(p.hp),received,progress)
	var bar := clampf(shown/float(p.cap),0.0,1.0)
	box(x-2,pos.y+9,106,11,ink)
	box(x,pos.y+11,102.0*bar,6,Color("ff827d") if enemy else Color("7de6be"))
	var after := clampf(float(p.hp)/float(p.cap),0.0,1.0)
	if bar>after and progress>=BattlePresentation.IMPACT:
		box(x+102.0*after,pos.y+11,102.0*(bar-after),6,Color("fff0c0"))
	# 深底随 HUD 统一置顶，亮色轮廓经过时仍能读出名字。
	box(x-2,pos.y+21,106,19,Color(ink,.87))
	txt(x+3,pos.y+36,("夜魇王" if p.get("boss",false) else "影兽" if enemy else E[p.k] if p.evo else N[p.k])+" "+str(roundi(shown)),15)
func draw_battle_feedback() -> void:
	var progress := BattlePresentation.elapsed(delay)
	if not BattlePresentation.active(progress):return
	for f in fx:
		var a: Vector2=visual_anchor(f[0])-Vector2(0,45)
		var b: Vector2=visual_anchor(f[1])-Vector2(0,45)
		var travel := smoothstep(.025,BattlePresentation.IMPACT,progress)
		if progress<BattlePresentation.IMPACT+.06:
			var opacity := 1.0-smoothstep(BattlePresentation.IMPACT,BattlePresentation.IMPACT+.06,progress)
			var head := a.lerp(b,travel)
			var tail := a.lerp(b,maxf(0.0,travel-.43))
			draw_line(tail,head,Color(f[3],.29*opacity),10,true)
			draw_line(tail,head,Color(f[3],.82*opacity),2.5,true)
		if progress>=BattlePresentation.IMPACT:
			var t := (progress-BattlePresentation.IMPACT)/(BattlePresentation.END-BattlePresentation.IMPACT)
			var halo := maxf(0.0,1.0-t*2.1)
			if halo>0:
				draw_circle(b,5.0+10.0*t,Color(1,.98,.83,.79*halo))
				draw_arc(b,9.0+30.0*t,0,TAU,24,Color(f[3],halo),2.5,true)
			HitFeedback.draw_damage_badge(self,font,b,int(f[2]),BattlePresentation.END-progress)
func draw_result_feedback() -> void:
	if result_feedback_left<=0.0:return
	# 末击演出先完成；阶段和祝福操作已可用，不受横幅影响。
	if not fx.is_empty() and BattlePresentation.active(BattlePresentation.elapsed(delay)):return
	var opacity := clampf(result_feedback_left/.16,0.0,1.0)
	var tone := Color("eba6a5") if phase=="lose" else gold_c
	var w := 244.0
	box(640-w*.5,143,w,51,Color(ink,opacity*.88))
	draw_rect(Rect2(640-w*.5,143,w,51),Color(tone,opacity),false,1.5)
	draw_string(font,Vector2(640-w*.5,176),"队伍倒下" if phase=="lose" else "胜利",HORIZONTAL_ALIGNMENT_CENTER,w,24,Color(tone,opacity))
func draw_evolution_feedback() -> void:
	if evolution_feedback_left<=0.0:return
	box(31,87,354,41,Color("182431"))
	draw_rect(Rect2(31,87,354,41),gold_c,false,1.5)
	txt(44,113,"烛尾兽  →  烬冠龙    进化完成",18,gold_c)
	draw_rect(EVOLUTION_DISMISS_RECT,Color("305263"))
	txt(338,113,"Esc ×",14)
func _draw():
	buttons.clear()
	if not runtime_skin.draw_arena(self):ArenaStage.scene(self,clock)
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
	# 先绘远排，最后统一绘制 HUD，不让前排形体盖住后排血条。
	var units=party+foes
	units.sort_custom(func(a,b):return visual_anchor(loc(a)).y<visual_anchor(loc(b)).y)
	for p in units:beast(p)
	for p in units:beast_hud(p)
	draw_battle_feedback()
	draw_result_feedback()
	# 面板从舞台分层；文案、操作与碰撞区留在原来的位置。
	box(0,413,1280,307,Color("111923"))
	box(0,413,1280,1,Color("5c675f"))
	box(0,414,1280,41,Color("192431"))
	txt(32,443,note,18,gold_c)
	for i in gifts.size():txt(915+i*85,443,"◆ "+G[gifts[i]],16,gold_c)
	if phase=="camp":
		box(24,462,470,239,Color("17232e"))
		box(522,462,736,239,Color("182631"))
		box(24,462,470,43,Color("1d3040"))
		box(522,462,736,43,Color("213745"))
		txt(37,491,"荒野邂逅",22,pale)
		txt(146,491,"每日刷新",15,dim)
		btn(369,468,115,"刷新  1 金","roll",gold>0)
		txt(537,491,"出战队伍",22,pale)
		txt(657,491,str(party.size())+" / 4",18,Color("8fc6b2"))
		if v5:btn(748,466,256,"待领悟   ·   三选一" if draft else "技能库   /   "+Skills.NAMES[kit.slots[0]],"skills",true,not draft.is_empty())
		btn(1022,466,225,"挑战夜魇王  →" if day==5 else "开始战斗  →","fight",true,true)
		for i in offers.size():
			var p=offers[i]
			var y=515+i*61
			var tint=Color(C[p.k])
			box(32,y,452,55,Color("223442"))
			draw_circle(Vector2(49,y+18),4,tint)
			txt(60,y+24,N[p.k]+" · "+T[p.trait_id],18,pale)
			txt(60,y+45,["点燃目标，为赤羽隼蓄势","施加潮湿，配合雷与冰","潮湿时导电并弹射","潮湿时碎冰并冻结","引爆点燃，额外伤害 32","全队受击减伤 5"][p.k],15,dim)
			btn(333,y+8,141,"换性格  3 金" if owned(p.k) else "捕捉  3 金","catch"+str(i),gold>=3 and (party.size()<4 or owned(p.k)!=null))
		for i in 4:
			var y=515+i*48
			if i>=party.size():
				draw_rect(Rect2(535,y,712,44),Color("364956"),false,1)
				txt(550,y+28,"＋   等待幻灵加入",15,dim)
				continue
			var p=party[i]
			var tint=Color(C[p.k])
			box(535,y,712,44,Color("294052") if i==0 else Color("223645"))
			box(535,y,3,44,tint)
			draw_circle(Vector2(558,y+22),10,Color(tint,.15))
			draw_circle(Vector2(558,y+22),3.5,tint)
			txt(575,y+28,E[p.k] if p.evo else N[p.k],19,pale)
			txt(691,y+28,"Lv."+str(p.lv)+"   "+T[p.trait_id]+"   "+S[p.k],16,dim)
			box(865,y+9,86,26,Color("1a2a36"))
			txt(876,y+27,"攻 "+str(power(p)),16,tint)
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
				var x=45+i*302
				var tint=Color(C[p.k])
				box(x,550,282,95,Color("1e303d"))
				box(x,550,3,95,tint)
				box(x+14,566,29,27,Color(tint,.20))
				txt(x+21,585,str(i+1),16,tint)
				txt(x+52,586,E[p.k] if p.evo else N[p.k],21,pale)
				txt(x+218,585,S[p.k],16,dim)
				txt(x+16,615,str(p.hp)+" / "+str(p.cap),16,dim)
				if v5:
					if p.k==0 and p.evo:txt(x+115,615,"能量 "+str(kit.energy)+"/2",15,gold_c)
					if p.shield:txt(x+195,615,"盾 "+str(p.shield),15,Color("87dcff"))
				box(x+16,625,250,6,Color("12202a"))
				box(x+16,625,250.0*clampf(float(p.hp)/maxf(1.0,float(p.cap)),0.0,1.0),6,tint)
		else:
			btn(45,562,200,"重玩同一种子","same")
			btn(260,562,200,"新的远征","new",true,true)
		txt(45,670,"泡泡鲸 → 霆光貂 / 霜角鹿     ·     烛尾兽 → 赤羽隼     ·     同伴按队伍顺序出手",18,dim)
	if flash>0:box(0,0,1280,720,Color(1,.83,.5,flash))
	draw_evolution_feedback()
	if panel:draw_skills()

func draw_skills():
	buttons.clear()
	box(0,0,1280,720,Color("08121edc"))
	box(148,74,984,572,Color("142330"))
	draw_rect(Rect2(148,74,984,572),Color("547481"),false,2)
	box(148,74,984,4,gold_c)
	var p=owned(0)
	var choosing=not draft.is_empty()
	txt(190,133,"领悟新技能   /   三选一" if choosing else "战前技能库",29,gold_c)
	txt(575,131,("烬冠龙" if p.evo else "烛尾兽")+"    Lv."+str(p.lv),20)
	btn(900,101,189,"稍后选择" if choosing else "返回营地","skills")
	if choosing:
		txt(192,178,"选择后收入技能库，本局有效。可自由换装，暂缓不会改变候选。",18,dim)
		for j in draft.size():
			var id=draft[j]
			var y=206+109*j
			box(190,y,900,97,Color("203645"))
			box(190,y,5,97,Color(["ff916b","6bd9c9","f6c980"][id-2]))
			txt(216,y+39,Skills.NAMES[id],24)
			txt(216,y+73,Skills.DESC[id],18,dim)
			btn(920,y+29,135,"领悟","skillpick"+str(id),true,true)
		txt(192,593,"主动技能释放后，接下来 3 次自身行动进入冷却。追焰需要队友或自己先点燃目标。",17,gold_c)
		return
	txt(190,178,"优先级    "+("焚烧领域（满 2 能量）   →   " if p.evo else "")+"主动一   →   "+("主动二   →   " if p.evo else "")+"普攻    /    冷却 3 次自身行动",17,dim)
	txt(190,219,"普攻   "+("吐息  ·  额外攻击第二目标" if p.evo else "火花  ·  点燃首敌"),17)
	txt(604,219,"被动   "+("传焰  ·  引爆后点燃第二存活敌人" if kit.passive else "余温  ·  首次点燃获得 6 护盾"),17)
	if p.evo:btn(979,193,110,"切换被动","skillpass")
	for j in kit.learned.size():
		var id=kit.learned[j]
		var y=250+j*69
		var on=id in kit.slots
		box(190,y,900,62,Color("294553") if on else Color("1c303e"))
		txt(211,y+38,Skills.NAMES[id],20,gold_c if on else pale)
		txt(363,y+38,Skills.DESC[id],17,dim)
		for index in kit.slots.size():
			var active=kit.slots[index]==id
			var valid=not active and (on or id>=2 or not p.evo or kit.slots[1-index]>=2)
			var title=("已装" if active else "装入")+("一" if index==0 else "二")
			btn(831+index*125,y+11,110,title,"skillset"+str(index)+str(id),valid,valid)
	txt(190,586,["训练至 2 级可领悟一项新技能。","训练至 3 级，获得炽焰冲撞并开放免费进化。","进化解锁第二主动、终极和新被动。","焚烧领域   /   全体 130% 并点燃。主动或普攻后获得 1 能量。"][3 if p.evo else p.lv-1],17,gold_c)
	txt(190,617,"冲撞系列仅可装备一个版本。点击另一槽可交换顺序。",16,dim)
