extends RefCounted
class_name LineDefs
## Everything anyone in the city says. Pure data: Dialogue picks the line,
## SpeakerPane shows it, docs/GLOSSARY.md lists it (tools/make_glossary.tscn
## rewrites that file; run it after changing anything here).
##
## A pool is an Array of variants of the same line. Where a tone matters the
## pools sit under a mood: "afraid", "aggressive", "respectful" or "neutral";
## a missing mood falls back to "neutral", then to whatever is there.
## A line's place in here is also its key (greet/owner/afraid/0), which is what
## a recorded voice will be filed under. So add new variants at the end.
##
## In the text: {boss} is "Mr. Hulahan"; {he} {He} {him} {his} is whoever the
## job was done to, or the late owner when the new one speaks.
## Every line is original to this game. Keep them to one short sentence or two.

const MOODS := {"afraid": "afraid of you", "aggressive": "hostile", "respectful": "respects you", "neutral": ""}

## Said when someone is picked on the map or in the pane.
const GREET := {
	## --- your own people
	"boss": {"neutral": [
		"A new country, and the same old trouble. Good.",
		"Right so. Where does the money go?",
		"I didn't cross an ocean to sweep floors.",
	]},
	"captain": {
		"neutral": ["Ready, boss.", "What do you need, chief?", "The boys are outside. Say where.", "Give me an address."],
		"aggressive": ["Who's asking for it?", "Tell me there's somebody to hit.", "We're wasting daylight, boss."],
		"respectful": ["Anything you want, boss. You know that.", "Say the word and it's done."],
	},
	"gangster": {
		"neutral": ["You want me, boss?", "I'm listening.", "Got nothing on tonight. Use me.", "Yeah, boss?"],
		"aggressive": ["Point me at him.", "My hands are getting soft here.", "Who do I see about it?"],
		"respectful": ["You looked after me, boss. I don't forget.", "Whatever it is, I'm in."],
	},
	"recruit": {"neutral": [
		"Heard you pay on time. That true?",
		"I can drive, I can fight, and I can shut up.",
		"I'm looking for steady work. It needn't be honest.",
	]},
	"jailed": {"neutral": [
		"I told them nothing, boss. How long till you get me out?",
		"The soup in here is a crime all by itself.",
	]},
	## --- owners. A neutral one talks shop: see BUSINESS.
	"owner": {
		"afraid": ["Please, no trouble. I've customers in.", "I know who you are. What do you want from me?", "Take what you came for and leave us be."],
		"aggressive": ["Get out of here, son.", "You've some nerve walking in here.", "I've thrown out bigger than you."],
		"respectful": ["{boss}! Sit down, it's on the house.", "Good to see you. The street's better for having you on it.", "For you, the door's always open."],
	},
	"paying": {
		"neutral": ["You'll get your envelope, same as last week.", "It's not collection day, is it?", "We're square, you and me."],
		"afraid": ["I've paid! Ask your man, I've paid!", "It's all there. Count it, please.", "Nobody here talked to anybody, I swear."],
		"aggressive": ["You've had your cut. Now get out of my light.", "I pay you. Nobody said I'd smile.", "Choke on it."],
		"respectful": ["Money well spent, {boss}. It's been quiet since.", "Your envelope's ready. There's a little extra in it."],
	},
	"holdout": {
		"aggressive": ["I'm not fucking paying!", "Not a cent. Not today, not ever.", "Bring all the boys you like. The answer's no."],
		"afraid": ["I can't pay, and I can't fight you. What do you want me to do?", "Just give me time. Please. One more week."],
	},
	"front": {
		"neutral": ["Books are clean, boss. The ones I'd show anybody.", "Quiet day. Nobody's asked about the back room.", "All in order here, boss."],
		"afraid": ["Everything's how you left it, sir. I didn't touch a thing."],
		"respectful": ["Best thing I ever did, selling to you."],
	},
	"rival": {"neutral": [
		"You're lost. Best get found somewhere else.",
		"You know whose place this is? Then you know where the door is.",
		"Drink up and go. The fellas in back don't like your face.",
	]},
	"landlord": {
		"neutral": ["Rent's due Friday, and no, I don't fix the boiler.", "Rooms by the week. No pets, no pianos.", "Wipe your feet. This is a respectable house."],
		"afraid": ["The tenants are good people. Leave the building out of it."],
		"aggressive": ["You don't live here, so you don't stand here."],
		"respectful": ["Need a room for one of your boys? No questions."],
	},
	## --- everyone else
	"citizen": {
		"neutral": ["Do I know you?", "Mind the tram, mister.", "Can't stop, I'm late already.", "Fine weather, if you like soot."],
		"afraid": ["I didn't see anything. I never see anything.", "Please, I've got a family.", "I was just crossing the street."],
		"aggressive": ["I know your sort. Keep walking.", "This was a decent street before you.", "What are you looking at?"],
		"respectful": ["God bless you, {boss}.", "My mother says you're a good man, whatever they print.", "Anything you need on this street, you ask me."],
	},
	"child": {
		"neutral": ["Got a nickel, mister?", "Are you a real gangster?"],
		"afraid": ["My ma says I'm not to talk to you."],
		"aggressive": ["My brother's bigger than you!"],
		"respectful": ["When I'm big I'm going to work for you!"],
	},
	"priest": {
		"neutral": ["The door is open, my son. So is the poor box.", "Mass is at ten. The roof is another matter.", "Confession is Saturday. I'd come early if I were you."],
		"afraid": ["Whatever you're here for, not in this house. I beg you."],
		"aggressive": ["I bury the men you make widows of. Good day to you."],
		"respectful": ["The new roof doesn't leak a drop. Your name was mentioned on Sunday.", "You're a puzzle, {boss}, but a generous one."],
	},
	"police": {
		"neutral": ["Move along there.", "Evening. Keep it an ordinary one.", "I've a long memory for faces."],
		"afraid": ["I never saw you, and you never saw me."],
		"aggressive": ["One slip, and I'll be there with the bracelets.", "The captain has your picture on his wall.", "Go on. Give me a reason."],
		"respectful": ["Nothing to report on this beat, {boss}. Nothing at all.", "I'm on my supper for the next hour, if that's any use to you."],
	},
}

