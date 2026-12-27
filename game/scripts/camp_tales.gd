extends RefCounted
## Choice 0 and choice 1 are equally rewarding. Only the last personal
## conversation asks about dating. Earlier flirtation is never a commitment.
const Company = preload("res://scripts/company.gd")
const COUNCIL := "traveler"
# Additional recruits must never change who attended an existing save's council.
const WITNESSES := ["nysera","kaia","selene","liora"]
const PERKS := {
	"luma":["mend",5,"+5 healing"],
	"kesh":["crit",9,"+9% critical chance"],
	"rue":["leech",3,"+3 drain"],
	"pip":["attack",3,"+3 attack"],
	"branna":["thorns",4,"+4 return damage"],
	"nysera":["spell",2,"+2 spell damage"],
	"kaia":["ward",6,"+6 starting barrier"],
	"selene":["focus",1,"+1 starting Focus"],
	"liora":["mend",4,"+4 healing"],
	"veyra":["crit",8,"+8% critical chance"],
	"oriel":["ward",8,"+8 starting barrier"]
}
const TALES := {
	"luma":[
		{"title":"You’re on the air",
		 "lines":[
			["luma","Good evening, lonely hearts of Emberfall. Our next caller has just fallen out of the sky. How are the trousers?"],
			["traveler","Mostly in the tree. Is this thing live?"],
			["luma","Debatable. Half my listeners are dead. They’ve been calling for a ship’s pilot all week."],
			["luma","They keep asking for a song called ‘Mind the Step’. Heard of it?"]],
		 "options":["That’s our boarding chime.","Flirt   /   Will you hum it for me?"],
		 "answers":["Shit. I’ve been taking requests from the passengers.","Only if you promise to catch me. On Ione, when a moth sings, both her feet come off the ground."]},
		{"title":"Eleven seconds",
		 "lines":[
			["luma","Every night I play that tune. Every night some bastard jams the last eleven seconds."],
			["traveler","That’s the bit where we read the names of the missing."],
			["luma","I used to cut to a soap advert. Last night I let the silence run."],
			["luma","You can hear someone on the other end taking a breath. Listen. That’s my dad’s wheeze."]],
		 "echo":["I found the little speaker under your seat. Still works if you kick it.","You can let go of my ankles now. I’m done singing."],
		 "options":["Tell him you’re listening.","Give him another eleven."],
		 "answers":["Dad? It’s Lu. I’ve got all night. And I’ve stopped smoking, so you can skip that bit.","Twenty-two. Oh. There’s a second voice. He’s reading the names for me."]},
		{"title":"Station break",
		 "lines":[
			["luma","Dad finally got a message through. ‘Turn it down, Lu. You’re waking the whole bloody boat.’"],
			["traveler","Good. We need them awake."],
			["luma","I’ve put the kettle on. Two mugs. There’s a bench on the roof, and I’d like to kiss you on it."],
			["luma","Or split a bun and bitch about the weather. I like that too."]],
		 "echo":["He remembers me. He asked if I’ve given up smoking yet. I may have lied.","We got every name on tape. He even spelled the hard ones."],
		 "options":["Friends   /   Half a bun, please.","Date   /   Meet me on the roof."],
		 "answers":["The big half’s yours. I’ve already had four.","Wait. I have to turn off the microphone. I’m not sharing this bit."]}],
	"kesh":[
		{"title":"One wet boot",
		 "lines":[
			["kesh","You’re late. Ferry left at six. I can swim you across for a tenner."],
			["traveler","Aren’t you the captain?"],
			["kesh","Yeah. That’s why I’m so bloody keen to catch it. Someone stole my boat."],
			["kesh","Found a wet boot on the dock. Whoever took her had one foot in a palace uniform."]],
		 "options":["Let’s follow the prints.","Flirt   /   Make it a moonlight swim."],
		 "answers":["Put that magnifying glass away. I’ve got a nose.","You flirt like a drowning man. Lucky for you I fancy a rescue."]},
		{"title":"The good leg",
		 "lines":[
			["kesh","That boot belongs to my first mate. Lost his other leg in the war. I carved him a new one from the tiller."],
			["traveler","Would he sell you out?"],
			["kesh","For a pint, sure. For the palace? He’d sooner piss on a live wire."],
			["kesh","These little dents in the planks are his. He’s tapping out a course. The whole damn boat’s been taken under the hill."]],
		 "echo":["You tracked that print six miles backwards. I enjoyed the walk.","Tell anyone I used your trousers as a towel and you’ll swim home."],
		 "options":["Plot it. We’re going after him.","What would he want you to do?"],
		 "answers":["That’s the stupidest thing I’ve heard all day. Here, hold the chart flat.","Get everyone off first. Then go back for the rum. In that order, if possible."]},
		{"title":"Second crossing",
		 "lines":[
			["kesh","The tow rope came back this morning. Look at the knots."],
			["traveler","I can barely tie a shoelace."],
			["kesh","Says ‘Still aboard. Still ugly.’ That’s my man. First time I’ve slept in days."],
			["kesh","I’ve got a skiff, two dry blankets and a bottle of something rude. Fancy a date? Or we can fish."]],
		 "echo":["I nailed your chart to the new skiff. The wrong way up. Easier to read when I’m hanging over the bow.","I saved him a bottle. Had to buy another one this morning, but the principle stands."],
		 "options":["Friends   /   I’ll bring the bait.","Date   /   One blanket will do."],
		 "answers":["And a bucket. You went green last time we stood on a bridge.","Aye, but we’ll want the other one when you fall in."]}],
	"nysera":[
		{"title":"Long odds",
		 "lines":[
			["nysera","You know what the first hunter said when he saw you get up? ‘Shit. I had ten on the ship.’"],
			["traveler","Was the other one betting on me?"],
			["nysera","No. I was. I saw you steer away from the houses. That took a good pair of hands."],
			["kaia","She still owes the bookie for the roof. Those houses had a pub behind them."]],
		 "options":["I need those hands for repairs.","Flirt   /   Care to inspect them?"],
		 "answers":["Give me the wrench. I owe you a roof. And you owe me a rematch with gravity.","Warm. Shaking a bit. Here, keep hold of mine until that stops."]},
		{"title":"Three short, two long",
		 "lines":[
			["nysera","Taren and I used to fight over the top bunk. He’d knock through the boards. Three short, two long."],
			["traveler","I heard that in the distress signal."],
			["nysera","It meant ‘I’m scared. Are you awake?’ I used to pretend I wasn’t. I’d give a lot to sleep that badly again."]],
		 "echo":["We patched the roof together. Think we could patch a transmitter?","Your hands have stopped shaking. Mine just started."],
		 "options":["I’ll knock the answer on the hull.","I’ll sit with you tonight."],
		 "answers":["Two long, three short. That’s right. Do it again. I’ll get the receiver.","You take the top bunk. If you snore, I reserve the right to punch through it."]},
		{"title":"An honest wager",
		 "lines":[
			["nysera","I found my betting slip in my pocket. I’ve been carrying the damn thing like a lucky coin."],
			["traveler","You know the ship lost, right?"],
			["nysera","I backed the pilot. Still do. I want dinner with you, somewhere without a goddamn distress signal. A date, if you want one."]],
		 "echo":["Taren’s rhythm is on the receiver now. I can leave it be for one night.","You didn’t snore. I checked. A few times."],
		 "options":["Friends   /   Best table in the pub.","Date   /   Dinner and a kiss?"],
		 "answers":["Best table? We’re getting the roof. Come on, I know the way up.","Yes. Kiss first. I’ve seen you eat garlic noodles."]}],
	"kaia":[
		{"title":"Decorated service",
		 "lines":[
			["kaia","The Queen pinned this medal on me for setting fire to East Bridge. Then she found out her tax collector was still on it."],
			["traveler","Did he make it?"],
			["kaia","Swam like a duck. Sent me a bill for the fucking river."],
			["nysera","She framed it. The bill. The medal opens bottles."]],
		 "options":["Let’s drink to public service.","Flirt   /   I like a woman with a record."],
		 "answers":["You get the cork out. I’ll do the speech. To all the bridges we’ve yet to burn.","Lucky for you, the file has a second volume. Pull up a chair."]},
		{"title":"The cost of a bridge",
		 "lines":[
			["kaia","I left a bit out. There was a prisoner wagon on that bridge. Men bound for the relay."],
			["traveler","The missing villagers?"],
			["kaia","I cut the traces. Seven ran for the water. Six came up. I’ve told that tax joke a thousand times and I still count to six."],
			["liora","I signed the ward register, Kaia. Six men alive is six men alive."]],
		 "echo":["I’m done with speeches. I need somebody to hear the ugly part.","That second volume? Nobody’s ever made it to the end."],
		 "options":["Tell me the seventh man’s name.","We’ll search the river together."],
		 "answers":["Orin Vale. He made violins. He had sawdust in his cuffs, even in chains. Thanks for asking.","At first light, then. Bring boots. Bring a spare pair too."]},
		{"title":"Off duty",
		 "lines":[
			["kaia","I got the night off. First one in years. I’ve spent twenty minutes standing guard over my own bloody soup."],
			["traveler","Permission to relieve you?"],
			["kaia","Very funny, pilot. I’d like to take you dancing. If I’m reading you wrong, we can sit here and get very drunk instead."]],
		 "echo":["I told Orin’s wife what happened. She sent me his fiddle.","I can smell river mud from here. Either those boots go, or I do."],
		 "options":["Friends   /   Two mugs and a song.","Date   /   Dance with me, Captain."],
		 "answers":["Fine. You’re singing the high part. I’m banned in three parishes for what mine does to glass.","Kaia. Just Kaia tonight. Put your hand here. No, lower. That’s my sword."]}],
	"selene":[
		{"title":"A minor correction",
		 "lines":[
			["selene","I predicted the crash six weeks ago. The palace asked me to move it to Thursday."],
			["traveler","And you did?"],
			["selene","On paper. I’m an astronomer, not a god. Thursday was the only day the Queen’s tailor was free."],
			["kaia","That dress had better be fucking spectacular."]],
		 "options":["Show me the original chart.","Flirt   /   Are you free on Thursday?"],
		 "answers":["Here. The scorch mark is mine. The little ink stars are where your engines cut out.","Until seven. Then I have to explain to a duke why his horoscope calls him a prick."]},
		{"title":"The missing minute",
		 "lines":[
			["selene","Every clock at the palace stopped for sixty seconds. Your recorder kept running."],
			["traveler","What did it hear?"],
			["selene","My voice giving the order to sever the fuel line. Perfect pitch. Perfect diction. Except I’ve stuttered on ‘sever’ since I was nine."]],
		 "echo":["See that blank strip on the chart? A minute of night, simply gone.","I kept Thursday free. Then I heard the recording."],
		 "options":["Record the difference. I’ll testify.","Who has a copy of your voice?"],
		 "answers":["I thought you’d ask me to say it to prove myself. Thank you for believing me first.","Every choir in the kingdom. I recorded the bells that used to tell them when to sing."]},
		{"title":"An eclipse for two",
		 "lines":[
			["selene","All my instruments are packed away. We get one evening without a prediction."],
			["traveler","You’ve still got a sextant in your hair."],
			["selene","That is a comb. I am trying, with increasingly little dignity, to ask you out under the stars."]],
		 "echo":["Your testimony is filed. We’ve done what we can tonight.","If we hear a bell, we’ll know who taught it to sing."],
		 "options":["Friends   /   Teach me the constellations.","Date   /   We can share my blanket."],
		 "answers":["Of course. That one’s the Crown. Turn your head a little and it’s a very startled chicken.","Deal. I’ll leave the telescope here. Everything I want to see is close enough."]}],
	"liora":[
		{"title":"Take with food",
		 "lines":[
			["liora","Which bottle did you drink?"],
			["traveler","The one with the little red heart."],
			["liora","Good. That’s for shock. The other one’s for a stallion with a very patient mare."],
			["nysera","That explains the line outside your shop."]],
		 "options":["Can we label the damn bottles?","Flirt   /   You checking my pulse later?"],
		 "answers":["That was my plan. Then a customer asked for discretion, and apparently I’m a pushover with nice handwriting.","I can do dinner first. For an accurate resting heart rate, naturally."]},
		{"title":"A name on the vial",
		 "lines":[
			["liora","My sister asked me to brew enough sleeping draught for a ship. Said the passengers were terrified of flying."],
			["traveler","How many doses?"],
			["liora","Thirteen. I found a fourteenth vial in my bag this morning. It has my name on it."]],
		 "echo":["I took your advice. Every bottle bears a name now. That’s how I knew something was wrong.","My pulse is racing. And it’s got nothing to do with dinner."],
		 "options":["Let’s make an antidote.","I’ll keep watch. Get some sleep."],
		 "answers":["Get the mortar. And swear at me if I start to cry. Makes me laugh every bloody time.","Wake me if I start to sing. She used to do that in her sleep. I miss it terribly."]},
		{"title":"House call",
		 "lines":[
			["liora","There’s a picnic basket on the step. Bread, pears, wine. No medicines."],
			["traveler","That last part feels important."],
			["liora","It is. I want you to know exactly what I mean when I say I’d like to kiss you. Would you like that, too?"]],
		 "echo":["We have fourteen antidotes. Today I’d like to make something that tastes good.","I slept until noon. You look dreadful. Let me do something nice for you."],
		 "options":["Friends   /   A picnic sounds perfect.","Date   /   Yes. Come here."],
		 "answers":["Wonderful. You carry the basket. I’ll bring the crossbow. The geese here are bastards.","That was worth the wait. Hold still a second. There’s a pear rolling down your back."]}],
	"veyra":[
		{"title":"Postage due",
		 "lines":[
			["veyra","If anyone asks, you saw me deliver this sack to the palace. In person. With a very convincing little bow."],
			["traveler","It says ‘Royal Mail’. Why is there a price tag on it?"],
			["veyra","I bought the unsent letters by the pound. Real bargain. Last one’s a warrant for my arrest."],
			["kaia","I can get that stamped for you."]],
		 "options":["Read me the charge.","Flirt   /   Let’s see that bow."],
		 "answers":["‘Theft of thirteen names.’ Joke’s on them. I stole fourteen.","I heard that extra heartbeat. Fox ears, darling. They’re not just for holding up hats."]},
		{"title":"Return address",
		 "lines":[
			["veyra","Hear the wax ticking? My mother stitched little brass hearts into the seals. You can feel them through a pocket."],
			["traveler","This one’s gone still."],
			["veyra","She sent it from the ferry, to herself. Every birthday I’d heat the seal and pretend there was new mail."],
			["liora","Warm it slowly, love. Here, take my gloves."]],
		 "echo":["That last stolen name? Sia. My mother’s.","You know the worst part about these ears? When a sound stops."],
		 "options":["Hold it against my heart.","I’ll read it aloud with you."],
		 "answers":["Three fast. One slow. I was going to make a joke. Will you just stay there a minute?","Start where she calls me a little shit. I can still hear how proud she was."]},
		{"title":"Nothing to declare",
		 "lines":[
			["veyra","I took a paying job. Legal. Absolutely filthy feeling."],
			["traveler","New postmaster?"],
			["veyra","Deputy. First delivery’s an invitation to dinner, from me. Tell me if you want this to be a date. I’d rather hear you say it than guess."]],
		 "echo":["The brass heart’s ticking on its own. I still prefer the original.","I wrote back. First honest thing I’ve ever put a stamp on."],
		 "options":["Friends   /   Let’s split the loot.","Date   /   Yes. You pick the wine."],
		 "answers":["Fair. I’ll take the wine, you take the hangover. Look at that, we’re already good at this.","I’ll pick the wine if you pick the lock. The post office closes at six and I left my keys inside."]}],
	"oriel":[
		{"title":"A very late arrival",
		 "lines":[
			["oriel","When the door opens, duck."],
			["traveler","What door?"],
			["oriel","Excellent. In the other future you wore that bucket for nearly an hour."],
			["selene","A visitor from the rings of Ione and the first thing she does is spoil my best prank."]],
		 "options":["What do you see now?","Flirt   /   Do I get that drink?"],
		 "answers":["A sky full of rescue flares. And this pot of soup boiling over. I can do something about one of those.","You do. In one version, you get most of it down my collar. Let’s order water."]},
		{"title":"The half that stayed",
		 "lines":[
			["oriel","My left eye saw you turn away from the village. My right eye saw your ship hit the bell tower."],
			["traveler","Which one did you put in the accident report?"],
			["oriel","Both. The Queen cut out the page where you saved them. My signature’s on the one where you didn’t."],
			["nysera","I’ve got a spare fist if we’re going to file an appeal."]],
		 "echo":["I counted those flares. Thirteen. Then a light where your cockpit should be.","Keep the glass. Reflections make my two skies line up."],
		 "options":["We’ll testify together.","Show me how you see it."],
		 "answers":["All right. If I start to shake, tell me something perfectly ordinary. How you take your tea.","Put your forehead against mine. There. Two moons, two ships, one small hand on the brake."]},
		{"title":"The blind side",
		 "lines":[
			["oriel","I’ve had the next six minutes all my life. Every surprise party, every bad joke. Both endings."],
			["traveler","And now?"],
			["oriel","I can’t see what you’ll say. It’s terrifying. Will you have dinner with me? I’d like it to be a date, if you would."]],
		 "echo":["Milk, two sugars. I said it at the hearing. They must think it’s a pilot’s oath.","I tried standing that close to the mirror. Nothing. I think it has to be you."],
		 "options":["Friends   /   I’ll surprise you.","Date   /   I’d like that very much."],
		 "answers":["A surprise among friends. How spectacular. Is it soup? Don’t tell me. Is it?","Wait. Just a second. I want to remember exactly how it felt to hear that for the first time."]}],
	"branna":[
		{"title":"The funeral bill",
		 "lines":[
			["branna","Your funeral was a nightmare. Six hours on my feet, no meal break, and now I find out you’re alive."],
			["traveler","I’m sorry. Should I lie down?"],
			["branna","Only if you’ve got the thirty crowns the palace owes me. Look. Thirteen names, then yours. All paid in advance."],
			["nysera","That list has tomorrow’s date."]],
		 "options":["Show me how you dance for them.","Flirt   /   What’s a private lesson cost?"],
		 "answers":["First I stamp twice. Then we wait. Long as it takes for the floor to answer.","For you? A pair of shoes. Mine got ruined dancing on your bloody grave."]},
		{"title":"An extra step",
		 "lines":[
			["branna","My aunt taught me the wake step. When you can’t bear to say a name yet, you tap it out with your heel."],
			["traveler","That’s what I heard in the Choir."],
			["branna","I thought they were asking me to bring them home. Then I took my shoes off. It’s clearer barefoot. Feel it?"],
			["nysera","‘Stop the next ship.’"]],
		 "echo":["You waited beside me until sunrise. Most people give the dead ten minutes.","Those shoes you brought are too nice to bury anyone in. I’m keeping them."],
		 "options":["Warn the pilots tonight.","Teach the families the step."],
		 "answers":["I’ll stamp it into the landing strip. Ask me again at dawn if I still have knees.","Gods, yes. Some of them haven’t said a word to anyone in months."]},
		{"title":"Off the clock",
		 "lines":[
			["branna","There’s an empty chair in the tavern tonight. For the ones still out there. And there’s one beside me."],
			["traveler","The palace finally paid you?"],
			["branna","The widows did. In cider. I’m asking you to dinner before I drink it all and propose to a bar stool."],
			["branna","You decide what kind of evening this is. I’d like a date. I’d also like a friend."]],
		 "echo":["The pilots grounded three flights. The Queen can kiss my blistered feet.","I heard my aunt’s name coming back through the floorboards at noon. Thank you."],
		 "options":["Friends   /   I’ll get another chair.","Date   /   Save me the first dance."],
		 "answers":["You’re in charge of keeping the cider away from the furniture.","The first and the last. I’ll fight the bar stool for the rest."]}],
	"pip":[
		{"title":"Customer complaint",
		 "lines":[
			["pip","Please rate your emergency landing on a scale of one to ten."],
			["traveler","My ship’s in a tree."],
			["pip","But you’re not! So that’s a nine. I’m Pip. I built the seat that spat you out."],
			["pip","Now for the weird bit. It fired before the engine failed. Your seat knew you were going to crash."]],
		 "options":["Let’s take the seat apart.","Flirt   /   I owe you dinner."],
		 "answers":["Oh good. You hold it down. If it starts counting, let go.","Yes! Sorry. That came out too fast. I’ll go outside and you can ask again."]},
		{"title":"The ugly solder",
		 "lines":[
			["pip","See this string of little silver turds? Those are my solder joints. I’d recognise them anywhere."],
			["traveler","I found that switch inside the bell."],
			["pip","Supposed to wake up a water pump. The palace bought thirteen. Flip the circuit over and it puts a person to sleep."],
			["pip","I was so proud of that order. Bought Mum her first decent pair of glasses."]],
		 "echo":["The seat coughed this up. Sorry about your other boot.","Dinner was lovely. Hey, did I explain capacitors twice? You can tell me."],
		 "options":["Help me undo it.","What would your mum say?"],
		 "answers":["I can wire a wake-up switch. I’ll need both hands. If my nose itches, you’re on duty.","‘You made a thing, Philippa. You can unmake the bloody thing.’ She’d be right."]},
		{"title":"One working light",
		 "lines":[
			["pip","I tried the wake-up switch on myself. Woke up under the table with a sock in my mouth."],
			["traveler","How do you know it worked?"],
			["pip","I always wake up like that. Look at the light, genius. Someone on the ferry pressed it back."],
			["pip","I want to sit here and watch it blink with you. As a date, maybe? I’ve got biscuits and a very good blanket."]],
		 "echo":["It’s ridiculous how much better I work with a designated nose scratcher.","Mum sent a package. Wire, solder, biscuits, three pages on how to get a date. Let’s skip to page three."],
		 "options":["Friends   /   I’ll put the kettle on.","Date   /   Scoot over, genius."],
		 "answers":["Tea with the only person who’s ever let me finish a sentence about capacitors. Perfect.","Okay. Your hand’s touching mine. On purpose? Oh. Oh good. I’ll stop talking. In a minute."]}],
	"rue":[
		{"title":"Play something dead",
		 "lines":[
			["rue","Some arsehole keeps requesting the same song. Every night. Writes it on the back of a ferry ticket."],
			["traveler","That’s my flight number."],
			["rue","Lovely. Would you tell your passengers there’s a two-drink minimum? The only thing they’ve left me is a tooth."],
			["nysera","That’s a silver cap. I knocked it out of my brother’s mouth when I was twelve."]],
		 "options":["Play it for me.","Flirt   /   Can I buy you a drink?"],
		 "answers":["Fine. Put your hand on the floor. It’s the only way to hear the last note.","A pint of the house red. Relax. It’s beetroot. I’m only half a cliché."]},
		{"title":"Dead air",
		 "lines":[
			["rue","I wrote that song for my drummer. He died in a ferry accident the palace swears never happened."],
			["traveler","There’s a gap after the last note."],
			["rue","That was his bit. I leave him room. Last night someone filled it."],
			["rue","Six knocks. I used to hear that through the wall when the rent man was coming. It’s him."]],
		 "echo":["You stayed for the encore. All twelve seconds of it. You’re my favourite crowd.","Thanks for the pint. And for not asking if I sleep upside down."],
		 "options":["Knock back.","Leave him the last word."],
		 "answers":["He’ll know it’s me. I always come in half a beat late.","Yeah. For once in his miserable life I’ll let the bastard have a solo."]},
		{"title":"Guest list",
		 "lines":[
			["rue","He’s gone quiet. Left me his sticks in the tip jar. There’s a note wrapped around one."],
			["traveler","‘Quit playing my funeral, you miserable cow.’"],
			["rue","That’s my boy. I’m doing a new set tonight. I want you there."],
			["rue","To be painfully clear, I’m asking you on a date. If that’s weird, there’s a seat at the bar with your name on it."]],
		 "echo":["He answered you, by the way. Said your timing’s even worse than mine.","A whole bar full of drunks stayed quiet for him. I wish he’d seen it."],
		 "options":["Friends   /   I’ll take the bar stool.","Date   /   I’m yours after the set."],
		 "answers":["Good. I need someone to tell me if the new drummer’s shit.","During, too. The first one’s about you. Try not to look so bloody pleased."]}],
	"traveler":[
		{"title":"The fourteenth seat",
		 "lines":[
			["nysera","This brass token fell out of the bell. Taren scratched his initials into the back. They sold him seat fourteen."],
			["traveler","I walked that aisle before launch. Fourteen was empty."],
			["selene","Look at the time on the token. He boarded a minute after you crashed."],
			["liora","Thirteen sleeping passengers. A seat that stays empty. It’s a return ticket."],
			["kaia","Then we’re taking the bastard who punched it. Who do we tell first?"]],
		 "options":["Broadcast a warning to everyone.","Tell the families in secret."],
		 "answers":["The bells answer in thirteen voices. Then one more, laughing. Taren says, ‘You’re late, sis.’","A mother opens her door with a coat already on. ‘My boy said you’d come. He left his key.’"]}]
}
const AFTER := {
	"luma":["Six buns later, a caller asks you both to stop chewing into the mic.","Her antennae curl around your ears as she kisses you. You hear a tiny, delighted crackle."],
	"kesh":["You land an enormous pike. Kesh lets it go because it looks like the duke.","She leans in for a kiss. Her tail knocks the oars overboard. Neither of you goes after them."],
	"rue":["You get thrown out for heckling. Rue puts your name on the door for next week.","On the walk back, she hooks one finger in your belt loop. She doesn’t let go."],
	"pip":["At breakfast the kettle whistles a perfect distress call. Pip gives it a raise.","A kiss, a flash and the smell of hot copper. She apologizes for two of the three."],
	"branna":["You leave the last chair vacant. It scrapes a little closer to the fire.","Branna steals a kiss on the turn. You get your own back on the stairs."],
	"veyra":["By midnight you’ve delivered six letters and acquired a remarkably tipsy pigeon.","She kisses you in a room full of undelivered love letters. One less, she says."],
	"oriel":["The soup is terrible. Oriel asks for the recipe. She wants to see who else will fall for it.","You miss the last ferry. She swears she didn’t see that coming."],
	"nysera":["She saves you a seat on the roof. This time, when the knocking starts, you both answer.","She kisses you under a crooked gutter. Somewhere in the dark a bookie owes her money."],
	"kaia":["Kaia teaches you the obscenities in the watch anthem. You’re still humming it at breakfast.","The fiddle goes quiet. You keep dancing until the fire is a circle of red ash."],
	"selene":["You name three new constellations. The duke would be furious about two of them.","She tucks her freezing feet under your legs. Her laugh startles a whole tree of starlings."],
	"liora":["You come home with a half-eaten loaf and a healthy respect for geese.","On the walk home she takes your hand. Neither of you mentions the road ends a mile back."]
}
const ECHOES := {
	"luma":["Hold that thought. I’m getting the shipping forecast in my left feeler.","Come a little closer. I like the sound your heart makes when I do this."],
	"kesh":["Smells like wet dog. Shut up. That one’s me.","When we get out, you owe me another kiss. With both feet on dry land."],
	"rue":["If anything starts singing, I’m charging it rent.","If I die, take my bass. And don’t you dare write a ballad about me."],
	"pip":["I could make a lamp out of that. Or a small, localised disaster.","You know, in this light you look very kissable. Hold the torch still."],
	"branna":["Count your feet. I once got all the way back to the surface with three.","Keep your hand there. I can feel the beat through your fingers."],
	"veyra":["The toll’s paid. Don’t ask whose pocket it came out of.","You keep a very steady pulse when you’re holding my hand."],
	"oriel":["Both skies are quiet here. I could stay awhile.","In one future we kiss by this fire. I’m rather fond of that one."],
	"nysera":["Next time that thing bites you, hit back. I taught you how.","If you die before our next date, I’m hauling you back up here myself."],
	"kaia":["Dinner’s on me. You’re on washing up.","Thought I’d lost you back there. Come here, you beautiful idiot."],
	"liora":["Yes, I packed your antidote. No, it isn’t the wine.","Your pulse is up. Mine too. I’ll check again when we get home."],
	"selene":["You’ve got soot on your nose. Very distinguished.","One more turn under the stars. I owe you a dance."]
}

