extends RefCounted

const NAMES=["火焰冲撞","炽焰冲撞","火雨","护火","追焰","焰浪","焚烧领域","火花","吐息"]
const DESC=["100% 攻击，点燃首敌","110% 攻击，点燃首敌","首敌 80% 并点燃，其余各 40%","首敌 80% 并点燃，前排伙伴获得 12 护盾","仅对点燃的首敌造成 140% 伤害","首敌 100% 并点燃，其余各 50%","全体 130% 并点燃","100% 攻击，点燃首敌","点燃首敌，额外灼伤第二目标 25%"]
const RATE=[100,110,80,80,140,100,130,100,100]

var learned=[0]
var slots=[0]
var passive=0
var energy=0
var cooldown={}
var warmed=false
var history=[]
var manual=false

func candidates(value,pool=[2,3,4]):
	var random=RandomNumberGenerator.new()
	random.seed=hash("v5:fire:0:2:"+str(value))
	var bag=[]
	for id in pool:
		if id in [2,3,4] and id not in learned and id not in bag:bag.append(id)
	bag.sort()
	var result=[]
	while bag and result.size()<3:
		result.append(bag.pop_at(random.randi_range(0,bag.size()-1)))
	return result

func equip(id,index):
	if id not in learned or index<0 or index>=slots.size():return
	if id in slots:
		var old=slots.find(id)
		slots[old]=slots[index]
	elif id<2 and slots.size()==2 and slots[1-index]<2:
		return
	slots[index]=id
	manual=true

func evolve():
	if 5 in learned:return
	learned.append(5)
	if not manual:slots[0]=1
	slots.append(5)
	passive=1

func reset():
	energy=0
	cooldown.clear()
	history.clear()
	warmed=false

func select_skill(p,q):
	if energy==2:return 6
	for skill in slots:
		if cooldown.get(skill,0)>0 or (skill==4 and not q.get("burn",false)):continue
		return skill
	return 8 if p.evo else 7

func choose(p,q):
	var id=8 if p.evo else 7
	if energy==2:
		id=6
		energy=0
	else:
		for skill in slots:
			if cooldown.get(skill,0)>0 or (skill==4 and not q.get("burn",false)):continue
			id=skill
			break
		if p.evo:energy+=1
	for k in cooldown:cooldown[k]=max(0,cooldown[k]-1)
	if id<6:cooldown[id]=3
	history.append(id)
	return id

func cast(game,p,q,attack,selected=-1):
	var id=selected
	if id<0:id=choose(p,q)
	else:
		if id==6:energy=0
		elif p.evo:energy+=1
		if id<6:cooldown[id]=90
		history.append(id)
	var hits=0
	var total=0
	var targets=game.foes.duplicate()
	if selected>=0:
		targets.erase(q)
		targets.push_front(q)
	for enemy in targets:
		if enemy.hp<=0:continue
		var rate=RATE[id]
		if hits>0:
			rate={2:40,5:50,6:130,8:25}.get(id,0)
			if rate==0 or (id==8 and hits>1):break
		if (hits==0 and id!=4) or id==6:
			enemy.burn=true
			if passive==0 and not warmed:
				p.shield=max(p.shield,6)
				warmed=true
		total+=game.hit(p,enemy,int(attack*rate/100.0))
		hits+=1
	if id==3:
		var ally=p
		for unit in game.party:
			if unit!=p and unit.hp>0:
				ally=unit
				break
		ally.shield=max(ally.shield,12)
	return NAMES[id]+"    ·    实扣 "+str(total)+"    ·    "+str(hits)+" 目标"

func spread(foes):
	if passive!=1:return
	var count=0
	for enemy in foes:
		if enemy.hp>0:
			count+=1
			if count==2:enemy.burn=true
