extends RefCounted
## A move's preparation plus its travel ends at contact, shared with damage
## resolution. No changes to turn order, Focus, or the number of actual hits.
const Pose = preload("res://scripts/action_poses.gd")
const CONTACT := 0.23
const FLIGHT := 0.118
const REPEAT := 0.115
const RECOVER := 0.24
const RANGED := ["chain","sweep","crash","firestorm","rain","void","leaves","venom","chill","expose","coins","foxfire","orbit","nova","kiln","rivet","jam","scrap","feedback","encore","ping","band","broadcast","gale"]
const SUPPORT := ["aegis","charge","fortify","mend","spring","bluff","dome","intercept","jump","refrain","tune","howl"]
# Time to draw back, retreat distance, peak lift, ready angle, contact angle, return hold.
const FORMS := {
	"signal":[0.092,0.,0.,1.03,-0.41,0.079],
	"sandstorm":[0.108,0.,0.,-1.25,1.16,0.051],
	"rake":[0.058,19.,3.,2.57,1.01,0.044],
	"pounce":[0.100,47.,72.,-0.71,1.63,0.057],
	"starcut":[0.081,25.,22.,-0.38,2.16,0.051],
	"uppercut":[0.12,30.,29.,2.57,0.72,0.063],
	"brand":[0.097,19.,0.,-0.62,2.01,0.056],
	"sword":[0.065,19.,19.,-0.56,1.90,0.035],
	"greatsword":[0.108,33.,32.,-1.12,2.27,0.066],
	"axe":[0.093,27.,45.,-0.90,2.54,0.055],
	"dagger":[0.048,11.,6.,1.13,1.73,0.014],
	"spear":[0.116,36.,0.,1.32,1.58,0.048],
	"fists":[0.079,24.,14.,0.42,1.64,0.025],
	"bow":[0.122,12.,0.,-0.26,0.09,0.056],
	"staff":[0.129,13.,0.,-0.47,0.81,0.079],
	"ritual":[0.144,0.,0.,-0.34,0.41,0.088],
	"meteor":[0.148,0.,0.,-0.76,0.05,0.078],
	"cast":[0.112,0.,0.,-0.39,0.72,0.047],
	"snare":[0.079,16.,7.,1.03,2.14,0.04],
	"prism":[0.134,28.,3.,-0.25,1.55,0.062],
	"finish":[0.099,35.,53.,-1.22,2.55,0.081],
	"flick":[0.054,8.,0.,0.55,1.85,0.022],
	"amp":[0.146,0.,0.,-1.05,0.94,0.08],
	"bite":[0.08,11.,12.,1.57,1.21,0.051],
	"pivot":[0.127,46.,17.,-0.78,1.97,0.036],
	"vault":[0.082,26.,78.,-1.44,2.27,0.068],
	"rush":[0.065,24.,11.,0.44,1.57,0.033]
}
# Weapon training changes spacing, personality sets the guard, first
# step and recovery. Slower wind-ups leave a shorter dash before impact.
# [poise in radians, ready frame, acceleration, stride, lift, favoured counterstep]
const STYLE := {
	"luma":[0.12,Pose.READY,1.12,0.78,1.57,Pose.INVOKE],
	"kesh":[-0.21,Pose.GUARD,0.82,1.28,1.09,Pose.SWEEP],
	"traveler":[0.0,Pose.READY,1.0,1.0,1.0,Pose.GUARD],
	"nysera":[0.08,Pose.GUARD,1.06,0.92,1.12,Pose.CRANE],
	"kaia":[-0.14,Pose.GUARD,1.09,1.18,0.68,Pose.OVERHEAD],
	"selene":[-0.19,Pose.READY,1.19,0.7,0.55,Pose.INVOKE],
	"liora":[0.06,Pose.READY,0.97,1.07,0.9,Pose.DRAW],
	"veyra":[0.34,Pose.GUARD,0.79,1.38,0.48,Pose.SWEEP],
	"oriel":[-0.07,Pose.READY,1.25,0.65,0.34,Pose.INVOKE],
	"branna":[0.19,Pose.READY,0.87,1.31,1.27,Pose.CRANE],
	"pip":[0.23,Pose.GUARD,0.71,0.86,1.51,Pose.KNEEL],
	"rue":[-0.28,Pose.READY,1.28,1.04,0.31,Pose.CAST]
}

