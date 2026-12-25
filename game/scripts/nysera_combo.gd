extends RefCounted
## Pure timeline shared by combat and animation. Distances are normalized.
const DURATION := 1.2
const RIGHT_HIT := 0.55
const LEFT_HIT := 0.75

static func root_motion(time: float) -> Vector2:
	if not is_finite(time): return Vector2.ZERO
	var p := clampf((time-0.15)/0.30,0.0,1.0)
	return Vector2(smoothstep(0.0,1.0,p),-0.24*4.0*p*(1.0-p))

static func jab(time: float, impact: float) -> float:
	if not is_finite(time): return 0.0
	return smoothstep(impact-0.10,impact,time)*(1.0-smoothstep(impact,impact+0.10,time))

static func crossed_hits(previous: float, current: float) -> Array[String]:
	var hits: Array[String] = []
	if not is_finite(previous) or not is_finite(current) or current <= previous: return hits
	if previous < RIGHT_HIT and current >= RIGHT_HIT: hits.append("right")
	if previous < LEFT_HIT and current >= LEFT_HIT: hits.append("left")
	return hits

static func split_damage(total: int) -> Vector2i:
	var safe := maxi(0,total)
	return Vector2i(safe-safe/2,safe/2)
