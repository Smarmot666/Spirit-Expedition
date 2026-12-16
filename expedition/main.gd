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
const Live=preload("res://realtime.gd")
var realtime=not OS.get_cmdline_user_args().has("--v14")
var rt=null
var v5=true
var kit=Skills.new()
var draft=[]
var panel=false
var motion=preload("res://motion.gd").new()
var gallery=false
var gallery_bank=0
var gallery_mode=0
var gallery_age=0.0
var gallery_pause=false
var gallery_slow=false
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
var basic=[]
var evolved=[]
var model
var field
var inspect_pet=false
var facing=1.0
var spin=-.48
var dragging=false
var demo_start=-10.0
var demo_hit=false
# 仅缓存基础形态的眼皮帧，时钟不占用战斗随机数。
var expressions=[]
func build_expressions():
	for k in 3:
		var source=basic[k].get_image().duplicate()
		source.convert(Image.FORMAT_RGBA8)
		var eye=[Vector2i(148,63),Vector2i(320,169),Vector2i(234,141)][k]
		var r=[Vector2(10.4,10.2),Vector2(23.7,23.6),Vector2(11,6.7)][k]
		var frames=[basic[k]]
		for closure in [.45,.76,1.0]:
			var frame=source.duplicate()
			for dx in range(-int(r.x)-1,int(r.x)+2):
				for dy in range(-int(r.y*2),int(r.y*2)+1):
					var slope=dx*.37 if k==2 else 0.0
					var x=dx/r.x
					var y=(dy-slope)/r.y
					if x*x+y*y>1.19:continue
					var v=y-closure*(-.08+.44*x*x)
					var tone=source.get_pixel(eye.x-roundi(r.x*1.18),eye.y+roundi(dy*.30))
					if absf(v)<.165 and absf(x)<.96 and closure>.7:
						tone=Color("231228")
					elif absf(v)<1.0-closure:
						tone=source.get_pixel(eye.x+dx,eye.y+roundi(r.y*v/(1.0-closure)+slope))
					frame.set_pixel(eye.x+dx,eye.y+dy,tone)
			frames.append(ImageTexture.create_from_image(frame))
		expressions.append(frames)

func face_frame(k):
	if k>=expressions.size():return basic[k]
	var t=fposmod(clock,5.75)
	var distance=6.0
	for moment in [[.66,1.08,3.97],[1.35,4.61],[.38,2.65,5.2]][k]:
		distance=minf(distance,absf(t-moment))
	return expressions[k][3 if distance<.08 else 2 if distance<.13 else 1 if distance<.18 else 0]

# 原稿保留了底色 RGB。只恢复下巴、焰芯和趾尖的封闭透明区。
func candle_sprite():
	var pixels=FIRE_BASE.get_image().duplicate()
	var bounds=Rect2i(Vector2i.ZERO,pixels.get_size())
	var stack=[Vector2i(99,117),Vector2i(87,120),Vector2i(91,117),Vector2i(153,98),Vector2i(25,47),Vector2i(27,58),Vector2i(147,134),Vector2i(123,140),Vector2i(74,140),Vector2i(119,140),Vector2i(61,139),Vector2i(153,133)]
	while stack:
		var point=stack.pop_back()
		if not bounds.has_point(point):return FIRE_BASE
		var color=pixels.get_pixelv(point)
		if color.a>0:continue
		color.a=1
		pixels.set_pixelv(point,color)
		for dir in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			stack.append(point+dir)
	return ImageTexture.create_from_image(pixels)


# 冲撞沿用普通受击与血条的表现时钟，只有动作本身使用实际秒数。
const CHARGE_INTERVAL=1.36
const CONTACT=.68
const RECOVER=1.25
var charging=false
var chain_label=""
var moving_camera=true
var charge_sheet: Texture2D

func load_charge():
	var image=Image.new()
	var data=FileAccess.get_file_as_bytes("res://runtime_art/charge.bytes")
	if image.load_png_from_buffer(data)==OK and image.get_size()==Vector2i(1740,1410):
		charge_sheet=ImageTexture.create_from_image(image)

func charge_seconds() -> float:
	return CHARGE_INTERVAL-delay

func animation_time() -> float:
	if not charging:return BattlePresentation.elapsed(delay)
	var t=charge_seconds()
	if t<CONTACT:return t*BattlePresentation.IMPACT/CONTACT
	return remap(t,CONTACT,RECOVER,BattlePresentation.IMPACT,BattlePresentation.END)

func stage_zoom() -> float:
	if rt!=null:
		if not moving_camera or speed!=1 or rt.units.size()>2:return 1.0
		var t=rt.tick-rt.ultimate
		return 1+.06*smoothstep(0,14,t)*(1-smoothstep(17,27,t))
	if not moving_camera or speed!=1 or field or party.size()!=1 or foes.size()!=1 or not charging:return 1.0
	var t=charge_seconds()
	return 1.0+.095*smoothstep(.1,CONTACT,t)*(1.0-smoothstep(.76,RECOVER,t))

func stage_point(pos:Vector2) -> Vector2:
	var pivot=Vector2(640,306)
	return pivot+(pos-pivot)*stage_zoom()

func charge_pose(origin:Vector2,target:Vector2) -> Dictionary:
	var u=charge_seconds()-CONTACT
	var t=u/(CONTACT if u<0 else .62)
	var load_up=smoothstep(-1.04,-.68,t)*(1.0-smoothstep(-.67,-.45,t))
	var run=smoothstep(-.65,-.27,t)
	var leap=smoothstep(-.31,0,t)
	var back=smoothstep(.115,.695,t)
	var reach=(.38*run+.62*leap)*(1.0-back)
	var direction=1.0 if origin.x<=target.x else -1.0
	var scale=stage_zoom()
	var goal=target+Vector2(-direction*137,38)*scale
	var point=origin.lerp(goal,reach)-Vector2(direction*load_up*15,-load_up*6)
	var height=13*pow(sin(TAU*clampf((t+.68)/.39,0,1)),2)+38*sin(PI*leap)+59*sin(PI*back)
	return {point=point,alt=height*scale,reach=reach,dir=direction,frame=clampi(roundi(19+t*19),0,35),t=t}

func draw_charge(origin:Vector2,target:Vector2):
	var d=charge_pose(origin,target)
	var anchor:Vector2=d.point
	var foot=anchor-Vector2(0,d.alt)
	var k=stage_zoom()*(1.0-.16*d.reach)*(1.02 if party.size()==1 else .93)
	var crop=Rect2((d.frame%6)*290,floori(d.frame/6.0)*235,290,235)
	var bounds=Rect2(-140,-214,290,235)
	var strength=1.0/(1.0+d.alt/44.0)
	draw_set_transform_matrix(Transform2D(Vector2(k*d.dir,0),Vector2(k*.55,-k*.15),anchor))
	draw_texture_rect_region(charge_sheet,bounds,crop,Color(.04,.025,.08,.32*strength))
	draw_set_transform(Vector2.ZERO)
	glow(anchor,104*k,Color(.01,.008,.04,.90*strength),.19)
	glow(anchor-Vector2(55*d.dir,4),142*k,Color(1,.34,.035,.48),.34)
	if d.t>-.63 and d.t<.13:
		for j in 22:
			var f=fposmod(j*.361+clock*2.8,1)
			var pt=foot+Vector2(-d.dir*(68+f*98),-85+sin(j*17+f*6)*17+f*32)*k
			diamond(pt.x,pt.y,(1-f)*5,Color("ffb041") if j%3 else Color("ffe9a1"))
	draw_set_transform(foot,0,Vector2(d.dir*k,k))
	draw_texture_rect_region(charge_sheet,bounds,crop)
	draw_set_transform(Vector2.ZERO)
	for mark in [-.61,.69]:
		var age=(d.t-mark)/.31
		if age<=0 or age>=1:continue
		for j in 17:
			var side=-d.dir if mark<0 or j%2==1 else d.dir
			var pt=origin+Vector2(side*(23+age*(22+j*3)),-sin(PI*age)*(6+j%7*3))
			draw_rect(Rect2(pt,Vector2(6,4)),Color(.94,.76,.46,(1-age)*.8))