static func count(s: Dictionary, id: String) -> int:
	return s.bonds.get(id,[]).size()

static func affinity(s: Dictionary, id: String) -> int:
	if id=="nysera": return s.affection
	return mini(100,20*count(s,id)+int(s.gifts.get(id,[0,0])[0]))

static func dating(s: Dictionary, id: String) -> bool:
	if id=="nysera": return s.romance
	if s.relationships.has(id): return s.relationships[id]
	return count(s,id)==3 and s.bonds[id][2]==1

static func stage(s: Dictionary, id: String) -> String:
	if id not in s.party: return "Stranger"
	if dating(s,id): return "Dating"
	if count(s,id)==3 or affinity(s,id)>=60: return "Close friends"
	if affinity(s,id)>=25: return "Friend"
	return "Acquaintance"

static func gate(s: Dictionary, id: String, n: int, practice := false) -> String:
	if id not in TALES or id not in s.party: return "Recruit at Camp."
	if n<0 or n>=TALES[id].size(): return "No further scenes."
	if n>count(s,id): return "Read the previous scene."
	if practice or n<count(s,id): return ""
	if id==COUNCIL:
		if not WITNESSES.all(func(who): return who in s.party): return "Recruit Nysera, Kaia, Selene and Liora."
		if not s.recorder: return "Recover the flight recorder."
		if s.depths.clears==0: return "Defeat the Bell Keeper."
	if n==1 and not s.recorder and s.depths.best<2 and affinity(s,id)<28:
		return "Reach floor 2, find the recorder or earn 28 affinity."
	if n==2 and not s.case_closed and s.depths.clears==0:
		return "Report to the courier or defeat the Bell Keeper."
	return ""

