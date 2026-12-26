extends RefCounted
## Max-affinity visits are opt-in and replayable. No currency, stat bonus or
## save flag depends on a romantic choice. A blank speaker is the narrator.
const Tales = preload("res://scripts/camp_tales.gd")
const EVENING := {
	"nysera":[
		["The last round",[
			["nysera","I finally collected on that bet about you. Forty crowns and a set of false teeth."],
			["traveler","Please tell me they were already false."],
			["nysera","I bought the two bunks above the bar. Next time a ship falls out of the sky, the survivors get a room. First night’s on us."],
			["","She taps the rail. Three short, two long. You knock back before she can finish."]]],
		["No more bets",[
			["nysera","I’ve got a new wager. First one to pull away buys breakfast."],
			["traveler","I want to kiss you. I also want pancakes. I see a flaw in your plan."],
			["","She hooks a finger in your collar. The kiss tastes of warm cider. When you break for air, she’s laughing against your neck."],
			["nysera","Two stacks. Extra butter. Stay with me tonight?"],
			["traveler","Yes. And leave that damn betting slip outside."],
			["","She pulls you through the velvet curtain. At dawn there’s a receipt under the door. Someone has added a surcharge for the bed frame."]]]],
	"kaia":[
		["Last orders",[
			["kaia","I’m going back on duty. Two mornings a week. Teaching the new watch how to tell a bad order from a good one."],
			["traveler","What’s the first lesson?"],
			["kaia","I order them to jump off East Bridge. I’ve got a rescue boat and a disturbing lack of confidence."],
			["","You help her write the oath. One line survives the night. ‘Get the bastards home alive.’"]]],
		["Out of uniform",[
			["kaia","There’s a latch between my shoulder blades. Would you mind?"],
			["","The breastplate hits the rug. So does the medal. She turns in a silk shirt, suddenly shy."],
			["kaia","I can stand in front of a hundred archers. Ask me to say I want you and my knees go to shit."],
			["traveler","I want you too, Kaia. Come sit with me."],
			["","She kisses you hard enough to tip the chair. Between fits of laughter you manage to close the curtains. The armor stays on the rug until noon."]]]],
	"selene":[
		["Peer review",[
			["selene","The academy accepted my chart. They’d like a dedication to the crown."],
			["traveler","You’ve already named a star after the Queen."],
			["selene","A gas giant. Frequently obscured by its own emissions."],
			["","You spend the night lettering thirteen names into the margins. She signs yours beside hers."]]],
		["The missing minute",[
			["selene","I found a minute missing from the palace clocks. I can put it back or we can keep it."],
			["traveler","Keep it. Kiss me until the bell rings."],
			["","Her fingers are cold at the nape of your neck. Her lips are warm. Outside, a moth hangs motionless in a spill of lamplight."],
			["selene","There’s a bed inside. And, strictly between us, I can make a minute last a very long time."],
			["traveler","Show me."],
			["","The room goes dark. When the bell finally rings, both candles have burned to their bases."]]]],
	"liora":[
		["An apple a day",[
			["liora","I’ve got an apprentice. She asked me what to do when the patient curses at her."],
			["traveler","You told her about me, didn’t you?"],
			["liora","I said the really creative ones make excellent friends. You were my first example."],
			["","She hands you the key to the dispensary. Inside, the top shelf is marked ‘For bad days’. It’s full of your favorite apples."]]],
		["A second opinion",[
			["liora","I’m off duty. No medicines, no patients. Just a woman in a new dress who booked the room next door."],
			["traveler","You look beautiful. I’ve wanted to tell you since you opened the door."],
			["liora","Good. Because I’ve spent the last ten minutes thinking about kissing that little scar on your stomach."],
			["traveler","Take me inside, Liora."],
			["","She shuts the door with her heel. The lantern burns low. Come morning, she diagnoses the two of you with an acute need for breakfast."]]]],
	"veyra":[
		["Special delivery",[
			["veyra","Registered mail, signature required. No biting the postmaster."],
			["traveler","This is a key to your boat."],
			["veyra","You should have somewhere to run to. You’re the only person I know who keeps running back into the fire."],
			["","She gives you a crooked salute. There’s a second envelope under the first. It contains the bill for mooring."]]],
		["A dead giveaway",[
			["veyra","I know what your heart sounds like when you want to kiss me. Want to know how to tell when I want you?"],
			["traveler","Your tail just knocked both glasses off the table."],
			["","She laughs, backs you gently against the door and kisses the spot beneath your ear. The brass key turns behind you."],
			["veyra","Stay? I’ll even let you have the good pillow."],
			["traveler","Absolutely. I’m keeping the pillow."],
			["","The curtains close. By morning you’ve learned two things. She talks in her sleep, and she is a terrible liar about pillows."]]]],
	"oriel":[
		["One sky",[
			["oriel","I told the observatory I’m staying here. They sent me everything from my quarters. Both boxes."],
			["traveler","You fit a whole life in two boxes?"],
			["oriel","One. The other’s full of letters from people I haven’t met yet."],
			["","You open the first together. It’s a thank-you note for something you’ll do tomorrow, and for once neither of you checks the date."]]],
		["The uncharted hour",[
			["oriel","On Ione we touch our brows to share a memory. There’s one I’d like to make with you tonight."],
			["traveler","Yes. Just us. No looking ahead."],
			["","She lowers her forehead to yours. In the glass you see two reflections of her smile, then one. She draws you closer by your belt."],
			["oriel","I was going to say something very poetic. Then you did that with your mouth. Do it again."],
			["","The curtains draw across the stars. Hours later she wakes you to say that, of every future she saw, this was the one she hoped for."]]]]
}

static func unlocked(state: Dictionary, hero: String, practice: bool) -> bool:
	return hero in EVENING and hero in state.party and Tales.count(state,hero)==3 and (practice or Tales.affinity(state,hero)>=100)

static func read(state: Dictionary, hero: String, practice: bool) -> Dictionary:
	if not unlocked(state,hero,practice): return {}
	var date := Tales.dating(state,hero)
	var visit: Array = EVENING[hero][int(date)]
	var script: Array = visit[1].duplicate(true)
	script.back().append("A night in Emberfall    /    "+("Date" if date else "Friendship"))
	return {"title":visit[0],"lines":script}
