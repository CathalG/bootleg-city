extends RefCounted
class_name VoiceDefs
## The rest of what people say, beside LineDefs: how each community talks
## (GROUPS), what bystanders make of each action (REACT), and what a gangster
## says while he's at it (DOING). Same rules as LineDefs: pools of variants,
## moods, {boss} and {he}, new variants at the end, everything original. A line
## that starts with ~ is only for someone born abroad (Person.born_abroad).
##
## Nobody has lines of their own. Each citizen draws from the pools that fit
## them: community first, then trade, age and how they feel about you.
## The voices differ by word choice, worry and the odd word from home, never by
## spelled-out accents. These are people, not turns; keep them that way.

## Which kind of thing an action is to someone watching. Fire and killing are
## kinds of their own.
const KINDS := {
	"assault": "violence", "trash": "violence", "raid": "violence", "attack": "violence", "takeover": "violence",
	"torch": "torch", "kill": "kill", "extort": "squeeze", "intimidate": "squeeze",
	"donate": "kindness", "bribe": "law", "scout": "presence", "patrol": "presence", "fortify": "presence",
	"open_business": "trade", "open_racket": "trade", "upgrade": "trade",
}

## By PopulationDefs.GROUPS key.
##   greet   picked on the map: mixed with LineDefs.GREET for citizens, and for
##           owners and landlords who feel strongly about you
##   react   seeing something done, by KINDS
##   victim  an owner it was done to: "torch", or "hurt" for the other violence
##   work    one of your own men from this community, picked or given an order
const GROUPS := {
	"irish": {
		"greet": {
			"neutral": ["Grand day, for them that has the time.", "You've the look of a man with a story. I've no time for it."],
			"afraid": ["I saw nothing, heard nothing, and I'm away home.", "Ah now, I've children waiting on their tea."],
			"aggressive": ["~We'd landlords like you at home. We ran them out.", "Your mother must be fierce proud."],
			"respectful": ["God bless the work, {boss}.", "You're one of our own, and we don't forget it."]},
		"react": {
			"violence": ["Holy Mother, would somebody not stop them?"],
			"torch": ["Jesus, Mary and Joseph, the whole place is going up!", "Get the children out! Knock on every door!"],
			"kill": ["Lord have mercy on {him}. Somebody go for Father."],
			"squeeze": ["~Another hand out for the rent. It's home from home."],
			"kindness": ["Fair play to him. There's many a rich man wouldn't."]},
		"victim": {
			"torch": ["My father's name was over that door. God forgive you."],
			"hurt": ["May you never have a day's luck from it!"]},
		"work": ["Say the word and I'm your man.", "Sure, what else would I be doing?"],
	},
	"italian": {
		"greet": {
			"neutral": ["You look hungry. Everybody in this city looks hungry.", "Good morning. You want something, or you're just standing?"],
			"afraid": ["I mind my own business. My family, my work, that's all.", "Madonna. Please, not in front of the children."],
			"aggressive": ["~I crossed an ocean to get away from men like you.", "My nonna would chase you with a spoon."],
			"respectful": ["{boss}, you come eat with us on Sunday. I insist.", "My house is your house. I mean it."]},
		"react": {
			"violence": ["Basta! Enough! {He}'s had enough!"],
			"torch": ["Madonna mia, fire! Fire!", "Water! Everybody, buckets, quick!"],
			"kill": ["{He} has a family. Somebody has to tell the family."],
			"squeeze": ["First they ask nicely. I know this song."],
			"kindness": ["A man who gives like that, I light a candle for him."]},
		"victim": {
			"torch": ["Twenty years of my life, and it burns in ten minutes."],
			"hurt": ["You have no shame. No shame at all!"]},
		"work": ["For you, boss, with pleasure.", "I know a guy on that street. I know a guy on every street."],
	},
	"jewish": {
		"greet": {
			"neutral": ["You're buying, or you're keeping me company?", "How am I? Don't ask. Better you should ask tomorrow."],
			"afraid": ["~Please. We came here so nobody should knock at night.", "Whatever it is, I don't know from it."],
			"aggressive": ["My family outlasted a tsar. We'll outlast you.", "For this kind of nerve there should be a tax."],
			"respectful": ["You should live and be well, {boss}.", "A mensch. I said it at supper, and nobody argued."]},
		"react": {
			"violence": ["Look at this. In daylight, like it was nothing."],
			"torch": ["Gevalt, there's people upstairs! Wake them, wake everybody!", "~I've seen a street burn before. I hoped never again."],
			"kill": ["{He} said good morning to me. This morning, {he} said it."],
			"squeeze": ["There's always somebody with his hand out. Only the hats change."],
			"kindness": ["So he gives. Let him give. The children eat either way."]},
		"victim": {
			"torch": ["~Everything we carried here was in that room. Everything."],
			"hurt": ["You feel big now? You should be ashamed."]},
		"work": ["I've figured the angles. It can be done.", "You want it quick, or you want it smart?"],
	},
	"german": {
		"greet": {
			"neutral": ["Good day. I am due at work in six minutes.", "The street was swept this morning. Please keep it so."],
			"afraid": ["I want no trouble. I have papers, I have work, I have a clean name.", "Please, let me pass."],
			"aggressive": ["There are rules here. You will learn them.", "Honest people work for their money. You should try it."],
			"respectful": ["You keep your word, {boss}. That is worth something.", "Good order on this street, since you came."]},
		"react": {
			"violence": ["This is a disgrace. Somebody will answer for it."],
			"torch": ["Mein Gott, it is spreading! Wet the roofs!", "Make a line! Pass the buckets! Quickly!"],
			"kill": ["Cover {him}. Have some decency, cover {him}."],
			"squeeze": ["A tax with no receipt. I know what to call that."],
			"kindness": ["Money well spent. I would have asked for a receipt."]},
		"victim": {
			"torch": ["I laid that floor myself. Every board."],
			"hurt": ["I shall remember every one of your faces."]},
		"work": ["It will be done properly.", "I have a plan. Also a second plan."],
	},
	"polish": {
		"greet": {
			"neutral": ["Twelve hours at the yards. Whatever it is, ask me Sunday.", "Good day to you. Cold wind, no?"],
			"afraid": ["Please, there's a baby coming at home. Let me by.", "I say nothing to nobody. You have my word."],
			"aggressive": ["Three empires could not move us. You think you can?", "Go on, pick on somebody who works for a living."],
			"respectful": ["Sto lat, {boss}. May you live a hundred years.", "My mother put you in her prayers, right after the Pope."]},
		"react": {
			"violence": ["Leave {him} be! What did {he} ever do to you?"],
			"torch": ["Matko Boska, the roof is catching!", "My cousin lives next door! Let me through!"],
			"kill": ["Take your hat off. That was a person."],
			"squeeze": ["We work, they collect. Same as the old country."],
			"kindness": ["That is a week of bread for somebody. God sees it."]},
		"victim": {
			"torch": ["We saved nine years for this. Nine years."],
			"hurt": ["Do your worst. I still know what is right."]},
		"work": ["Heavy work? Good. I like heavy work.", "Tell me once. It is enough."],
	},
	"russian": {
		"greet": {
			"neutral": ["You call this cold? This is spring.", "~I worked for a count once. Now I wait for the tram."],
			"afraid": ["~I have met men with your eyes before. I left the country.", "Take the hat, take the coat. Leave me the way home."],
			"aggressive": ["~I walked across Siberia. You, I can walk around.", "~Your threats are small. I grew up with large ones."],
			"respectful": ["We should drink to your health, {boss}. Twice, to be safe.", "~At home we would call you a serious man. It's a compliment."]},
		"react": {
			"violence": ["~So. It is the same here."],
			"torch": ["Bozhe moi. Stand back, the windows will go!", "~I have seen palaces burn. It never sounds different."],
			"kill": ["Close {his} eyes, somebody. Please."],
			"squeeze": ["Pay, or don't pay. Either way you do not sleep."],
			"kindness": ["Perhaps he has a soul after all. A small one."]},
		"victim": {
			"torch": ["~Second time I lose everything. The second time is quieter."],
			"hurt": ["You are not the first. You are not even the worst."]},
		"work": ["Is it dangerous? Good, I was getting bored.", "I will go. I dress warm, and I go."],
	},
	"black": {
		"greet": {
			"neutral": ["Afternoon. You're a long way from your side of town.", "Choir practice at six, second shift at eight. Make it quick."],
			"afraid": ["I don't want any part of this. I've got people depending on me.", "Mister, I'm just trying to get home."],
			"aggressive": ["My folks didn't come north to bow to the likes of you.", "This is our block. We built it and we'll keep it."],
			"respectful": ["You've done right by us, {boss}. Folks noticed.", "Come by on Sunday. There's a plate with your name on it."]},
		"react": {
			"violence": ["Lord, look at that. Somebody's child, being done that way."],
			"torch": ["Lord have mercy, that's fire! Who's still inside?", "Get Mrs. Tate's boys off the third floor! Move!"],
			"kill": ["Somebody hold {his} hand. Don't let {him} lie there alone."],
			"squeeze": ["Working people pay twice for everything. Always did."],
			"kindness": ["Well now. That'll feed some folks, and I won't say otherwise."]},
		"victim": {
			"torch": ["Built it with my own two hands. I can build it again, too."],
			"hurt": ["I've stood up to worse than you, and I'm still standing."]},
		"work": ["I've got you, boss. Smooth and quiet.", "Tell me where, and I'll have it done by supper."],
	},
	"chinese": {
		"greet": {
			"neutral": ["Good morning. If it's about the laundry, Thursday.", "You're standing in my light, friend."],
			"afraid": ["We keep to ourselves here. Please, let it stay that way.", "I have a father to support. I can't have trouble."],
			"aggressive": ["We've been told to leave by professionals. We're still here.", "The family association will hear about this."],
			"respectful": ["You're welcome here, {boss}. Have some tea before you go.", "My uncle speaks well of you, and he speaks well of nobody."]},
		"react": {
			"violence": ["Come inside. Shut the door. Don't let them see you looking."],
			"torch": ["Fire! Wake the men upstairs, they work nights!", "Wet the blankets! It'll jump the alley!"],
			"kill": ["Send word to {his} family. They shouldn't hear it from a newspaper."],
			"squeeze": ["The city charges us, the police charge us, and now him."],
			"kindness": ["A gift is a gift. We'll remember it at New Year."]},
		"victim": {
			"torch": ["Four of us shared that shop. Four families."],
			"hurt": ["Break what you like. You won't see me kneel."]},
		"work": ["Leave it with me. Nobody notices me until it's done.", "I've already walked the street twice. I'm ready."],
	},
	"american": {
		"greet": {
			"neutral": ["Good day. I don't believe we've been introduced.", "I'm expected at the office, if you'll excuse me."],
			"afraid": ["I have a wallet. Take it, and let's say no more.", "I really don't want to be involved."],
			"aggressive": ["My family has lived here since 1790. Yours is just passing through.", "I dine with a judge, you know."],
			"respectful": ["{boss}! The committee would love to have you at dinner.", "Whatever they say at the club, I find you perfectly civil."]},
		"react": {
			"violence": ["Good heavens. Is nobody going to telephone the police?"],
			"torch": ["Fire! For God's sake, somebody ring the alarm!", "Stand back, stand back! The whole front's coming down!"],
			"kill": ["Dear God. Don't look, darling. Don't look."],
			"squeeze": ["This sort of thing never used to happen on our side of town."],
			"kindness": ["Generous, I'll grant him that. One does wonder where it comes from."]},
		"victim": {
			"torch": ["My grandfather opened those doors. I shall have to tell my father."],
			"hurt": ["You'll hear from my attorney! Do you understand me?"]},
		"work": ["Consider it a gentleman's agreement.", "I know the type. Leave him to me."],
	},
}