func _ready():
	load_charge()
	if OS.get_cmdline_user_args().has("--v8") and DisplayServer.get_name()!="headless":
		model=preload("res://candle.gd").new()
		add_child(model)
		field=preload("res://moonwell.gd").new()
		add_child(field)
	if not field:texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	runtime_skin.load_assets()
	basic=[candle_sprite() if not field else FIRE_BASE,runtime_skin.whale,preload("res://runtime_art/marten.png"),preload("res://runtime_art/deer.png"),runtime_skin.falcon,preload("res://runtime_art/turtle.png")]
	if not field:build_expressions()
	evolved=[FIRE_EVOLVED,preload("res://runtime_art/moon.png"),preload("res://runtime_art/tiger.png"),preload("res://runtime_art/stag.png"),preload("res://runtime_art/phoenix.png"),preload("res://runtime_art/mountain.png")]
	start(randi()%99999)
func pet(k):
	return {k=k,lv=1,evo=false,trait_id=rng.randi_range(0,2),hp=1,cap=1}
func start(value):
	gallery=false
	inspect_pet=false
	dragging=false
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
	rt=null
	charging=false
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
	note="训练 2 金   ·   3 级手动免费进化   ·   前排优先接敌"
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
	if a=="motions" and phase=="camp":
		gallery=true
		gallery_age=0
		gallery_pause=false
		return
	if gallery:
		match a:
			"exitmotion":gallery=false
			"baseform":gallery_bank=0
			"evoform":gallery_bank=6
			"pausemotion":gallery_pause=not gallery_pause
			"slowmotion":gallery_slow=not gallery_slow
			_:
				if a.begins_with("clip"):
					gallery_mode=int(a.right(1))
					gallery_age=0
					gallery_pause=false
		return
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
	elif a=="camera":moving_camera=not moving_camera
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
		if realtime and v5 and not field:
			rt=Live.new(self)
			note="自动接敌   ·   近战留位，远程在射程内停步"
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
	charging=false
	chain_label=""
	fx=[]
	var all=party+foes
	var p=all[cursor%all.size()]
	cursor+=1
	if p.hp<=0:return turn()
	resolve_action(p,first(party) if p.has("boss") else first(foes))
	finish_battle()

func resolve_action(p,q,selected=-1):
	fx=[]
	chain_label=""
	if p.has("boss"):
		if p.get("skip",false):
			p.skip=false
			note="冻结  ·  敌人跳过本次行动"
			return
		var damage=max(1,p.atk-5*int(owned(5)!=null))
		var absorbed=min(q.get("shield",0),damage)
		if absorbed:q.shield-=absorbed
		var loss=hit(p,q,damage-absorbed)
		note=("暗影扑击   ·   " if rt!=null else "暗影冲击   ·   ")+N[q.k]+" 受到 "+str(loss)+" 点伤害"
		if absorbed:note+="   ·   护盾吸收 "+str(absorbed)
	else:
		var dmg=power(p)
		var label=S[p.k]
		var total=0
		if p.trait_id==2: dmg+=rng.randi_range(0,10)
		if v5 and p.k==0:
			note=(E[0] if p.evo else N[0])+"   /   "+kit.cast(self,p,q,dmg,selected)
			charging=rt==null and not field and charge_sheet!=null and not p.evo and kit.history.back()==0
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
			if label in ["潮湿 × 导电","碎冰 · 冻结","烈焰引爆"]:chain_label=label
			var effective=bonus>0 and q.hp>dmg-bonus
			total+=hit(p,q,dmg)
			if v5 and effective:kit.spread(foes)
			note=(E[p.k] if p.evo else N[p.k])+"   /   "+label+"     × "+str(fx.size())+"    实际扣血  "+str(total)
			if v5 and bonus:note+="   引爆实扣 "+str(max(0,total-(dmg-bonus)))

func finish_battle():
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
func field_height():
	return 337.0 if phase=="camp" else 460.0

func field_uv(p):
	return Vector2(p.x/1280.0,(p.y-76.0)/field_height())

func update_field():
	if not field:return
	field.environment_at(clock,day==5)
	field.render_target_update_mode=SubViewport.UPDATE_DISABLED if inspect_pet or panel else SubViewport.UPDATE_ALWAYS
	var unit=owned(0)
	var t=animation_time()
	field.root3.visible=unit!=null and not unit.evo and (phase=="camp" or unit.hp>0 or (presented_loss(loc(unit),t)>0 and t<BattlePresentation.IMPACT+.13))
	if BattlePresentation.active(t) and not fx.is_empty():
		var target=visual_anchor(fx[0][1])
		var amount=smoothstep(0.0,BattlePresentation.IMPACT,t)*(1.0-smoothstep(BattlePresentation.IMPACT,.37,t))
		field.illuminate(field_uv(target),fx_color(fx[0]),amount*5.5)
	if not field.root3.visible:return
	var point=visual_anchor(loc(unit))
	var delta=Vector2.ZERO
	var strike=0.0
	var hurt=0.0
	if BattlePresentation.active(t):
		for f in fx:
			if f[0]==loc(unit) and strike==0:
				delta=BattlePresentation.approach(point,visual_anchor(f[1]),t)
				strike=sin(PI*t/BattlePresentation.END)
			if f[1]==loc(unit) and t>BattlePresentation.IMPACT:
				delta+=BattlePresentation.recoil(visual_anchor(f[0]),point,t)
				hurt=sin(PI*(t-BattlePresentation.IMPACT)/(BattlePresentation.END-BattlePresentation.IMPACT))
	field.actor_at(field_uv(point+delta),delta.length()*.009,clock,strike,hurt,-.38+.59*strike,phase=="camp")

func update_pose():
	if not model:return
	var unit=owned(0)
	var visible_pet=unit!=null and not unit.evo and (phase=="camp" or unit.hp>0 or presented_loss(loc(unit),animation_time())>0)
	model.render_target_update_mode=SubViewport.UPDATE_ALWAYS if visible_pet else SubViewport.UPDATE_DISABLED
	if not visible_pet:return
	var strike=0.0
	var hurt=0.0
	var t=animation_time()
	if inspect_pet:
		var sample=clock-demo_start
		if sample<.72:
			var impulse=sin(PI*sample/.72)
			if demo_hit:hurt=impulse
			else:strike=impulse
	elif BattlePresentation.active(t):
		for event in fx:
			if event[0]==loc(unit):strike=sin(PI*t/BattlePresentation.END)
			if event[1]==loc(unit) and t>BattlePresentation.IMPACT:
				hurt=sin(PI*(t-BattlePresentation.IMPACT)/(BattlePresentation.END-BattlePresentation.IMPACT))
	model.pose(clock,strike,hurt,spin if inspect_pet else -.48+.37*strike)

