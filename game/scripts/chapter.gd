extends RefCounted

const COURIER := Vector3(6,0,-4)
const RELAY := Vector3(3,0,-5)
const STEPS := [
	["Recover the distress beacon",Vector3(3,0,2)],
	["Find Nysera",Vector3(7,0,5)],
	["Travel with Nysera to Emberfall",Vector3(7,0,5)],
	["Meet the Queen’s courier",COURIER],
	["Disable the relay guardian",RELAY],
	["Deliver the flight recorder",COURIER],
	["Chapter complete • Explore Emberfall",Vector3(10,0,-1)]
]

static func stage(state: Dictionary) -> int:
	if not state.beacon: return 0
	if not state.rescued: return 1
	if not state.village: return 2
	if state.case_closed: return 6
	if state.recorder: return 5
	return 4 if state.commission else 3

static func report(progress) -> bool:
	if stage(progress.state) != 5: return false
	progress.state.case_closed = true
	progress.state.xp += 50
	progress.state.credits += 30
	progress.state.inventory.starblade = 1
	progress.save_game()
	return true
