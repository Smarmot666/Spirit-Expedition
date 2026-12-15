extends RefCounted

const TURN_INTERVAL := 0.58
const IMPACT := 0.125
const END := 0.375
const STRIKE_PEAK := 0.142

static func elapsed(remaining: float) -> float:
	return TURN_INTERVAL-remaining

static func active(t: float) -> bool:
	return t>=0.0 and t<END

static func approach(a: Vector2,b: Vector2,t: float) -> Vector2:
	if not active(t):return Vector2.ZERO
	var fraction := smoothstep(0.022,STRIKE_PEAK,t)*(1.0-smoothstep(STRIKE_PEAK,.33,t))
	return a.direction_to(b)*minf(a.distance_to(b)*.22,55.0)*fraction

static func recoil(a: Vector2,b: Vector2,t: float) -> Vector2:
	if t<IMPACT or t>END:return Vector2.ZERO
	var x := (t-IMPACT)/.20
	return a.direction_to(b)*sin(x*TAU*1.72)*8.0*pow(maxf(0.0,1.0-x),2.0)

static func tint(t: float) -> float:
	return 1.0-smoothstep(IMPACT,IMPACT+.073,t) if t>=IMPACT else 0.0

static func shown_hp(settled_hp: int,loss: int,t: float) -> float:
	# 先显示受击前血量，命中时回落到已结算值。不写回战斗数据。
	return settled_hp+loss*(1.0-smoothstep(IMPACT,IMPACT+.095,t))