func _process(dt):
	if gallery:
		if not gallery_pause:gallery_age+=dt*(.5 if gallery_slow else 1)
		queue_redraw()
		return
	clock+=dt
	flash=max(0,flash-dt)
	evolution_feedback_left=maxf(0.0,evolution_feedback_left-dt)
	delay-=dt*speed
	if result_feedback_left>0.0 and not finishing_hit() and (fx.is_empty() or not BattlePresentation.active(animation_time())):
		result_feedback_left=maxf(0.0,result_feedback_left-dt)
	if rt!=null:
		if phase=="fight" or finishing_hit():rt.advance(self,dt*speed)
	elif phase=="fight" and delay<=0:
		turn()
		delay=CHARGE_INTERVAL if charging else BattlePresentation.TURN_INTERVAL
	if field:
		update_field()
		if not inspect_pet:model.render_target_update_mode=SubViewport.UPDATE_DISABLED
	if not field or inspect_pet:update_pose()
	queue_redraw()
const ink=Color("101b28")
const gold_c=Color("ffd788")
const pale=Color("e8f1ed")
const dim=Color("b3c5d2")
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
func art_for(p):
	if p.has("boss"):return runtime_skin.boss if p.boss else runtime_skin.shadow
	return evolved[p.k] if p.evo else basic[p.k]

func glow(at,r,tint,aspect=1.0):
	draw_set_transform(at,0,Vector2(1,aspect))
	for i in range(10,0,-1):
		draw_circle(Vector2.ZERO,r*i*.1,Color(tint,tint.a*.15*(1.1-i*.07)))
	draw_set_transform(Vector2.ZERO)

func diamond(x,y,r,tint):
	if r<.6:return
	poly([x-r,y,x,y-r,x+r,y,x,y+r],tint)

func frame(x,y,w,h,tone,rim,cut=7):
	var pts=PackedVector2Array([Vector2(x+cut,y),Vector2(x+w-cut,y),Vector2(x+w,y+cut),Vector2(x+w,y+h-cut),Vector2(x+w-cut,y+h),Vector2(x+cut,y+h),Vector2(x,y+h-cut),Vector2(x,y+cut)])
	var dark=tone.darkened(.34)
	draw_polygon(pts,PackedColorArray([tone,tone,tone,dark,dark,dark,dark,tone]))
	pts.append(pts[0])
	draw_polyline(pts,rim,1.3,true)
	box(x+cut,y+1,w-cut*2,1,Color(1,1,1,.12))

func portrait(p,x,y,w,h):
	var art=art_for(p)
	var size=art.get_size()*minf(w/float(art.get_width()),h/float(art.get_height()))
	glow(Vector2(x+w*.5,y+h*.5),w*.64,Color(Color(C[p.k]),.34),.73)
	draw_texture_rect(art,Rect2(Vector2(x+w*.5,y+h*.5)-size*.5,size),false)

func btn(x,y,w,label,key,active=true,bright=false):
	var rect=Rect2(x,y,w,39)
	var hover=active and rect.has_point(get_local_mouse_position())
	if active:buttons.append([rect,key])
	var col=Color("ffda84") if bright else Color("315566")
	frame(x,y,w,39,(col.lightened(.24) if hover else col) if active else Color("192437"),gold_c if hover or bright and active else Color("537b88") if active else Color("314055"))
	if bright and active:
		for dx in [9,w-9]:diamond(x+dx,y+20,3,Color("975626"))
	draw_string(font,Vector2(x,y+26),label,HORIZONTAL_ALIGNMENT_CENTER,w,16 if w<100 else 17,ink if bright and active else pale if active else dim)

func _input(e):
	if gallery:
		if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:act("exitmotion")
		if e is InputEventMouseButton and e.pressed and e.button_index==1:
			for b in buttons:
				if b[0].has_point(e.position):
					act(b[1])
					break
		return
	if inspect_pet:
		if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
			inspect_pet=false
			dragging=false
		elif e is InputEventMouseMotion and dragging:
			spin-=e.relative.x*.012
			if absf(e.relative.x)>1:facing=signf(e.relative.x)
		elif e is InputEventMouseButton and e.button_index==1:
			dragging=false
			if e.pressed:
				for b in buttons:
					if b[0].has_point(e.position):
						match b[1]:
							"back":inspect_pet=false
							"left":spin+=.5;facing=-1.0
							"right":spin-=.5;facing=1.0
							"attack","hurt":
								demo_start=clock
								demo_hit=b[1]=="hurt"
						return
				dragging=true
		return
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
				if b[1]=="inspect":
					inspect_pet=true
					spin=-.48
					demo_start=-10
					buttons.clear()
					return
				act(b[1])
				return
# 映射只服务绘制，不改 loc、战斗事件的坐标键或队伍顺序。
func visual_anchor(logical: Vector2) -> Vector2:
	return stage_point(base_anchor(logical))

func base_anchor(logical: Vector2) -> Vector2:
	# 前后排在战斗时随台面展开。事件坐标键、前排和出手次序保持不变。
	if not field:
		if logical.x>=805.0:
			var slot=roundi((logical.x-805)/144)
			return Vector2([710,966,350][slot] if foes.size()>1 or slot!=0 else 812,76+field_height()*(.36 if slot==0 else .34))
		var slot=roundi((505-logical.x)/131)
		return Vector2([523,279,770,1002][slot] if party.size()>1 or slot!=0 else 468,76+field_height()*(.755 if slot==0 else .79))
	if logical.x>=805.0:
		var i=roundi((logical.x-805.0)/144.0)
		if i in [0,1,2]:
			return Vector2([715,935,436][i],76+field_height()*([.343,.326,.326][i]))
	else:
		var i=roundi((505.0-logical.x)/131.0)
		if i in [0,1,2,3]:
			return Vector2([610,455,823,997][i],76+field_height()*([.738,.754,.75,.754][i]))
	return logical

func presented_loss(position: Vector2, progress: float) -> int:
	if not BattlePresentation.active(progress):return 0
	var loss := 0
	for f in fx:
		if f[1]==position:loss+=int(f[2])
	return loss

func sprite_extent(p,art):
	var enemy=p.has("boss")
	var big=p.get("evo",false) or p.get("boss",false)
	var floating=not enemy and (p.k==1 or (p.k==4 and big))
	var limit=Vector2(150,113) if big else Vector2(124,94)
	if floating:limit.y=84
	elif not enemy and big:limit.y=102
	if enemy:limit=Vector2(185,121) if big else Vector2(124,86)
	if phase!="camp":limit*=1.14
	if not field:
		limit*=1.14 if phase=="camp" else (1.29 if (enemy or party.size()>2) else 1.39)
		if enemy and big:limit=Vector2(232,146) if phase!="camp" else Vector2(176,111)
	return stage_zoom()*art.get_size()*minf(limit.x/art.get_width(),limit.y/art.get_height())

