extends RefCounted

# 读取已结算的事件，调用方按逻辑帧传入完整批次。普通攻击和灼烧不计入反应。
static func collect(events):
	var groups = []
	var latest = {}
	for e in events:
		var action = e.get("type","")
		if action in ["conduct","flare","nova"]:
			var key = Vector3i(int(e.tick),int(e.from),int(e.to))
			var amount = int(e.damage)
			var group = {"tick":key.x,"caster":key.y,"kind":action,"primary":amount,
				"total":amount,"targets":[key.z],"arcs":[]}
			groups.append(group)
			latest[key] = group
		elif action=="arc" and e.has("via"):
			var key = Vector3i(int(e.tick),int(e.from),int(e.via))
			if not latest.has(key): continue
			var group = latest[key]
			group.total += int(e.damage)
			if int(e.to) not in group.targets: group.targets.append(int(e.to))
			group.arcs.append({"target":int(e.to),"damage":int(e.damage)})
	return groups

# 仅用于演示。预设主目标已有潮湿，生命值取普通攻击结算之后的值。
# 一只副目标在距离 3 内，两只在范围外。副目标生命充足。
static func example(echo,link,remaining):
	var power = 1.5*1.55
	var base = roundi(28*power)
	var primary = mini(remaining,roundi(28*power*(2 if echo else 1)))
	var hits = [{"tick":7,"type":"conduct","from":1,"to":4,"damage":primary}]
	for i in (3 if link else 1):
		hits.append({"tick":7,"type":"arc","from":1,"via":4,"to":5+i,"damage":roundi(14*power)})
	var g = collect(hits)[0]
	g.base = base
	g.echo_gain = primary-mini(remaining,base)
	g.link_gain = (g.arcs.size()-1)*roundi(14*power)
	return g
