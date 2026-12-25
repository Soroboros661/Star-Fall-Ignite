extends RefCounted

const STEPS := [
	["Recover the distress beacon","beacon"],
	["Find the survivor","stranger"],
	["Travel with Nysera","stranger"],
	["Meet the Queen’s courier","courier"],
	["Disable the relay guardian","gate"],
	["Deliver the flight recorder","courier"],
	["Explore Emberfall",""]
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