func beast(p):
	var logical: Vector2=loc(p)
	var pos := visual_anchor(logical)
	var enemy=p.has("boss")
	var big=p.get("evo",false) or p.get("boss",false)
	var c=Color(C[p.k]) if not enemy else Color("bd78bd")

	var progress := animation_time()
	var received := presented_loss(logical,progress)
	if p.hp<=0 and (received==0 or progress>BattlePresentation.IMPACT+.13):return
	if charging and not fx.is_empty() and logical==fx[0][0] and charge_seconds()<RECOVER:
		draw_charge(pos,visual_anchor(fx[0][1]))
		return
	var nudge := Vector2.ZERO
	var hit_whiten := BattlePresentation.tint(progress) if received>0 else 0.0
	if BattlePresentation.active(progress):
		var attacked := false
		for f in fx:
			if f[0]==logical and not attacked:
				nudge+=BattlePresentation.approach(pos,visual_anchor(f[1]),progress)
				attacked=true
			if f[1]==logical:
				if charging:
					var dt=charge_seconds()-CONTACT
					nudge+=visual_anchor(f[0]).direction_to(pos)*26*smoothstep(.055,.16,dt)*(1.0-smoothstep(.16,.42,dt))
				else:nudge+=BattlePresentation.recoil(visual_anchor(f[0]),pos,progress)
	if field and not enemy and p.k==0 and not big:
		return
	var art=art_for(p) if enemy or big else face_frame(p.k)
	var floating=not enemy and (p.k==1 or (p.k==4 and big))
	var beat=clock*(2.5 if big else 3.3)+pos.x
	var ground=pos+nudge
	var altitude=(11.0+sin(beat)*3 if floating else 0.0)+nudge.length()*.26
	var size=sprite_extent(p,art)
	var heel=0.0
	if not field:
		if enemy and not big:heel=.013*size.x
		elif not enemy and not big and p.k==2:heel=.075*size.x
	var foot=ground-Vector2(0,altitude-heel)
	if not enemy and p.k==0 and big and evolution_feedback_left>0:
		var t=1.0-evolution_feedback_left/EVOLUTION_FEEDBACK_SECONDS
		if t<.34:art=basic[0]
		size=art.get_size()*(lerpf(84,32,smoothstep(0,.34,t)) if t<.34 else lerpf(32,size.y,smoothstep(.34,.83,t)))/art.get_height()
		glow(ground-Vector2(0,44),105,Color(gold_c,sin(t*PI)))
		for j in 12:
			var angle=TAU*j/12+t
			diamond(ground.x+cos(angle)*78,ground.y-95*t+sin(angle)*35,4*sin(t*PI),gold_c)
	# 投影沿石面延伸，足底暗部随离地距离衰减。
	var facing_x=1.0
	if not field and not enemy and not foes.is_empty():
		var focus=first(foes)
		if focus==null:focus=foes.front()
		if pos.x>visual_anchor(loc(focus)).x+54:facing_x=-1.0
	var bounds=Rect2(Vector2(-size.x*.5,-size.y),size)
	draw_set_transform_matrix(Transform2D(Vector2(facing_x,0),Vector2(.61,-.16),ground+Vector2(-altitude*.61,altitude*.16)))
	draw_texture_rect(art,bounds,false,Color(.02,.04,.1,.38))
	draw_set_transform(Vector2.ZERO)
	glow(ground,size.x*.64,Color(.01,.025,.07,.96-altitude*.02),.23)
	glow(ground-Vector2(0,5),size.x*.73,Color(c,.23),.32)
	if not field:
		glow(ground,size.x*.43,Color(.018,.012,.05,.68/(1+altitude/15)),.125)
		if not enemy and p.k==0:
			glow(ground-Vector2(size.x*.36*facing_x,3),size.x*.76,Color(1,.36,.07,.37+.06*sin(clock*10)),.34)
	var light=1.0+1.65*hit_whiten
	var top=Color(1.08*light,1.07*light,1.13*light)
	var low=Color(.82*light,.88*light,.96*light)
	var tilt=sin(beat)*.035 if floating else -nudge.x*.0018
	draw_set_transform(foot,tilt,Vector2(facing_x,1+sin(beat)*.015))
	var ul=bounds.position
	var br=bounds.end
	draw_polygon(PackedVector2Array([ul,Vector2(br.x,ul.y),br,Vector2(ul.x,0)]),PackedColorArray([top,top,low,low]),PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]),art)
	draw_set_transform(Vector2.ZERO)
	var fire=not enemy and p.k in [0,4]
	var source=foot+Vector2(-size.x*.39*facing_x,-size.y*.55)
	if fire:glow(source,31+sin(beat)*4,Color(1,.42,.05,.39))
	for j in (8 if big else 4):
		var f=fposmod(clock*(.6 if fire else .38)+j*.277,1)
		var point=source+Vector2(sin(j*23+f*3)*14,-f*38)
		var tone=Color(gold_c if fire else c,sin(f*PI)*.94)
		if not enemy and p.k==1:draw_arc(point,2+f*2,0,TAU,12,tone,1,true)
		elif f>.01 and f<.99:diamond(point.x,point.y,1.9*sin(f*PI),tone)

func beast_hud(p):
	var logical: Vector2=loc(p)
	var pos := visual_anchor(logical)
	var progress := animation_time()
	var received := presented_loss(logical,progress)
	if p.hp<=0 and (received==0 or progress>BattlePresentation.IMPACT+.13):return
	var enemy=p.has("boss")
	var x=pos.x-51
	var shown := BattlePresentation.shown_hp(int(p.hp),received,progress)
	var bar := clampf(shown/float(p.cap),0.0,1.0)
	if not field:
		var y=roundf(pos.y+14)
		box(x-2,y+7,106,21,Color("0a1422ca"))
		var caption=("夜魇王" if p.get("boss",false) else "影兽" if enemy else E[p.k] if p.evo else N[p.k])+" "+str(roundi(shown))
		draw_string(font,Vector2(x+1,y+25),caption,HORIZONTAL_ALIGNMENT_CENTER,102,15,Color("091221"))
		draw_string(font,Vector2(x,y+24),caption,HORIZONTAL_ALIGNMENT_CENTER,102,15,pale)
		box(x+2,y-2,98,11,Color("10121f"))
		box(x+4,y,94,7,Color("482d40"))
		box(x+4,y,roundf(94*bar),7,Color("ff455d") if enemy else Color("40e7a3"))
		box(x+4,y,roundf(94*bar),2,Color("ff9e99") if enemy else Color("abffda"))
		return
	frame(x-4,pos.y+8,110,31,Color("112130ed"),Color("704353") if enemy else Color("50776e"),4)
	box(x,pos.y+11,102.0*bar,6,Color("ff827d") if enemy else Color("7de6be"))
	var after := clampf(float(p.hp)/float(p.cap),0.0,1.0)
	if bar>after and progress>=BattlePresentation.IMPACT:
		box(x+102.0*after,pos.y+11,102.0*(bar-after),6,Color("fff0c0"))
	# 深底随 HUD 统一置顶，亮色轮廓经过时仍能读出名字。

	txt(x+8,pos.y+34,("夜魇王" if p.get("boss",false) else "影兽" if enemy else E[p.k] if p.evo else N[p.k])+" "+str(roundi(shown)),15)
func arc_position(a,b,u,electric):
	var direction=(b-a).normalized()
	var bend=direction.orthogonal()*sin(PI*u)
	var jitter=sin(u*49.0+clock*28.0)*15 if electric else 0.0
	return a.lerp(b,u)+bend*(32+jitter)-Vector2(0,20*sin(PI*u))