## A bystander on what they've just seen, by action and mood. Mixed with their
## community's own words (GROUPS react) for the kind of thing it is.
const REACT := {
	"extort": {
		"neutral": ["That's the insurance man. The other kind."],
		"afraid": ["Don't stare. They'll do our door next."],
		"aggressive": ["Robbers with clean collars. Don't give them a cent!"],
		"respectful": ["Pay him. It's the only money on this street that buys anything."]},
	"intimidate": {
		"neutral": ["That didn't look like a friendly chat."],
		"afraid": ["Did you see {his} face? White as a plate."],
		"aggressive": ["Big man, scaring shopkeepers!"],
		"respectful": ["{He} should have listened the first time."]},
	"assault": {
		"neutral": ["Somebody get {him} a doctor."],
		"afraid": ["Oh God, there's blood. Keep walking, keep walking."],
		"aggressive": ["Four against one! Is that how you do it?"],
		"respectful": ["{He} must have done something. {boss} isn't like that."]},
	"trash": {
		"neutral": ["There goes the window. There goes the other window."],
		"afraid": ["Get away from the glass! Get back!"],
		"aggressive": ["Who's going to pay for that, you thugs?"],
		"respectful": ["Shame about the shop. It'll be settled, you'll see."]},
	"torch": {
		"neutral": ["Fire! There's a fire!", "Somebody ring for the engines!", "Did you see that? He threw it from across the street!"],
		"afraid": ["Run! Run, before it reaches us!", "I didn't see who. I didn't see anybody!"],
		"aggressive": ["Murderers! There are families on this street!", "I saw you! I saw your face!"],
		"respectful": ["They were warned. Still, I wouldn't wish that on anyone."]},
	"kill": {
		"neutral": ["Is {he}... Somebody check if {he}'s breathing."],
		"afraid": ["I was never here. You never saw me here."],
		"aggressive": ["Butchers! {He} never hurt a soul!"],
		"respectful": ["I won't say who. But I won't sleep tonight."]},
	"raid": {
		"neutral": ["They're robbing the place! In broad daylight!"],
		"afraid": ["They've got guns. Get down, get down!"],
		"aggressive": ["Thieves! Somebody stop that car!"],
		"respectful": ["Leave it. They're after the till, not us."]},
	"attack": {
		"neutral": ["That's not a car backfiring. That's not a car!"],
		"afraid": ["Get under something! Stay down!"],
		"aggressive": ["Shoot each other somewhere else!"],
		"respectful": ["Good. That other crowd had it coming."]},
	"takeover": {
		"neutral": ["They went in as customers. I don't think they're coming out as customers."],
		"afraid": ["They've put {him} out of {his} own shop. Say nothing."],
		"aggressive": ["That's {his} place! You can't just take it!"],
		"respectful": ["New owner. I'd say the hours will improve."]},
	"scout": {
		"neutral": ["Same fella, same newspaper, three hours now."],
		"afraid": ["Somebody's watching the shop. Pull the blind."],
		"aggressive": ["Can I help you, or are you just nailed there?"],
		"respectful": ["That's one of {boss}'s. Bring him a coffee."]},
	"fortify": {
		"neutral": ["Sandbags? Is there a flood coming?"],
		"afraid": ["If they need all that, I don't want to live next door."],
		"aggressive": ["It's a street, not a fort!"],
		"respectful": ["Safest corner in the city, that."]},
	"patrol": {
		"neutral": ["There they go again, taking the air."],
		"afraid": ["Cross over. Don't look at them."],
		"aggressive": ["You don't own the pavement!"],
		"respectful": ["I leave my door unlocked since they started walking by."]},
	"donate": {
		"neutral": ["Free soup or a new roof, I'm not asking questions."],
		"afraid": ["What does he want for it, though?"],
		"aggressive": ["Blood money. It spends the same, but it's blood money."],
		"respectful": ["That's {boss} for you. Doesn't even wait for thanks."]},
	"bribe": {
		"neutral": ["Funny, that policeman's suddenly very fond of the river view."],
		"afraid": ["If the police are his, who do we call?"],
		"aggressive": ["Bought and paid for, badge and all."],
		"respectful": ["At least he pays them to leave us alone too."]},
	"open_business": {
		"neutral": ["New name over the door, I see."],
		"afraid": ["Be polite in there from now on. Very polite."],
		"aggressive": ["That used to be an honest shop."],
		"respectful": ["About time somebody with money took that place on."]},
	"open_racket": {
		"neutral": ["Lot of people going in there. Not many bags coming out."],
		"afraid": ["I don't know what's in the back. I don't want to know."],
		"aggressive": ["We all know what goes on in that back room!"],
		"respectful": ["Knock twice and say I sent you."]},
	"upgrade": {
		"neutral": ["Very fancy. I suppose the prices are fancy too."],
		"afraid": ["Nice lamps. I wonder who paid for them."],
		"aggressive": ["You can paint it. It still stinks."],
		"respectful": ["Look at that! The whole street looks better for it."]},
}