## A neutral owner's greeting, by Business.EconType. (Landlords and priests
## have their own under GREET.)
const BUSINESS := {
	"OFFICE": ["Close the door. Now, what's the story?", "Nobody comes in here without a name."],
	"BAR": ["Lemonade, ginger beer or milk. That's the law, isn't it?", "We've sarsaparilla, and we've sorrow."],
	"POOL_HALL": ["Nickel a rack. Break a cue, buy a cue.", "Table four's crooked. So are most of the players."],
	"DELI": ["Pickles are fresh, the news is stale.", "Take a number. I don't care who you are."],
	"CAFE": ["Coffee's hot. The pie was yesterday's.", "Sit anywhere the ceiling isn't dripping."],
	"CONVENIENCE_STORE": ["Eggs are up two cents. Don't look at me like that.", "No credit. Not since March."],
	"RESTAURANT": ["Have you a reservation? No? Then have the soup.", "Kitchen shuts at ten, or when the cook quits."],
	"NIGHTCLUB": ["Band starts at nine. Trouble starts at eleven.", "Smile, friend, it's a two-dollar cover."],
	"CAR_WASH": ["Mud's a dime. Blood's extra.", "Leave the keys. She'll shine like a church window."],
	"BARBERSHOP": ["Shave and a trim? Sit back and tell me lies.", "I hear everything in this chair and repeat about half."],
	"SALON": ["A bob, is it? Half the city wants a bob.", "Sit down, love, that hat's doing you no favours."],
	"NAIL_TATTOO": ["Hearts, anchors or your mother's name.", "It only hurts while I'm doing it."],
	"GYM": ["Gloves are on the wall. Bring your own teeth.", "Three rounds, no biting, wipe up after."],
	"AUTO_BODY": ["It's the axle. It's always the axle.", "Bullet holes? I call that rust. Same price."],
	"CONTRACTOR": ["You want it good, or you want it by Tuesday?", "Bricks are honest. It's the invoices you watch."],
	"WASTE_HAULING": ["You'd be amazed what people throw out.", "Where there's muck there's me."],
	"REAL_ESTATE_AGENCY": ["Charming corner lot. Ignore the scorch marks.", "Everything's for sale. Some of it even legally."],
	"WHOLESALE_SUPPLIER": ["By the crate or not at all.", "Sign here. And here. Don't read that bit."],
	"VENDING_SUPPLIER": ["Penny in, gum out. A child could rob me, and they do.", "I've machines on every corner. Half of them work."],
	"HOLDING_COMPANY": ["We hold things. I'd rather not say what.", "Do you have an appointment?"],
	"PROPERTY_INVESTMENTS": ["Buy land, sir. They'll never vote it dry.", "The market only goes up. Everyone says so."],
	"FINANCIAL_SERVICES": ["Your money is safe as houses here.", "Deposits to the left. Questions to nobody."],
	"WAREHOUSE": ["If it's not on the manifest, it's not here.", "Mind the hoist. It dropped a piano last week."],
	"FACTORY": ["Forty men, two whistles, one of me. Be quick.", "Can't hear you. Nobody can. What?"],
	"DOCK_SHED": ["Tide's turning. Talk while I count.", "Crates come in, crates go out, some go missing."],
}