func draw_chain():
	if chain_label.is_empty() or fx.is_empty():return
	var t=animation_time()
	if t<BattlePresentation.IMPACT or t>.56:return
	var point=visual_anchor(fx.back()[1])
	var fade=1.0-smoothstep(.39,.56,t)
	var tone=fx_color(fx.back())
	for j in 9:
		var u=float(j)/9
		var at=point+Vector2.from_angle(u*TAU+clock)*Vector2(111,39)
		diamond(at.x,at.y,4*fade,Color(tone,fade))
	var x=clampf(point.x-205,8,1092)
	var y=point.y-108
	box(x,y,169,32,Color(ink,.93*fade))
	box(x,y,4,32,Color(tone,fade))
	draw_string(font,Vector2(x,y+23),chain_label,HORIZONTAL_ALIGNMENT_CENTER,169,18,Color(tone,fade))

func draw_battle_feedback() -> void:
	var elapsed=animation_time()
	if not BattlePresentation.active(elapsed):return
	for f in fx:
		var a=visual_anchor(f[0])-Vector2(0,49)
		var end=visual_anchor(f[1])
		var b=end-Vector2(0,48)
		var tone=fx_color(f)
		var travel=smoothstep(.013,BattlePresentation.IMPACT,elapsed)
		if charging:
			b=end+Vector2(-68 if a.x<end.x else 68,-42)*stage_zoom()
		if not charging and elapsed<BattlePresentation.IMPACT+.08:
			var alpha=1.0-smoothstep(BattlePresentation.IMPACT,BattlePresentation.IMPACT+.08,elapsed)
			var electric=tone==Color(C[2])
			var head=arc_position(a,b,travel,electric)
			var last=arc_position(a,b,maxf(0,travel-.82),electric)
			for j in range(1,13):
				var u=j/12.0
				var point=arc_position(a,b,maxf(0,travel-(1-u)*.82),electric)
				if last.distance_squared_to(point)>0.01:
					draw_line(last,point,Color(tone,.36*alpha*u),19*u,true)
					draw_line(last,point,Color(tone,alpha*u),8*u,true)
					draw_line(last,point,Color(Color.WHITE,alpha*u),3*u,true)
				last=point
			glow(head+Vector2(0,51),99,Color(tone,.51*alpha),.28)
			glow(head,38,Color(tone,alpha))
			draw_circle(head,6,Color(Color.WHITE,alpha))
		if elapsed<BattlePresentation.IMPACT:continue
		var t=(elapsed-BattlePresentation.IMPACT)/(BattlePresentation.END-BattlePresentation.IMPACT)
		var fade=1.0-t
		glow(b,62,Color(tone,fade*.72))
		draw_set_transform(end,0,Vector2(1,.40))
		draw_arc(Vector2.ZERO,32+65*t,0,TAU,52,Color(tone,.88*fade),3*fade,true)
		draw_set_transform(Vector2.ZERO)
		for j in 14:
			var ray=Vector2.from_angle((j+.16)*TAU/14)
			var tip=b+ray*(14+(1-fade*fade)*(49+19*sin(j*3.86)))
			draw_line(tip-ray*(15*fade),tip,Color(tone,fade),3*fade,true)
			draw_circle(tip,2.2*fade,Color("fff6cf",fade))
		HitFeedback.draw_damage_badge(self,font,b+Vector2(0,-17),int(f[2]),BattlePresentation.END-elapsed)

func finishing_hit() -> bool:
	if rt!=null:return rt.ending>=0 and rt.tick-rt.ending<16
	return not fx.is_empty() and BattlePresentation.active(animation_time())

func draw_result_feedback() -> void:
	if finishing_hit():return
	if result_feedback_left<=0.0:return
	# 末击演出结束再显示奖励按钮，内部结算时点不变。
	if not fx.is_empty() and BattlePresentation.active(animation_time()):return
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
func live_point(a):
	return stage_point(rt.position(a))

func draw_live_unit(a):
	var p=a.pet
	var at=live_point(a)
	var clip=motion.sample(a,rt.tick)
	var down=clampf((rt.tick-a.down)/16.0,0,1) if a.down>=0 else 0.0
	if down>=1:return
	var age=rt.tick-a.cast
	var active=clip.mode==2
	var attack=0.0
	var approach=Vector2.ZERO
	var forward=1 if not a.enemy else -1
	var bounce=0.0
	var hurt=1.0-smoothstep(0,7,rt.tick-a.hit_at)
	var scale_factor=stage_zoom()*(.86+.14*clampf((at.y-200)/240.0,0,1))
	var img=art_for(p) if a.enemy or p.evo else face_frame(p.k)
	var flying=not a.enemy and (p.k==1 or p.k==4)
	var size_limit=Vector2(150,106) if p.get("boss",false) or p.get("evo",false) else Vector2(139,91)
	var size=img.get_size()*minf(size_limit.x/img.get_width(),size_limit.y/img.get_height())*scale_factor
	var turn=a.facing*forward
	if active and a.target>=0:
		var goal=live_point(rt.units[a.target])
		var wind=a.contact-a.cast
		var u=age/float(wind)
		var back=smoothstep(wind+1,wind+8,age)
		attack=smoothstep(.35,1.0,u)*(1-back)
		var extent=clampf((at.distance_to(goal)-100)*.65,9,50) if a.reach==1 else 9.0
		approach=at.direction_to(goal)*(attack*extent-sin(PI*minf(1.0,u))*7)
		if a.reach==1:bounce+=sin(PI*attack)*(10 if a.enemy else [9,0,19,0,0,2][p.k])
		if a.reach>1 and u<=1:
			var tone=Color(C[p.k])
			var src=at+Vector2(a.facing*size.x*.32,-size.y*.56)
			var dst=goal-Vector2(0,37)
			var head=src
			for j in range(1,14):
				var f=j*u/13
				var point=src.lerp(dst,f)-Vector2(0,sin(PI*f)*52)
				draw_line(head,point,Color(tone,j*.067),j*.53,true)
				head=point
			glow(head,30,Color(tone,.96))
			draw_circle(head,5,Color.WHITE)
			if p.k==1:draw_arc(head,10,0,TAU,18,Color("afffff"),2)
	var ground=at+approach-Vector2(a.facing*hurt*9,0)
	var lift=bounce+((13+sin(clock*4+a.id)*4)*(1-smoothstep(0,.6,down)) if flying else 0)
	var center=ground-Vector2(0,lift)
	var tone=Color("ce88ed") if a.enemy else Color(C[p.k])
	var alpha=1.0-smoothstep(.68,1,down)
	glow(ground,size.x*.59,Color(.018,.009,.04,.93*alpha/(1+lift*.024)),.23)
	if not a.enemy and p.k==0:
		glow(ground-Vector2(a.facing*41,4),87,Color(1,.4,.1,.33*alpha),.37)
	if active and a.skill in [0,1] and not p.evo and charge_sheet:
		var k=size.x/189
		var frame_index=clampi(roundi(19*age/15.0),0,19) if age<=15 else mini(35,19+2*(age-15))
		draw_set_transform(center,0,Vector2(k*a.facing,k))
		draw_texture_rect_region(charge_sheet,Rect2(-140,-214,290,235),Rect2((frame_index%6)*290,floori(frame_index/6.0)*235,290,235))
		draw_set_transform(Vector2.ZERO)
		for j in 10:
			var f=fposmod(clock*2+j*.37,1)
			diamond(center.x-a.facing*(47+55*f),center.y-45+sin(j*8+f)*12,3.6*(1-f),gold_c)
	elif clip.mode>=0:
		var id=(13 if p.boss else 12) if a.enemy else p.k+(6 if p.evo else 0)
		var shade=Color(1+hurt,1+hurt,1+hurt,alpha)
		if a.frozen>rt.tick and a.down<0:shade=Color("86ddff")
		draw_clip(id,clip.mode,float(clip.index)/motion.COUNT[clip.mode],center,maxf(size.x/160.0,size.y/117.0),a.facing,shade)
	else:
		var heel=size.x*.074 if not a.enemy and p.k==2 and not p.evo else 1.0
		var tilt=-a.facing*hurt*.14
		draw_set_transform(center+Vector2(0,heel),tilt,Vector2(turn,1+.023*sin(clock*4+a.id)))
		var shade=Color(1+hurt,1+hurt,1+hurt,alpha)
		if a.frozen>rt.tick:shade=Color("86ddff")
		draw_texture_rect(img,Rect2(-size.x/2,-size.y,size.x,size.y),false,shade)
		draw_set_transform(Vector2.ZERO)
	if a.down>=0:
		var f=smoothstep(.36,1,down)
		if f>0:
			for j in 8:
				var tip=ground+Vector2((j-3.5)*(6+f*10),-8-f*(28+24*sin(j*7)))
				if flying and p.k==1:draw_arc(tip,2+4*f,0,TAU,12,Color(tone,1-f),1.5)
				else:diamond(tip.x,tip.y,4*(1-f),tone)
		return
	var hp=clampf(float(p.hp)/p.cap,0,1)
	var bar_y=at.y-size.y-15 if a.enemy else at.y+5
	box(at.x-40,bar_y,80,9,ink)
	box(at.x-38,bar_y+2,76*hp,5,Color("f2607a") if a.enemy else Color("55e3ac"))
	if a.due>=0:
		box(at.x-38,bar_y+8,76*clampf(float(age)/(a.contact-a.cast),0,1),2,gold_c)
	if a.frozen>rt.tick or p.get("wet",false) or p.get("burn",false):
		diamond(at.x+46,bar_y+4,4,Color("7feeff") if a.frozen>rt.tick or p.get("wet",false) else Color("ff8241"))