# Anticipation, contact and follow-through. Costs, target rules and
# resolution stay in the combat model. Several spells share a timing form
# but use different drawings and different trajectories.
const TECHNIQUES := {
	"ping":[Pose.CRANE,Pose.DRAW,Pose.CAST],
	"band":[Pose.INVOKE,Pose.CAST,Pose.CRANE],
	"tune":[Pose.READY,Pose.INVOKE,Pose.KNEEL],
	"broadcast":[Pose.KNEEL,Pose.OVERHEAD,Pose.CAST],
	"rake":[Pose.SWEEP,Pose.STRIKE,Pose.DRAW],
	"gale":[Pose.CRANE,Pose.SWEEP,Pose.INVOKE],
	"howl":[Pose.GUARD,Pose.OVERHEAD,Pose.CRANE],
	"pounce":[Pose.KNEEL,Pose.KICK,Pose.SWEEP],
	"cut":[Pose.GUARD,Pose.STRIKE,Pose.SWEEP],
	"sweep":[Pose.SWEEP,Pose.STRIKE,Pose.GUARD],
	"aegis":[Pose.OVERHEAD,Pose.GUARD,Pose.READY],
	"crash":[Pose.KNEEL,Pose.INVOKE,Pose.CAST],
	"chain":[Pose.CRANE,Pose.CAST,Pose.STRIKE],
	"charge":[Pose.GUARD,Pose.INVOKE,Pose.CRANE],
	"flurry":[Pose.CRANE,Pose.STRIKE,Pose.KNEEL],
	"burn":[Pose.OVERHEAD,Pose.STRIKE,Pose.SWEEP],
	"firestorm":[Pose.SWEEP,Pose.INVOKE,Pose.CAST],
	"fortify":[Pose.KNEEL,Pose.GUARD,Pose.OVERHEAD],
	"execute":[Pose.OVERHEAD,Pose.STRIKE,Pose.KNEEL],
	"chill":[Pose.INVOKE,Pose.CAST,Pose.GUARD],
	"rain":[Pose.READY,Pose.INVOKE,Pose.CAST],
	"expose":[Pose.GUARD,Pose.DRAW,Pose.CAST],
	"void":[Pose.INVOKE,Pose.KNEEL,Pose.CAST],
	"venom":[Pose.DRAW,Pose.STRIKE,Pose.GUARD],
	"leaves":[Pose.DRAW,Pose.CAST,Pose.INVOKE],
	"mend":[Pose.READY,Pose.KNEEL,Pose.GUARD],
	"spring":[Pose.KNEEL,Pose.INVOKE,Pose.READY],
	"hook":[Pose.SWEEP,Pose.STRIKE,Pose.CRANE],
	"coins":[Pose.KNEEL,Pose.CAST,Pose.GUARD],
	"bluff":[Pose.CRANE,Pose.GUARD,Pose.SWEEP],
	"foxfire":[Pose.CRANE,Pose.INVOKE,Pose.CAST],
	"lance":[Pose.INVOKE,Pose.STRIKE,Pose.GUARD],
	"dome":[Pose.GUARD,Pose.INVOKE,Pose.CAST],
	"orbit":[Pose.INVOKE,Pose.DRAW,Pose.CAST],
	"nova":[Pose.CAST,Pose.INVOKE,Pose.KNEEL],
	"spark":[Pose.CRANE,Pose.STRIKE,Pose.SWEEP],
	"kiln":[Pose.OVERHEAD,Pose.KNEEL,Pose.INVOKE],
	"intercept":[Pose.SWEEP,Pose.GUARD,Pose.CRANE],
	"crescendo":[Pose.CRANE,Pose.KICK,Pose.KNEEL],
	"rivet":[Pose.GUARD,Pose.DRAW,Pose.READY],
	"jam":[Pose.KNEEL,Pose.STRIKE,Pose.CAST],
	"jump":[Pose.KNEEL,Pose.CAST,Pose.CRANE],
	"scrap":[Pose.OVERHEAD,Pose.CAST,Pose.KNEEL],
	"fang":[Pose.KNEEL,Pose.STRIKE,Pose.GUARD],
	"feedback":[Pose.READY,Pose.CAST,Pose.SWEEP],
	"refrain":[Pose.CAST,Pose.INVOKE,Pose.GUARD],
	"encore":[Pose.INVOKE,Pose.CAST,Pose.KNEEL]
}