## The man given an order (the boss himself for money moves) takes it on.
## "any" is mixed in with each action's own.
const ACCEPT := {
	"any": ["I'll get it done.", "On it.", "Consider it handled.", "Good as done, boss."],
	"extort": ["I'll explain how insurance works.", "They'll pay. People do."],
	"intimidate": ["Just a chat. My kind of chat.", "I'll wear the good coat. It scares them more."],
	"assault": ["{He}'ll be eating through a straw.", "I'll bring the short stick."],
	"trash": ["Glass first. It gets their attention.", "I never liked the wallpaper in there."],
	"torch": ["Somebody bring matches.", "It'll be a warm night for it."],
	"kill": ["You're sure? Then don't tell me {his} kids' names.", "{He} won't see the weekend."],
	"raid": ["In, out, and nobody's a hero.", "I'll bring a big bag."],
	"attack": ["Every man we've got? About time.", "Tell the boys to say their prayers and load up."],
	"takeover": ["I'll bring the deed. {He} can bring the pen.", "Tell {him} to pack a bag. Or don't."],
	"scout": ["I'll sit across the road with a paper.", "{He} won't sneeze without me writing it down."],
	"fortify": ["Sandbags and coffee. We're not going anywhere.", "Nobody gets through that door."],
	"patrol": ["We'll stretch our legs and show our faces.", "A nice walk. With company."],
	"donate": ["Give, and see that it's talked about.", "It costs less than bullets."],
	"bribe": ["Every badge has a price on the back.", "One envelope, no note."],
	"open_business": ["An honest business. My mother would weep.", "Buy it. Cash, and no haggling."],
	"open_racket": ["Out front, trade. Out back, money.", "Put a good lock on it and a better man."],
	"upgrade": ["New paint, new lamps, new prices.", "Spend a little. It should look like it earns it."],
}