func draw_live():
	var ordered=rt.units.duplicate()
	ordered.sort_custom(func(a,b):return rt.position(a).y<rt.position(b).y)
	for a in ordered:draw_live_unit(a)
	for hit in rt.impacts:
		var t=clampf(float(rt.tick-hit.time)/15,0,1)
		var point=stage_point(hit.at)-Vector2(0,36)
		var tint=hit.tone
		glow(point,76,Color(tint,.8*(1-t)))
		for j in 13:
			var direction=Vector2.from_angle(j*TAU/13)
			var tip=point+direction*(9+sqrt(t)*(45+15*sin(j*4)))
			draw_line(tip-direction*13*(1-t),tip,Color(tint,1-t),3*(1-t))
		var left=clampf(point.x-38+(hit.time%3-1)*21,0,1190)
		var top=maxf(79,point.y-105-t*20)
		box(left,top,72,28,Color(ink,.91*(1-t*t)))
		draw_string(font,Vector2(left,top+21),"-"+str(hit.loss),HORIZONTAL_ALIGNMENT_CENTER,72,20,Color(gold_c,1-t*t))
		if hit.label!="":
			var x=clampf(left+73,5,1095)
			box(x,top,169,28,Color(ink,.9*(1-t*t)))
			draw_string(font,Vector2(x,top+20),hit.label,HORIZONTAL_ALIGNMENT_CENTER,169,16,Color(tint,1-t*t))

func live_status(a):
	if a.pet.hp<=0:return "倒下"
	if a.frozen>rt.tick:return "冻结"
	if a.due>=0 or (a.cast>=0 and rt.tick<a.last_end):return a.skill_name
	if a.cell!=a.dest:return "接敌"
	return "待机"

func draw_clip(id,mode,t,where,k,dir,tint):
	draw_set_transform(where.round(),0,Vector2(k*dir,k))
	draw_texture_rect_region(motion.sheet(id),Rect2(-128,-151,256,192),motion.region(mode,t),tint)
	draw_set_transform(Vector2.ZERO)

func draw_gallery():
	box(0,0,1280,720,ink)
	if runtime_skin.arena:draw_texture_rect(runtime_skin.arena,Rect2(0,76,1280,554),false)
	box(0,76,1280,554,Color("0d1928a8"))
	frame(-8,-8,1296,84,Color("1e3042"),Color("aa875a"))
	diamond(47,37,12,gold_c)
	txt(78,47,"幻灵动作图鉴",27,gold_c)
	btn(808,18,120,"基础形态","baseform",true,gallery_bank==0)
	btn(938,18,120,"进化形态","evoform",true,gallery_bank==6)
	btn(1110,18,138,"返回营地","exitmotion")
	var loop_time=[.8,.46,1.1,1.45][gallery_mode]
	var u=fposmod(gallery_age,loop_time)/loop_time
	var t=minf(1,u*[1,1,1.25,1.52][gallery_mode])
	for k in 6:
		var x=220+k%3*420
		var y=271+floori(k/3.0)*265
		var lift=17 if k in [1,4] else 0
		var fade=1.0-smoothstep(.77,1,u) if gallery_mode==3 else 1.0
		if gallery_mode==3:lift*=1-smoothstep(0,.6,t)
		glow(Vector2(x,y),113,Color(.01,.01,.03,.98*fade),.18)
		draw_clip(k+gallery_bank,gallery_mode,t,Vector2(x,y-lift),1.32,1,Color(1,1,1,fade))
		frame(x-86,y+28,172,36,Color("152435"),Color("74624c"))
		diamond(x-67,y+46,5,Color(C[k]))
		draw_string(font,Vector2(x-64,y+53),N[k] if gallery_bank==0 else E[k],HORIZONTAL_ALIGNMENT_CENTER,128,19,pale)
	frame(-8,630,1296,100,Color("192b3e"),Color("ac895d"))
	for i in 4:btn(40+176*i,655,157,["移动","奔跑","攻击","死亡"][i],"clip"+str(i),true,i==gallery_mode)
	btn(938,655,142,"慢放  ×0.5","slowmotion",true,gallery_slow)
	btn(1095,655,145,"播放" if gallery_pause else "暂停","pausemotion")