static func conversation(s: Dictionary, id: String, n: int) -> Array:
	var tale: Dictionary = TALES[id][n]
	var lines := []
	for turn in tale.lines:
		if turn[0] in s.party: lines.append(turn)
	if n>0: lines.insert(0,[id,tale.echo[s.bonds[id][n-1]]])
	return lines

static func decision(s: Dictionary, id: String, n: int, answer: int, practice := false) -> bool:
	if answer not in [0,1] or n!=count(s,id) or gate(s,id,n,practice)!="": return false
	if not s.bonds.has(id): s.bonds[id] = []
	s.bonds[id].append(answer)
	if id=="nysera":
		s.affection = mini(100,s.affection+20)
		if n==2: s.romance = answer==1
	return true

static func change_bond(s: Dictionary, id: String, date: bool) -> bool:
	if count(s,id)!=3 or dating(s,id)==date: return false
	s.relationships[id] = date
	if id=="nysera": s.romance = date
	return true

static func gift_day(s: Dictionary, id: String) -> int:
	return s.gift_day if id=="nysera" else int(s.gifts.get(id,[0,0])[1])

static func gift(s: Dictionary, id: String, crop: String) -> bool:
	if id not in PERKS or id not in s.party or gift_day(s,id)==s.day: return false
	if crop not in ["sungrain","moonroot"] or s.inventory.get(crop,0)<1 or affinity(s,id)>=100: return false
	s.inventory[crop] -= 1
	var points := 8 if crop=="moonroot" else 4
	if id=="nysera":
		s.gift_day = s.day
		s.affection = mini(100,s.affection+points)
	else:
		var total := int(s.gifts.get(id,[0,0])[0])
		s.gifts[id] = [mini(100,total+points),s.day]
	return true

