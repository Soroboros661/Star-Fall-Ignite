extends RefCounted
## A move's preparation plus its travel ends at contact, shared with damage
## resolution. No changes to turn order, Focus, or the number of actual hits.
const CONTACT := 0.23
const RECOVER := 0.24
const RANGED := ["chain","sweep","crash","firestorm","rain","void","leaves","venom","chill","expose","coins","foxfire","orbit","nova"]
const SUPPORT := ["aegis","charge","fortify","mend","spring","bluff","dome"]
# Time to draw back, retreat distance, peak lift, ready angle, contact angle, return hold.
const FORMS := {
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
	"rush":[0.065,24.,11.,0.44,1.57,0.033]
}
static func form(weapon: String, kind: String) -> String:
	if kind in SUPPORT: return "ritual"
	if kind=="hook": return "snare"
	if kind=="lance": return "prism"
	if kind in ["rain","void","crash","nova"]: return "meteor"
	if kind in ["venom","leaves"] and weapon=="bow": return "bow"
	if kind in RANGED: return "cast"
	if kind=="execute": return "finish"
	if kind=="flurry": return "rush"
	return weapon if weapon in FORMS else "sword"

static func ranged(move: String) -> bool:
	return move in ["cast","meteor","bow","staff","ritual"]