func _draw():
	buttons.clear()
	if gallery:
		draw_gallery()
		return
	if field:
		draw_texture_rect(field.get_texture(),Rect2(0,76,1280,field_height()),false)
		draw_weather()
	elif runtime_skin.arena:
		var tex_size=runtime_skin.arena.get_size()
		var crop=tex_size/stage_zoom()
		draw_texture_rect_region(runtime_skin.arena,Rect2(0,76,1280,field_height()),Rect2((tex_size-crop)*.5,crop),Color("ffd0cf") if day==5 else Color.WHITE)
		draw_weather()
	else:ArenaStage.scene(self,clock)
	for j in 36:
		var xy=Vector2(fposmod(j*313+clock*6,1280),70+field_height()-fposmod(clock*13+j*97,field_height()-12))
		draw_circle(xy,1.45,Color(gold_c,.38+.33*sin(clock*2+j)))
	frame(-8,-8,1296,84,Color("1e3042"),Color("aa875a"))
	glow(Vector2(47,37),46,Color(gold_c,.22))
	draw_arc(Vector2(47,37),19,.8,5.6,36,gold_c,3,true)
	diamond(50,36,9,gold_c)
	txt(80,47,"幻 灵 远 征",26,gold_c)
	txt(264,45,"暮光山谷",19)
	box(234,23,1,30,Color("776349"))
	for i in 5:
		var x=476+i*72
		if i<4:box(x,37,72,2,gold_c if i+1<day else Color("435566"))
		if i+1==day:glow(Vector2(x,38),38,Color(gold_c,.38))
		diamond(x,38,20 if i+1==day else 16,gold_c if i<day else Color("637688"))
		diamond(x,38,17 if i+1==day else 15,Color("263449") if i+1!=day else gold_c)
		txt(x-5,44,str(i+1),16,ink if i+1==day else pale)
	if phase=="fight" and not field:
		btn(818,19,164,"镜头  ·  自动" if moving_camera else "镜头  ·  固定","camera")
	else:txt(852,45,"种子  "+str(run_seed),16,dim)
	txt(1045,47,"金币   "+str(gold),22,gold_c)
	btn(1172,19,82,str(speed)+" 倍速","speed")
	for p in party:
		if phase=="camp":
			p.hp=health(p)
			p.cap=p.hp
	# 先绘远排，最后统一绘制 HUD，不让前排形体盖住后排血条。
	if rt!=null:draw_live()
	else:
		var units=party+foes
		units.sort_custom(func(a,b):return visual_anchor(loc(a)).y<visual_anchor(loc(b)).y)
		var striker=null
		for p in units:
			if charging and not fx.is_empty() and loc(p)==fx[0][0]:striker=p
			else:beast(p)
		if striker!=null:beast(striker)
		draw_battle_feedback()
		draw_chain()
		for p in units:
			if p!=striker or charge_seconds()>.99 or charge_seconds()<.25:beast_hud(p)
	draw_result_feedback()
	# 面板从舞台分层；文案、操作与碰撞区留在原来的位置。
	var edge=76+field_height()
	box(0,edge,1280,720-edge,Color("0d1422"))
	frame(-8,edge,1296,41,Color("293445"),Color("96784c"))
	diamond(18,edge+20,5,gold_c)
	if rt!=null:txt(32,edge+29,note,17,gold_c)
	else:txt(32,edge+29,"烛尾兽   /   火焰冲撞" if charging and charge_seconds()<CONTACT else "出招中" if finishing_hit() and animation_time()<BattlePresentation.IMPACT else note,18,gold_c)
	for i in gifts.size():txt(915+i*85,edge+29,"◆ "+G[gifts[i]],16,gold_c)
	if phase=="camp":
		frame(21,463,472,245,Color("203344"),Color("586474"))
		frame(509,463,750,245,Color("203344"),Color("867354"))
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
			frame(32,y,452,55,Color("233649").lerp(tint,.09),Color(tint,.4))
			portrait(p,35,y+2,61,51)
			txt(100,y+24,N[p.k]+" · "+T[p.trait_id],18,pale)
			txt(100,y+45,["点燃目标，为赤羽隼蓄势","施加潮湿，配合雷与冰","潮湿时导电并弹射","潮湿时碎冰并冻结","引爆点燃，额外伤害 32","全队受击减伤 5"][p.k],15,dim)
			btn(333,y+8,141,"换性格  3 金" if owned(p.k) else "捕捉  3 金","catch"+str(i),gold>=3 and (party.size()<4 or owned(p.k)!=null))
		for i in 4:
			var x=521+i*184
			if i>=party.size():
				frame(x,515,176,182,Color("152131"),Color("344457"))
				draw_arc(Vector2(x+88,591),26,0,TAU,40,Color("36485a"),1,true)
				diamond(x+88,591,17,Color("435668"))
				diamond(x+88,591,15,Color("142331"))
				txt(x+79,598,"＋",18,dim)
				txt(x+43,647,"等待幻灵加入",15,dim)
				continue
			var p=party[i]
			var tint=Color(C[p.k])
			frame(x,515,176,182,Color("203148").lerp(tint,.2),Color(tint,.76))
			portrait(p,x+4,523,87,74)
			txt(x+95,549,E[p.k] if p.evo else N[p.k],19)
			txt(x+96,575,"Lv."+str(p.lv),16,gold_c)
			txt(x+13,616,T[p.trait_id]+"   "+S[p.k]+"   攻 "+str(power(p)),16,pale)
			box(x+12,628,152,1,Color(tint,.42))
			btn(x+6,644,62,"前排" if i==0 else "调前排","front"+str(i),i>0)
			btn(x+73,644,97,"已进化" if p.evo else "进化" if p.lv==3 else "训练 2 金","train"+str(i),not p.evo and (p.lv==3 or gold>=2),p.lv==3 and not p.evo)
	else:
		if phase=="fight" or finishing_hit():
			draw_party_strip()
		else:
			txt(45,622,{"reward":"胜利   /   选择一份祝福，次日获得 6 金","win":"远征成功   /   夜魇王已倒下","lose":"队伍倒下了   /   调整阵容再试一次"}[phase],24)
			if phase=="reward":
				for i in 3:
					var k=choices[i]
					btn(45+402*i,649,380,G[k]+"   ·   "+D[k],"gift"+str(i),true,true)
			else:
				btn(45,649,200,"重玩同一种子","same")
				btn(260,649,200,"新的远征","new",true,true)
	if flash>0:box(0,0,1280,720,Color(1,.83,.5,flash))
	draw_evolution_feedback()
	if panel:draw_skills()
	elif inspect_pet:draw_closeup()
	elif phase=="camp" and owned(0) and not owned(0).evo:
		var anchor=visual_anchor(loc(owned(0)))
		buttons.append([Rect2(anchor.x-76,anchor.y-104,152,108),"inspect"])
		btn(1055,86,191,"烛尾兽   /   3D" if model else "烛尾兽   /   Lv."+str(owned(0).lv),"inspect")

	if phase=="camp" and not panel and not inspect_pet:btn(24,86,148,"动作图鉴","motions")

func draw_closeup():
	buttons.clear()
	box(0,0,1280,720,Color("070c19eb"))
	frame(148,54,984,612,Color("233551"),Color("ac9568"),16)
	glow(Vector2(622,353),431,Color("45639a80"),.61)
	var p=owned(0)
	txt(196,126,"烛 尾 兽",32,gold_c)
	txt(196,161,"Lv."+str(p.lv)+"   /   "+T[p.trait_id],19)
	btn(924,94,160,"返回营地","back")
	var point=Vector2(640,529)
	draw_set_transform(point,0,Vector2(1,.23))
	for r in [254,264,294]:
		draw_arc(Vector2.ZERO,r,0,TAU,96,Color("baa67594"),2,true)
	draw_set_transform(Vector2.ZERO)
	glow(point,241,Color("050914ec"),.26)
	if not model:
		var pulse=sin(PI*clampf((clock-demo_start)/.56,0,1))
		var offset=Vector2(-42*pulse,0) if demo_hit else Vector2(92*pulse,-48*pulse)
		var origin=point+Vector2(facing*offset.x,offset.y)
		glow(origin+Vector2(-facing*220,-213),85+sin(clock*9)*9,Color("ff862865"))
		draw_set_transform(origin.round(),0,Vector2(facing,1))
		draw_texture_rect(face_frame(0),Rect2(-236,-373,473,373),false,Color.WHITE*(1.0+pulse if demo_hit else 1.0))
		draw_set_transform(Vector2.ZERO)
		btn(215,328,72,"<","left")
		btn(993,328,72,">","right")
		btn(450,600,178,"攻击","attack",true,true)
		btn(652,600,178,"受击","hurt")
		return
	var view=Rect2(288,80,704,528)
	for leg in model.limbs:
		var pad=leg[0].to_global(Vector3(.045,-.9,0))
		pad.y=0
		glow(view.position+view.size*model.project(pad),59,Color("050718c0"),.34)
	glow(view.position+view.size*model.project(model.lamp.global_position),112,Color("ff802859"))
	draw_texture_rect(model.get_texture(),view,false)
	btn(215,328,72,"<","left")
	btn(993,328,72,">","right")
	btn(450,600,178,"攻击","attack",true,true)
	btn(652,600,178,"受击","hurt")