## Children, priests and policemen see things their own way, by KINDS. A
## policeman you pay is under "respectful".
const ROLE_REACT := {
	"child": {
		"violence": ["Ma! Ma, they're fighting!"],
		"torch": ["Look at the fire! Look how big it is!", "Is there somebody in there, mister?"],
		"kill": ["Why isn't {he} getting up?"],
		"squeeze": ["Why's {he} giving that man money?"],
		"kindness": ["Is it for us? All of it?"],
		"law": ["That cop just got a present!"],
		"presence": ["Are those real gangsters? Can I hold the hat?"],
		"trade": ["Will they have candy?"]},
	"priest": {
		"violence": ["Stop this! In God's name, stop!"],
		"torch": ["Is everyone out? Tell me everyone is out!"],
		"kill": ["Let me through. Let me pray with {him}."],
		"squeeze": ["The wages of that, my son, are not paid in dollars."],
		"kindness": ["Charity covers a multitude of sins. He'll need it to."],
		"law": ["Render unto Caesar. I don't believe that's what was meant."],
		"presence": ["Walk in peace, lads. I'd settle for walking past."],
		"trade": ["An honest trade is a fine thing. If it is one."]},
	"police": {
		"violence": {"neutral": ["Break it up! Break it up, all of you!"], "respectful": ["I'll walk round the block. Slowly."]},
		"torch": {"neutral": ["Get back, all of you! Who saw this start?", "Ring for the engines! And nobody leaves!"], "respectful": ["Bad wiring, I'd say. I'll write down bad wiring."]},
		"kill": {"neutral": ["Nobody move! Nobody touch {him}!"], "respectful": ["Heart trouble, was it? I'll put down heart trouble."]},
		"squeeze": {"neutral": ["You want to make a complaint, or you want to stay healthy?"], "respectful": ["I see two friends having a chat."]},
		"kindness": {"neutral": ["Buying himself a halo. I've seen it done."], "respectful": ["There's a fund for police widows too, {boss}. Just saying."]},
		"law": {"neutral": ["I know which of my lads take it. I know every one."], "respectful": ["Pleasure, {boss}. Same time next week."]},
		"presence": {"neutral": ["Keep moving, boys. Hands where I can see them."], "respectful": ["Evening, lads. Quiet night, thanks to you."]},
		"trade": {"neutral": ["I'll be looking in on that place. Often."], "respectful": ["Grand opening, is it? I'll not be wanting to see the back."]}},
}