static func bonus(s: Dictionary, id: String, stats: Dictionary) -> void:
	if count(s,id)==3:
		var perk: Array = PERKS[id]
		stats[perk[0]] = stats.get(perk[0],0)+perk[1]

static func verdict(s: Dictionary) -> int:
	return int(s.bonds[COUNCIL][0]) if count(s,COUNCIL) else -1

static func valid(s: Dictionary) -> bool:
	# Validate choices and recompute their effects from the story data.
	for id in s.relationships:
		if id not in PERKS or not s.relationships[id] is bool: return false
		if not s.bonds.get(id) is Array or s.bonds[id].size()!=3: return false
	for id in s.gifts:
		if id not in s.party or id not in PERKS or id=="nysera": return false
		var record: Variant = s.gifts[id]
		if not record is Array or record.size()!=2: return false
		for i in 2:
			if not natural(record[i]): return false
			record[i] = int(record[i])
		if record[0]>100 or record[1]>s.day: return false
	for id in s.bonds:
		if id not in s.party or id not in TALES: return false
		var choices: Variant = s.bonds[id]
		if not choices is Array or choices.is_empty() or choices.size()>TALES[id].size(): return false
		for i in choices.size():
			if not natural(choices[i]) or choices[i]>1: return false
			choices[i] = int(choices[i])
		if id==COUNCIL and (not WITNESSES.all(func(who): return who in s.party) or not s.recorder or s.depths.clears==0): return false
		if id=="nysera" and (s.affection<20*choices.size() or (choices.size()==3 and s.romance!=s.relationships.get(id,choices[2]==1))): return false
		if choices.size()==2 and not s.recorder and s.depths.best<2 and affinity(s,id)<48: return false
		if choices.size()==3 and not s.case_closed and s.depths.clears==0: return false
	return true

static func natural(n: Variant) -> bool:
	return (n is int or n is float) and n>=0 and n<=1000000000 and n==floor(n)