func draw_skills():
	buttons.clear()
	box(0,0,1280,720,Color("08121edc"))
	frame(148,74,984,572,Color("253b51"),gold_c,14)


	var p=owned(0)
	var choosing=not draft.is_empty()
	txt(190,133,"领悟新技能   /   三选一" if choosing else "战前技能库",29,gold_c)
	portrait(p,486,82,80,69)
	txt(575,131,("烬冠龙" if p.evo else "烛尾兽")+"    Lv."+str(p.lv),20)
	btn(900,101,189,"稍后选择" if choosing else "返回营地","skills")
	if choosing:
		txt(192,178,"选择后收入技能库，本局有效。可自由换装，暂缓不会改变候选。",18,dim)
		for j in draft.size():
			var id=draft[j]
			var y=206+109*j
			frame(190,y,900,97,Color("284257"),Color("52657b"))
			box(190,y,5,97,Color(["ff916b","6bd9c9","f6c980"][id-2]))
			txt(216,y+39,Skills.NAMES[id],24)
			txt(216,y+73,Skills.DESC[id].replace("首敌","目标"),18,dim)
			btn(920,y+29,135,"领悟","skillpick"+str(id),true,true)
		txt(192,593,"主动技能命中后冷却 3 秒。追焰需要队友或自己先点燃目标。",17,gold_c)
		return
	txt(190,178,"优先级    "+("焚烧领域（满 2 能量）   →   " if p.evo else "")+"主动一   →   "+("主动二   →   " if p.evo else "")+"普攻    /    冷却 3 秒",17,dim)
	txt(190,219,"普攻   "+("吐息  ·  额外攻击第二目标" if p.evo else "火焰撕咬  ·  近战点燃"),17)
	txt(604,219,"被动   "+("传焰  ·  引爆后点燃第二存活敌人" if kit.passive else "余温  ·  首次点燃获得 6 护盾"),17)
	if p.evo:btn(979,193,110,"切换被动","skillpass")
	for j in kit.learned.size():
		var id=kit.learned[j]
		var y=250+j*69
		var on=id in kit.slots
		frame(190,y,900,62,Color("294553") if on else Color("1c303e"),gold_c if on else Color("46576c"))
		txt(211,y+38,Skills.NAMES[id],20,gold_c if on else pale)
		txt(363,y+38,Skills.DESC[id].replace("首敌","目标"),17,dim)
		for index in kit.slots.size():
			var active=kit.slots[index]==id
			var valid=not active and (on or id>=2 or not p.evo or kit.slots[1-index]>=2)
			var title=("已装" if active else "装入")+("一" if index==0 else "二")
			btn(831+index*125,y+11,110,title,"skillset"+str(index)+str(id),valid,valid)
	txt(190,586,["训练至 2 级可领悟一项新技能。","训练至 3 级，获得炽焰冲撞并开放免费进化。","进化解锁第二主动、终极和新被动。","焚烧领域   /   全体 130% 并点燃。主动或普攻后获得 1 能量。"][3 if p.evo else p.lv-1],17,gold_c)
	txt(190,617,"冲撞系列仅可装备一个版本。点击另一槽可交换顺序。",16,dim)

func draw_party_strip():
	var w=minf(300,1200.0/party.size())
	for i in party.size():
		var p=party[i]
		var x=(1280-w*party.size())*.5+i*w
		var tint=Color(C[p.k])
		var acting=rt.units[i].due>=0 if rt!=null else not fx.is_empty() and fx[0][0]==loc(p)
		frame(x+4,593,w-8,108,Color("23384a").lerp(tint,.19 if acting else .07),gold_c if acting else Color(tint,.5))
		portrait(p,x+11,605,76,70)
		txt(x+97,630,E[p.k] if p.evo else N[p.k],21)
		txt(x+203,628,live_status(rt.units[i]) if rt!=null else S[p.k],15,tint)
		var progress=animation_time()
		var current=p.hp if rt!=null else BattlePresentation.shown_hp(p.hp,presented_loss(loc(p),progress),progress)
		txt(x+97,663,str(roundi(current))+" / "+str(p.cap),16,dim)
		if v5 and p.k==0 and p.evo:txt(x+181,662,"能量 "+str(kit.energy)+"/2",13,gold_c)
		elif rt!=null and p.k==0 and p.hp>0:
			var remaining=kit.cooldown.get(kit.slots[0],0)
			txt(x+180,662,"%.1f 秒" % (remaining/30.0) if remaining>0 else "就绪",13,gold_c)
		if v5 and p.shield and not (charging and charge_seconds()<CONTACT):txt(x+249,662,"盾 "+str(p.shield),13,Color("87dcff"))
		box(x+18,680,w-36,6,Color("101823"))
		var ratio=clampf(current/maxf(1.0,float(p.cap)),0.0,1.0)
		box(x+18,680,(w-36)*ratio,6,tint)
	if party.size()<=2:
		txt(56,645,("实时战斗  %.1f 秒" % (rt.tick/30.0)) if rt!=null else "自动战斗中",20,gold_c)
		txt(1130,645,"第 "+str(day)+" 天",20,pale)
		for side in [-1,1]:
			var x=640+side*(w*party.size()*.5+48)
			diamond(x,640,5,gold_c)
			draw_line(Vector2(x,640),Vector2(640+side*440,640),Color("776349"),1,true)

func draw_weather():
	var h=field_height()
	for j in 32:
		var u=fposmod(clock*(.071+.013*(j%4))+j*.367,1)
		var x=sin(j*1.764)*212+31*sin(clock*1.4+j)+u*65
		if j%2==1:x+=1230
		var point=Vector2(x,76+u*h)
		var tone=Color("fbbafa",.72*sin(PI*u))
		draw_set_transform(point,2.4*u+j+clock,Vector2(1,.44))
		draw_circle(Vector2.ZERO,2.2+j%3,tone)
		draw_set_transform(Vector2.ZERO)
	for j in 16:
		var u=fposmod(j*.273+clock*.61,1)
		var x=(144 if j%2==0 else 1135)+sin(j*52+u*4)*12
		draw_circle(Vector2(x,76+h*(.365-u*.15)),1.6*(1.-u),Color(1,.76,.34,1.-u))

func fx_color(event):
	return Color("c078ff") if event[0].x>=805 else event[3]