## Your man, in the middle of it. "neutral" suits anyone; hotheads and
## loyal men mix in their own. Money moves are the boss's.
const DOING := {
	"extort": {
		"neutral": ["Nice place. Be a shame if it had a run of bad luck.", "Same day every week. In an envelope.", "Think of it as rent on your good health."],
		"aggressive": ["Open the till. I won't ask it twice."],
		"respectful": ["{boss} looks after his own. Now you're one of them."]},
	"intimidate": {
		"neutral": ["You lock up alone, do you? Every night?", "I'm only here to talk. You wouldn't like the next fella."],
		"aggressive": ["Look at me when I'm talking to you!"],
		"respectful": ["{boss} asked me to be polite. So this is polite."]},
	"assault": {
		"neutral": ["Nothing personal. Hold still.", "This is the short lesson. There's a long one."],
		"aggressive": ["Get up! Get up, I'm not finished!"],
		"respectful": ["That's for wasting {boss}'s time."]},
	"trash": {
		"neutral": ["Everything on the shelves. Everything.", "Mind your eyes, lads."],
		"aggressive": ["Give me that chair. No, the big one!"],
		"respectful": ["{boss} says you should redecorate."]},
	"torch": {
		"neutral": ["Light it. Stand back. Now!", "Here's a drink on the house!", "One good throw, that's all it takes.", "Watch the window. Watch it... there she goes."],
		"aggressive": ["Burn, you son of a bitch!", "Let the whole street see it!"],
		"respectful": ["Compliments of {boss}!", "You were asked nicely. You were asked twice."]},
	"kill": {
		"neutral": ["Turn around. Slowly. That's it.", "Sorry, friend. It's only business."],
		"aggressive": ["You had this coming a long time!"],
		"respectful": ["{boss} wants you to know he did ask."]},
	"raid": {
		"neutral": ["Hands on the counter! This'll take one minute.", "The till. Then the box under the till."],
		"aggressive": ["Move and I'll put you through that wall!"],
		"respectful": ["In and out, boys, the boss is waiting."]},
	"attack": {
		"neutral": ["Go! Go! Through the front!", "Keep firing! Watch the upstairs window!"],
		"aggressive": ["Come out, you cowards! Come on out!"],
		"respectful": ["This is {boss}'s street now!"]},
	"takeover": {
		"neutral": ["Keys on the counter. You don't work here any more.", "Sign it. The pen works, I checked."],
		"aggressive": ["Out! It's my door you're standing in now!"],
		"respectful": ["This place belongs to {boss} from tonight."]},
	"scout": {
		"neutral": ["Opens at eight. Walks to the bank at noon. Alone.", "Two on the door, one asleep."],
		"aggressive": ["Three hours looking at a door. Let me kick it."],
		"respectful": ["The boss will want to know about that side gate."]},
	"fortify": {
		"neutral": ["Two bags deep on the windows. And one on the stairs.", "You take the roof. I'll take the coffee."],
		"aggressive": ["I hope they try it. I hope they try it tonight."],
		"respectful": ["Nobody touches what's {boss}'s."]},
	"patrol": {
		"neutral": ["Afternoon, all. Don't mind us.", "Slow down. Let them get a good look."],
		"aggressive": ["What are you looking at? That's right. Nothing."],
		"respectful": ["Any trouble on this street, you tell {boss}'s boys."]},
	"donate": {"neutral": ["Take it. And spell the name right."]},
	"bribe": {"neutral": ["You dropped this envelope, officer."]},
	"open_business": {"neutral": ["Where do I sign? And who do I make smile?"]},
	"open_racket": {"neutral": ["Put the barrels behind the false wall. No, the other false wall."]},
	"upgrade": {"neutral": ["Brass on the bar, and lamps you can't read by."]},
}