## How each order turned out: action -> outcome -> {doer, victim}. The doer is
## the man sent (or the boss); the victim the owner it was done to. "any" is
## where an outcome is looked up when the action has no lines of its own for it,
## or "money" when it was one of the boss's own moves.
## Outcomes come from ActionSystem.resolve and TurnManager._do_extort_list.
const OUTCOMES := {
	"any": {
		"done": {"doer": ["That's done, boss."]},
		"failed": {"doer": ["It went bad. Let's get out of here!", "Not this time, boss."]},
		"gave_in": {
			"doer": ["{He}'s folded. {He} pays from now on.", "That did it. We've got ourselves a customer."],
			"victim": ["Enough! Enough. I'll pay, God forgive me.", "All right, you win. Every week, you'll have it."]},
		"called_off": {"doer": ["No point now, boss. We turned the car round.", "Things changed. I called it off."]},
	},
	"money": {
		"failed": {"doer": ["It fell through. These things do."]},
		"called_off": {"doer": ["No deal. The ground shifted under it.", "Forget that one. Things changed."]},
		"broke": {"doer": ["The safe's too light for that this week.", "A grand plan, and no money to do it with."]},
	},
	"extort": {
		"paid": {
			"doer": ["They saw sense. First envelope's in my pocket.", "They're paying, boss.", "Easy. I barely took my hat off."],
			"victim": {
				"neutral": ["Fine. Call it rent.", "All right, all right. How much?", "Everyone else pays, I suppose."],
				"afraid": ["Okay, okay, Jesus Christ, take it, take it.", "Whatever you say. Just don't hurt anyone."],
				"aggressive": ["Take it. I hope it chokes you.", "You'll get your money. You'll get nothing else."],
				"respectful": ["For {boss}? Gladly. I sleep better already.", "I was wondering when you'd ask."]}},
		"hostile": {
			"doer": ["Told us to go to hell, boss. I counted three words I'd never heard.", "That one's going to be trouble."],
			"victim": {
				"aggressive": ["Get out of here, son.", "You want money? Work for it, like I do!", "Try it, and I'll break that arm for you."],
				"afraid": ["No. I... no. I can't. Go away!"],
			"respectful": ["I like you, {boss}. I won't pay you, but I like you."]}},
		"resisted": {
			"doer": ["Still no. It'll take more than talk.", "Dug in like a tick. We'll have to do some softening first."],
			"victim": {
				"aggressive": ["You again? I'm not fucking paying!", "Same answer as last week, and louder."],
				"afraid": ["I told you, I haven't got it! Leave me alone!"],
			"respectful": ["You're a decent man, so take a decent no."]}},
		"guarded": {
			"doer": ["Somebody else's boys were on the door.", "Place is spoken for, and they weren't shy about it."],
			"victim": {"neutral": ["I've got protection already. Take it up with them."]}},
	},
	"intimidate": {"done": {
		"doer": ["I straightened {his} collar. {He} got the idea.", "We talked. Well, I talked."],
		"victim": {
			"afraid": ["I heard you. I heard you! Please go.", "He knew the name of my daughter's school."],
			"aggressive": ["Big talk. Come back when you mean it.", "I've been threatened by better men, in two languages."],
			"respectful": ["I spoke up for you on this street. More fool me."]}}},
	"assault": {"done": {
		"doer": ["The boss sends his regards.", "{He}'ll live. {He}'ll limp, but {he}'ll live."],
		"victim": {
			"afraid": ["Not the hands, please, I need my hands!", "Stop! Stop it! What do you want?"],
			"aggressive": ["Is that... all you've got?", "I'll remember your face, you son of a bitch."],
			"respectful": ["I told people you were one of the good ones."]}}},
	"trash": {"done": {
		"doer": ["Mind the glass on your way out.", "Redecorated the place. No charge."],
		"victim": {
			"afraid": ["Eleven years I built this. Eleven years.", "Everything's broken. Everything."],
			"aggressive": ["You'll pay for every plate, you animals!", "I've a broom and a bad temper. Get out!"],
			"respectful": ["Why? I'd have done anything you asked. Why?"]}}},
	"torch": {
		"done": {
			"doer": ["The boss sent this.", "You can see it from the river, boss."],
			"victim": ["It's gone. It's all gone.", "Water! Somebody! Oh God, it's all gone."]},
		"failed": {
			"doer": ["Let's get out of here!", "Fire wagon was round the corner. Rotten luck."],
			"victim": ["It's still standing! You hear me? Still standing!", "The whole street brought buckets. The whole street!"]}},
	"kill": {
		"done": {
			"doer": ["It's finished. Nobody saw a face.", "{He} won't be opening tomorrow."],
			"victim": ["They told me it's mine now. I don't want any trouble. I'll do what you say.", "We buried {him} this morning. What do you want from us?"]},
		"failed": {
			"doer": ["{He} moved. Go, go, get in the car!", "I missed, boss. I don't know how."],
			"victim": ["I'm alive, you bastards! And I'm telling the police everything!", "You should have aimed better. Now I'm going to talk."]}},
	"raid": {
		"done": {
			"doer": ["Everything in the till, and a ham.", "Nobody move, nobody bleed. It went like that."],
			"victim": {
				"afraid": ["Take it! Just point that thing somewhere else!", "That's the rent. That's all of the rent."],
				"aggressive": ["I hope you're proud. That's a week's wages for four people."],
			"respectful": ["You could have asked me for it, {boss}. I'd have given it."]}},
		"failed": {
			"doer": ["{He} had a shotgun under the counter! Back in the car!", "Who keeps a gun behind the bread?"],
			"victim": ["Come back any time. I've got the other barrel.", "Run! Go on, run, you cowards!"]},
		"police": {
			"doer": ["Cops! Out the back, out the back!", "Nobody knows us on that street, boss. Somebody rang the precinct before we'd our hats off."],
			"victim": ["Officer! Over here! That's them!", "The police come when I call. Remember that."]},
		"rivals": {
			"doer": ["There were men sitting inside, boss, and they weren't customers.", "That place is spoken for. They made sure we knew it."],
			"victim": ["You see? This is what I pay them for.", "My friends in the back would like a word with you."]},
		"neighbours": {
			"doer": ["The whole street came out, boss. Rolling pins, the lot.", "I can't shoot a grandmother. We left."],
			"victim": ["That's my neighbors out there. All of them. Now get out.", "You picked the wrong street, mister."]},
		"empty": {
			"doer": ["Eleven cents and a button, boss. That was the till.", "{He}'d been to the bank already. We were an hour late."],
			"victim": ["Look all you like. It went to the bank this morning.", "You're robbing me? Get in line behind the landlord."]},
		"own_kept": {
			"doer": ["Robbed one of our own. {He} took it as a lesson."],
			"victim": ["But I pay you! All right. All right. I understand."]},
		"own_lost": {
			"doer": ["{He}'s finished with us, boss. Can't say I blame {him}."],
			"victim": ["I pay you to stop this! Not one more cent, you hear me?"]}},
	"attack": {
		"took": {
			"doer": ["Place is ours. Somebody mop the floor.", "New management, boss."],
			"victim": ["Don't shoot! I only run the place for them. I can run it for you."]},
		"destroyed": {
			"doer": ["There's nothing left to take, boss. That was the idea.", "They'll need a new address."],
			"victim": ["You've started something now. You know that?"]},
		"failed": {
			"doer": ["Too many of them! Fall back!", "They were waiting for us, boss. We lost good men."],
			"victim": ["That all you brought? Send flowers next time.", "Crawl home and tell them how it went."]}},
	"takeover": {
		"took": {
			"doer": ["{He}'s on the sidewalk and we're behind the counter.", "Changed the locks already, boss."],
			"victim": {
				"afraid": ["Let me get my coat. Please, just my coat.", "Take the keys. Take them. I never want to see the place again."],
				"aggressive": ["My name's over that door! You hear me? Mine!", "Enjoy it. I'll be back with a crowbar."],
				"respectful": ["I'd have sold to you, {boss}. You only had to ask."]}},
		"signed": {
			"doer": ["{He} signed. Didn't even read it.", "Not a hand laid on {him}. {He} had the pen out before I sat down."],
			"victim": ["There. It's signed. Now will you leave us be?", "It's only a building. That's what I'll tell the family. It's only a building."]},
		"failed": {
			"doer": ["We got as far as the door, boss. Then the door hit back.", "{He}'s barricaded in. We'll have to wear {him} down first."],
			"victim": ["You'll carry me out of here in a box, and not today!", "Tell your boss it's not for sale, and it's not for stealing."]}},
	"scout": {"done": {
		"doer": ["I know when {he} opens, when {he} shuts and where {he} sleeps.", "Sat there all week. I could draw you the place."]}},
	"fortify": {"done": {
		"doer": ["Let them come. We've a man on every window.", "Nobody's getting in there without knocking."],
		"victim": {"neutral": ["Is all this going to be bad for trade?", "I'll sleep tonight, at least. Thanks, {boss}."]}}},
	"patrol": {"done": {
		"doer": ["Walked the lot. Folks were very polite.", "All quiet, and they know why."]}},
	"donate": {"done": {
		"doer": ["Let them say what they like about me now.", "Good deeds. They even feel like it, for a minute."],
		"church": ["The parish will remember this, and so will I.", "God sees where it came from, {boss}. I shan't ask."],
		"soup_kitchen": ["That's two hundred dinners. Two hundred, {boss}!"],
		"orphanage": ["The little ones drew you a picture. You're the tall one."],
		"newspaper": ["Page one: local businessman, big heart. Leave the rest to us."],
		"radio": ["And tonight's program comes to you with the compliments of {boss}!"]}},
	"bribe": {"done": {
		"doer": ["It's a pleasure doing business with the law.", "He counted it twice. An honest man."],
		"grease": ["Funny thing, that whole file has gone missing.", "Paperwork burns lovely in this weather."],
		"look_away": ["My boys have terrible eyesight on that beat."],
		"dirty_cops": ["Anyone bothers your places there, he bothers us."],
		"stop": ["No envelope? Then I've started noticing things again."]}},
	"open_business": {"done": {
		"doer": ["Signed and paid for. I'm a respectable man.", "Mine, down to the doorknob."],
		"victim": ["It's yours. I'll keep it running, if you'll keep me on.", "A fair price. I expected worse, to tell the truth."]}},
	"open_racket": {"done": {
		"doer": ["The back room's open. Knock twice.", "Now it's a business."]}},
	"upgrade": {"done": {
		"doer": ["Look at that. You'd nearly pay the prices.", "It'll earn that back by the summer."],
		"victim": {"neutral": ["Customers are asking who died and left us money.", "I've never seen the place so full."]}}},
}