static func form(weapon: String, kind: String, fighter := "") -> String:
	if kind in ["rake","pounce"]: return kind
	if kind in ["ping","band","broadcast"]: return "signal"
	if kind=="gale": return "sandstorm"
	if kind=="cut": return "uppercut" if fighter=="nysera" else "starcut"
	if kind=="burn": return "brand"
	if kind in SUPPORT: return "ritual"
	if kind=="fang": return "bite"
	if kind in ["rivet","jam"]: return "flick"
	if kind in ["encore","feedback"]: return "amp"
	if kind=="scrap": return "meteor"
	if kind=="spark": return "pivot"
	if kind=="crescendo": return "vault"
	if kind=="hook": return "snare"
	if kind=="lance": return "prism"
	if kind in ["rain","void","crash","nova"]: return "meteor"
	if kind in ["venom","leaves"] and weapon=="bow": return "bow"
	if kind in RANGED: return "cast"
	if kind=="execute": return "finish"
	if kind=="flurry": return "rush"
	return weapon if weapon in FORMS else "sword"

static func ranged(move: String) -> bool:
	return move in ["cast","meteor","bow","staff","ritual","amp","flick","signal","sandstorm"]

static func frames(id: String, weapon: String, kind: String, alternate: bool) -> Array:
	if kind=="cut" and id=="nysera": return [Pose.SWEEP,Pose.STRIKE,Pose.CRANE]
	if TECHNIQUES.has(kind): return TECHNIQUES[kind]
	var personal: int = STYLE[id][5]
	match weapon:
		"bow": return [Pose.DRAW,Pose.STRIKE,Pose.CRANE if alternate else Pose.READY]
		"staff": return [Pose.CAST if alternate else Pose.INVOKE,Pose.STRIKE,Pose.GUARD]
		"axe": return [Pose.CRANE if alternate else Pose.OVERHEAD,Pose.STRIKE,Pose.KNEEL if alternate else Pose.SWEEP]
		"greatsword": return [Pose.SWEEP if alternate else Pose.OVERHEAD,Pose.STRIKE,Pose.GUARD if alternate else Pose.SWEEP]
		"dagger": return [Pose.SWEEP if alternate else Pose.GUARD,Pose.STRIKE,Pose.CRANE if alternate else Pose.GUARD]
		"fists": return [Pose.CRANE if alternate else Pose.GUARD,Pose.KICK if alternate else Pose.STRIKE,Pose.GUARD]
		"spear": return [Pose.CRANE if alternate else Pose.READY,Pose.STRIKE,Pose.GUARD]
	return [personal if alternate else Pose.GUARD,Pose.STRIKE,Pose.OVERHEAD if alternate else Pose.SWEEP]

static func timing(id: String, move: String, alternate: bool) -> Array:
	var spec: Array = FORMS[move].duplicate()
	if not STYLE.has(id): return spec
	var profile: Array = STYLE[id]
	spec[0] = clampf(spec[0]*profile[2],0.048,0.162)
	spec[1] *= profile[3]
	spec[2] *= profile[4]
	if ranged(move) and move!="ritual":
		spec[0] = minf(CONTACT-FLIGHT,spec[0])
	elif alternate:
		spec[1] *= 0.74
		spec[2] *= 1.26
		spec[3] += 0.37
		if move in ["greatsword","sword","axe","dagger"]:
			# Reverse the next swing. It travels up through the target.
			spec[3] = 2.62
			spec[4] = 1.06
	return spec
