extends RefCounted

const Wake = preload("res://scripts/wake.gd")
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
	return progress.commit_change(close_case,[])

static func close_case(state: Dictionary) -> bool:
	if stage(state)!=5: return false
	state.case_closed = true
	state.xp += 50
	Wake.gain(state,50,Wake.Company.active(state))
	state.credits += 30
	state.inventory.starblade = 1
	return true