## What rival gangs do to you: "messenger" is one of your own, "victim" whoever
## has the place. {rival} is the gang.
const RIVALS := {
	"siege": {
		"took": {"messenger": ["{rival} took the place, boss. We couldn't hold it.", "They came with everything, boss. It's {rival}'s now."]},
		"failed": {"messenger": ["{rival} came for us, boss. They went home lighter.", "Still ours. Tell {rival} to bring more men next time."]}},
	"squeeze": {"done": {
		"messenger": ["{rival} are leaning on our people, boss. This one pays them now."],
		"victim": ["They said you couldn't protect me. And where were you?", "I pay {rival} now. What was I to do?"]}},
}

## What the law does to you at the end of a week.
const POLICE := {
	"arrested": {
		"victim": ["Get your hands off me! Call the boss! Somebody call the boss!", "I want a lawyer, and I want my hat.", "I don't know any {boss}. Never heard of him."],
		"police": ["In the wagon, sunshine.", "You're pinched. Mind your head."]},
	"raided": {"police": ["This is a raid! Everybody against the wall!", "Padlock it. All of it."]},
	"indicted": {"police": ["{boss}? You'd better come with us."]},
}

## Word from a racket your crews have stopped visiting (RacketCare), for each
## RacketDefs id. {gang} is the nearest rival; every list needs a line without it.
const NEGLECT := {
	"speakeasy": {
		"slipping": ["You got to start showing your face in this bar. Half of them are drinking on the cuff. I think I even saw one of {gang} at the back table.",
			"Fellas are bringing their own bottles in, {boss}. Nobody's here to tell them no."],
		"fading": ["I poured four drinks tonight, {boss}, and two were mine."]},
	"moonshine_still": {
		"slipping": ["Nobody's been by the still in weeks. Jars are walking off, and I'm not a big man, {boss}.",
			"One of {gang} was sniffing round the still. Said he liked the smell."],
		"fading": ["The mash has turned and the fire's out. Send somebody, or I'm pouring it down the drain."]},
	"brewery": {
		"slipping": ["Barrels are going out the side door, {boss}, and not to our customers.",
			"One of {gang} had a tour of the vats. I don't know who let him in. Nobody's here to stop him."],
		"fading": ["The vats are cold and the brewer's looking for honest work."]},
	"distillery": {
		"slipping": ["The men are watering the good stuff, {boss}, and drinking the difference. They need to see you.",
			"One of {gang} wanted to know how many cases we run. He knew already."],
		"fading": ["Not a drop this week. Copper that size makes an awful lonely sound."]},
	"rum_running": {
		"slipping": ["The boats come in and nobody's here to count the crates, {boss}. So the crates come up short.",
			"One of {gang} was waving a lantern on our stretch of water. A boat went to him."],
		"fading": ["No boats tonight, nor last night. The skippers think we've shut."]},
	"import_ring": {
		"slipping": ["The customs man wants his envelope from a face he knows, {boss}. He hasn't seen one in weeks.",
			"A cargo was signed for by {gang}. Our cargo, our pier."],
		"fading": ["The ships tie up at somebody else's pier now, {boss}. I just watch them."]},
	"card_games": {
		"slipping": ["You got to start showing your face around this card game. People are stopping to pay. I think I even saw one of {gang} over here.",
			"They're playing on promises, {boss}. A promise is no good to the house."],
		"fading": ["It's two old fellas playing for matches now, {boss}."]},
	"dice_games": {
		"slipping": ["Somebody's brought his own dice, {boss}, and nobody's here to check them.",
			"One of {gang} was holding the stakes last night. Our stakes."],
		"fading": ["The blanket's rolled up. They shoot craps down the street now."]},
	"gambling_den": {
		"slipping": ["The big losers have noticed nobody comes to collect, {boss}. They're losing bigger.",
			"One of {gang} stood by the wheel all evening, counting. He wasn't counting his chips."],
		"fading": ["The wheel hasn't turned since Tuesday. I dust it."]},
	"numbers_racket": {
		"slipping": ["The runners are coming in light, {boss}. They know nobody's checking the slips.",
			"Two of my runners are carrying slips for {gang} as well. They didn't even hide it."],
		"fading": ["I had nine bets today. My own mother plays somewhere else."]},
	"prizefight_ring": {
		"slipping": ["The fighters want to know who's paying them, {boss}. So do I. Come and stand ringside.",
			"One of {gang} told my best boy when to fall down. He fell down."],
		"fading": ["No crowd, no purse, no fighters. It's just a rope and a floor."]},
	"casino": {
		"slipping": ["The dealers are dealing to their cousins, {boss}. A place like this wants watching.",
			"One of {gang} took the good table and asked for the manager. I said you were busy."],
		"fading": ["The carriage trade's gone home, {boss}. I've sent the band home too."]},
	"brothel": {
		"slipping": ["My girls want a man on the door, {boss}, and there hasn't been one in weeks.",
			"One of {gang} offered to mind the house for me. I didn't care for how he said it."],
		"fading": ["Three rooms empty and the rest packing. I can't keep a house nobody protects."]},
	"grifters": {
		"slipping": ["The boys are working the crowds, {boss}, and keeping the lot. Who's to stop them?",
			"My best dip is showing his takings to {gang} now. Says at least they turn up."],
		"fading": ["There's one lad left on the corner, and I think he's robbing us."]},
	"counterfeit_press": {
		"slipping": ["Fellas are taking samples home, {boss}. Then spending them. Come and put a scare in somebody.",
			"One of {gang} asked me what I print. I said wedding cards. He laughed too long."],
		"fading": ["Out of ink, out of paper, and the printer's gone back to wedding cards."]},
	"loan_shark": {
		"slipping": ["They owed six by Friday, {boss}. It's Monday, and nobody's scared.",
			"Folks are paying off {gang} first and us after. They know who'll come knocking."],
		"fading": ["The book's full of names and the drawer's empty, {boss}."]},
	"insider_trading": {
		"slipping": ["Our friends on the exchange have stopped ringing, {boss}. They like to be taken to lunch.",
			"I hear one of {gang} is getting the tips before we do. That's rather the whole business."],
		"fading": ["I read it in the paper this morning, {boss}, same as everybody else."]},
	"teamsters": {
		"slipping": ["The drivers are missing their dues, {boss}. They say the union's never at the union hall.",
			"One of {gang} stood on a truck and made a speech. They clapped."],
		"fading": ["The hall's empty and the trucks are rolling without us."]},
}

## People who speak for a place rather than being one citizen: name -> face
## (a Portraits.KINDS kind).
const STOCK := {
	"church": ["The parish priest", "priest"],
	"soup_kitchen": ["The soup kitchen", "woman"],
	"orphanage": ["The matron", "older-woman"],
	"newspaper": ["The editor", "businessman"],
	"radio": ["The announcer", "young-man"],
	"police": ["The desk sergeant", "police"],
}
