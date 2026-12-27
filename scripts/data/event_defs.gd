extends RefCounted
class_name EventDefs
## The things that come to you: people at the door, rival bosses' offers, cops
## with a hand out. Pure data; EventSystem casts and settles them, ChoiceCard
## shows them.
##
## EVENTS[id]:
##   key       true: a key event, shown highlighted and at KEY_WHEN
##   cast      how EventSystem finds the people and places (EventSystem._cast)
##   weight    how often it's drawn against the others; 0: only comes as a
##             follow-up or when EventSystem calls for it
##   from      first week it can turn up;  rest: weeks before it can come again
##   hours     a key of HOURS (none: "day")
##   title     the headline; text: tellings, one is picked
##   options   what you can do, in order. The last is always letting it be.
## Option:
##   id, label
##   cost      cash: a number, or the name of one of the event's own numbers
##   men       actions it takes this week from whichever crew has them
##   order     puts a real order (ActionCatalog id) against the event's target in the
##             week's plan; `won` below only happens if the job comes off
##   do        effects at once (EventSystem._apply lists them)
##   won       effects when the order succeeds;  word: event that brings the news
##   odds      chance it works, 0-1 (none: it always does); `bad` {say, do, then} if not
##   say       what comes of it, shown before you carry on
##   then      [event id, weeks later, chance]: what it may lead to
##   hint      extra words under the label (cost and men are written for you)
##
## Blanks: {who} the speaker, {boss} "Mr. Hulahan", {shop} their place, {mark}
## the person the trouble is about, {markshop} his place, {gang} a rival outfit,
## {rival} its boss, {other} another outfit, {man} one of yours, and the event's
## numbers as money: {price}, {gain}, {less}.
## Every word is original to this game. Period: from January 1920.

## When they're put to you. "week": while the week plays out, at the event's own day
## and hour. "desk": waiting for you when planning starts. An event can carry its
## own `when`.
const KEY_WHEN := "week"
const SMALL_WHEN := "desk"
## The hours of the day an event comes at, in hours after midnight: [from, to).
## "late" is Sunday, when the week's jobs are all done.
const HOURS := {"day": [10, 21], "night": [23, 28], "late": [14, 20]}

const FIRST_WEEK := 1              ## nothing on the opening screen
const SMALL_CHANCES := [0.75, 0.3] ## a first small event in a week, and a second
const KEY_CHANCE := 0.3            ## a rival's approach, in a week without other key business
const REST := 8                    ## weeks before the same event comes round again
const TRIBUTE_TRUCE := 6
const PACT_TRUCE := 8

## Rival gang id -> [boss, portrait file in Portraits.KINDS].
const BOSSES := {
	"ai_0": ["Aldo Moretti", "gangster-8-olive.png"],
	"ai_1": ["Walter Quill", "gangster-4-light.png"],
	"ai_2": ["Casimir Kowalski", "gangster-6-light.png"],
}

const EVENTS := {
	# ------------------------------------------------------------ small ones
	"loudmouth": {
		"cast": "loudmouth", "weight": 3, "from": 1, "title": "A mouth on the street",
		"text": ["{mark} at {markshop} is telling the whole street not to pay you. People are starting to listen, {boss}.",
			"I pay you and say nothing. {mark} pays nobody, and laughs at me for it. In front of my customers!"],
		"options": [
			{"id": "beat", "label": "Send a man to {mark}", "order": "assault", "won": [["goodwill", 0.1]], "word": "thanks", "say": "It's in your plan. {who} will be watching the window."},
			{"id": "pay", "label": "Buy {mark} a new opinion", "cost": "price", "do": [["mark_resist", -0.25]], "say": "{mark} counts it twice, and finds nothing more to say."},
			{"id": "ignore", "label": "Let him talk", "do": [["mark_resist", 0.15], ["resist", 0.1]], "say": "He talks. Nobody stops him."},
		]},
	"rent": {
		"cast": "tenant", "weight": 3, "from": 1, "title": "Rent day",
		"text": ["They're putting us in the street on Friday, {boss}. I've nobody else to ask.",
			"I'm short on the rent, and the landlord won't hear another word. They say you're a man who remembers a favour."],
		"options": [
			{"id": "pay", "label": "Pay the rent", "cost": "price", "do": [["liked", 0.03], ["goodwill", 0.2]], "say": "By nightfall every kitchen on the block has heard about it."},
			{"id": "lean", "label": "Have a man visit the landlord", "order": "intimidate", "won": [["liked", 0.03], ["goodwill", 0.15]], "word": "thanks", "say": "It's in your plan. The landlord has no idea yet."},
			{"id": "ignore", "label": "Not your trouble", "do": [["goodwill", -0.05]], "say": "The furniture is on the footpath by Friday."},
		]},
	"iron": {
		"cast": "street", "weight": 2, "from": 1, "title": "Fell off a wagon",
		"text": ["Revolver, {boss}. Army issue, hardly fired. I need it gone tonight and I'm not asking shop prices."],
		"options": [
			{"id": "buy", "label": "Buy it", "cost": "price", "do": [["weapon", "revolver"]], "say": "It's clean, and it's yours. One more gun for the boys."},
			{"id": "take", "label": "Take it off him", "men": 1, "odds": 0.7, "do": [["weapon", "revolver"], ["fear", 0.02], ["liked", -0.02]], "say": "He leaves lighter than he came.",
				"bad": {"say": "He was quicker on the stairs than your man. No gun, and he'll tell the story.", "do": [["fear", -0.02]]}},
			{"id": "ignore", "label": "Send him on his way", "say": "He shrugs, and tries the next street."},
		]},
	"short": {
		"cast": "payer", "weight": 3, "from": 2, "title": "A light envelope",
		"text": ["It's not all there this week, {boss}. The boy's been sick, and the doctor doesn't take excuses.",
			"I'm short. I won't lie to you. Give me the week and I'll make it right."],
		"options": [
			{"id": "waive", "label": "Let him off, and add to it", "cost": "price", "do": [["liked", 0.02], ["goodwill", 0.2], ["resist", -0.2]], "say": "He doesn't know where to look. He'll not forget it."},
			{"id": "squeeze", "label": "Take it out of the till", "do": [["cash", "gain"], ["fear", 0.03], ["liked", -0.03], ["block_fear", 0.15], ["heat", 2]], "say": "The till is empty, and the street watched it happen."},
			{"id": "ignore", "label": "Take what's there", "do": [["resist", 0.05]], "say": "You take the light envelope. He'll wonder how light the next one can be."},
		]},
	"hopeful": {
		"cast": "hopeful", "weight": 3, "from": 1, "title": "Somebody at the door",
		"text": ["I threw a man through a window last night for less than you'd pay me, {boss}. I'd sooner do it for you.",
			"I'm done breaking my back for the foreman. Give me a week. If I'm no good, throw me out."],
		"options": [
			{"id": "hire", "label": "Take {who} on", "do": [["recruit"]], "say": "No signing money, only the wage. {who} starts today."},
			{"id": "test", "label": "A few dollars, and home to the family", "cost": 20, "do": [["liked", 0.02]], "say": "A steady job somewhere else, then. The family will thank you for it."},
			{"id": "ignore", "label": "No work here", "say": "There's always somebody else hiring."},
		]},
	"roof": {
		"cast": "priest", "weight": 2, "from": 1, "title": "The church roof",
		"text": ["The rain's coming in over the altar, Mr. Hulahan. God provides, but He does like a hand with the slates."],
		"options": [
			{"id": "pay", "label": "Pay for the slates", "cost": "price", "do": [["liked", 0.05], ["heat", -2]], "say": "He says your name from the pulpit. People turn round to look."},
			{"id": "men", "label": "Lend him the boys for a day", "men": 1, "do": [["liked", 0.03]], "say": "They're bad roofers, but the whole parish came out to watch."},
			{"id": "ignore", "label": "Say a prayer for him", "say": "He puts another bucket under it."},
		]},
	"witness": {
		"cast": "witness", "weight": 5, "from": 1, "title": "Somebody saw",
		"text": ["I was at my window, {boss}. I saw your man's face. I haven't told anybody. Not yet.",
			"The police came asking what I saw. I said I'd have to think about it. I'm still thinking."],
		"options": [
			{"id": "pay", "label": "Help {who} forget", "cost": "price", "say": "It was dark. It could have been anybody."},
			{"id": "scare", "label": "Send a man round to explain", "men": 1, "odds": 0.65, "do": [["fear", 0.03], ["liked", -0.02]], "say": "{who} saw nothing, and is very sure of it now.",
				"bad": {"say": "{who} went straight from your man to the precinct.", "do": [["heat", 9]]}},
			{"id": "ignore", "label": "Take your chances", "odds": 0.5, "say": "{who} thinks better of it. This time.",
				"bad": {"say": "{who} talked. The police have a description.", "do": [["heat", 8]]}},
		]},
	"debt": {
		"cast": "debtor", "weight": 2, "from": 3, "title": "A bad debt",
		"text": ["Cards, {boss}. I owe {price} to people who don't send letters. Clear it, and you can have your envelope every week, and no argument."],
		"options": [
			{"id": "pay", "label": "Clear the debt", "cost": "price", "do": [["pays"]], "say": "{shop} pays you now. No heat, and nobody hurt."},
			{"id": "later", "label": "Wait until he's desperate", "odds": 0.45, "do": [["resist", -0.4]], "say": "He's sold the good chairs. He won't put up much of a fight now.",
				"bad": {"say": "A brother-in-law came through with the money. He has no need of you.", "do": [["resist", 0.15]]}},
			{"id": "ignore", "label": "His cards, his trouble", "say": "He goes to look for somebody else."},
		]},
	"reporter": {
		"cast": "reporter", "weight": 2, "from": 3, "title": "The press would like a word",
		"text": ["Vera Lindqvist, Harbor Beacon. I'm writing about the man who runs this end of town. I can spell your name right, or I can spell it out."],
		"options": [
			{"id": "talk", "label": "Give her the interview", "do": [["fear", 0.03], ["liked", 0.03], ["heat", 4]], "say": "Half the city knows your name now. The other half can read."},
			{"id": "pay", "label": "Buy a different story", "cost": "price", "do": [["liked", 0.03], ["heat", -3]], "say": "It runs on page six: local man generous to orphans."},
			{"id": "ignore", "label": "No comment", "do": [["heat", 2]], "say": "She writes it anyway. \"Declined to comment\" looks bad in print."},
		]},
	"poached": {
		"cast": "own_man", "weight": 2, "from": 4, "title": "A better offer",
		"text": ["I got an offer, boss. {gang}. More than I'm getting here. I'd sooner stay, but I can count."],
		"options": [
			{"id": "raise", "label": "Give {who} a raise", "do": [["wage", 10]], "hint": "$10 more a week", "say": "He shakes on it. That's the end of that."},
			{"id": "bonus", "label": "Money in his hand", "cost": "price", "odds": 0.8, "say": "He puts it away without counting it. He's staying.",
				"bad": {"say": "He took the money and took the job. You'll not see either again.", "do": [["quit"]]}},
			{"id": "ignore", "label": "Tell him to think about it", "odds": 0.55, "say": "He thinks about it, and he's at work on Monday.",
				"bad": {"say": "His chair is empty on Monday.", "do": [["quit"]]}},
		]},
	"boat": {
		"cast": "street", "weight": 2, "from": 2, "title": "A boat that isn't on the list",
		"text": ["There's a boat in tonight with forty cases of Canadian under the fish. The buyer got cold feet. {price}, and it's yours. Sell it on by the weekend."],
		"options": [
			{"id": "buy", "label": "Take the lot", "cost": "price", "odds": 0.7, "do": [["cash", "gain"], ["heat", 3]], "say": "Sold before it was off the truck. {gain} in hand.",
				"bad": {"say": "There were lanterns on the pier. The whisky's in the harbor, and so is your money.", "do": [["heat", 6]]}},
			{"id": "tip", "label": "Tell the police about it", "do": [["heat", -5], ["liked", -0.03]], "say": "The sergeant gets his picture in the paper. The docks remember who told."},
			{"id": "ignore", "label": "Leave the fish alone", "say": "Somebody else drinks it."},
		]},
	"picket": {
		"cast": "striker", "weight": 2, "from": 2, "title": "Trouble at the gate",
		"text": ["The company's bringing in strike-breakers tomorrow. Twenty of them. We could use some lads who don't frighten easy, {boss}."],
		"options": [
			{"id": "strikers", "label": "Stand with the strikers", "men": 1, "do": [["liked", 0.05], ["heat", 4]], "say": "The strike-breakers took one look. The whole shift knows your name."},
			{"id": "company", "label": "Sell your men to the company", "men": 1, "do": [["cash", "gain"], ["fear", 0.03], ["liked", -0.05], ["heat", 4]], "say": "The company pays {gain}, cash. The men at the gate saw who came."},
			{"id": "ignore", "label": "Stay out of it", "say": "It's in the paper by Sunday, without you."},
		]},

	# ------------------------------------------------------------ word of a job
	"thanks": {
		"cast": "", "weight": 0, "title": "Word gets round",
		"text": ["I heard what you did about {mark}, {boss}. The street heard too.", "It's quiet since your man called on {mark}. I'm in your debt."],
		"options": [{"id": "ignore", "label": "Think nothing of it", "say": ""}]},
	"let_down": {
		"cast": "", "weight": 0, "title": "Nothing came of it",
		"text": ["You said you'd see to {mark}. I waited all week, {boss}. He's still laughing."],
		"options": [
			{"id": "sorry", "label": "Send something for the trouble", "cost": 40, "do": [["goodwill", 0.05]], "say": "It helps, a little."},
			{"id": "ignore", "label": "These things happen", "do": [["goodwill", -0.1], ["fear", -0.01]], "say": "It gets around that you don't always deliver."},
		]},
	"hit_paid": {
		"cast": "", "weight": 0, "key": true, "hours": "late", "title": "Paid in full",
		"text": ["A clean job. {gain}, as agreed. I'll remember you the next time I've something that needs doing."],
		"options": [{"id": "ignore", "label": "Pleasure doing business", "say": ""}]},
	"hit_missed": {
		"cast": "", "weight": 0, "key": true, "hours": "late", "title": "No job, no money",
		"text": ["I asked for one thing. {mark} opened up on Monday morning, whistling. I'll ask somebody else the next time."],
		"options": [{"id": "ignore", "label": "Let him hang up", "do": [["fear", -0.02]], "say": ""}]},

	# ------------------------------------------------------------ key events
	"payoff": {
		"key": true, "cast": "payoff", "weight": 0, "rest": 3, "title": "A policeman at your table",
		"text": ["You've been noisy, Mr. Hulahan. My captain can't sleep. {price} would help him sleep. For a while.",
			"I could write down everything I've heard about you this month, or I could lose my pencil. Pencils cost {price}."],
		"options": [
			{"id": "pay", "label": "Pay him", "cost": "price", "do": [["payoff"]], "hint": "Heat drops, and rises slower for {weeks} weeks", "say": "He finishes your coffee and leaves by the back. It buys you time, and only time."},
			{"id": "refuse", "label": "Show him the door", "do": [["heat", 5], ["fear", 0.03]], "hint": "Heat goes up", "say": "\"Suit yourself.\" There's a man across the street by evening, writing."},
			{"id": "ignore", "label": "Say nothing at all", "do": [["heat", 2]], "say": "He waits a minute, puts his hat on, and leaves. He'll be back, and he won't be cheaper."},
		]},
	"tribute": {
		"key": true, "cast": "rival", "weight": 3, "from": 4, "rest": 12, "title": "{rival} wants his share",
		"text": ["You're doing well for a man nobody asked here. {price}, and my boys won't notice you for a while. That's a friendly number.",
			"Every street has a price, Mr. Hulahan. Yours is {price}. Ask anybody what happens when it isn't paid."],
		"options": [
			{"id": "pay", "label": "Pay him", "cost": "price", "do": [["truce", TRIBUTE_TRUCE], ["fear", -0.03]], "hint": "He leaves you alone for 6 weeks", "say": "It sticks in the throat, but {gang} will keep their hands off for six weeks."},
			{"id": "beat", "label": "Send his messenger back bruised", "men": 1, "do": [["fear", 0.06], ["heat", 3]], "say": "The city hears about it by breakfast. So does {rival}.", "then": ["reprisal", 1, 0.9]},
			{"id": "refuse", "label": "Tell him no", "do": [["fear", 0.02]], "say": "\"Then we'll speak another way.\"", "then": ["reprisal", 2, 0.6]},
			{"id": "ignore", "label": "Leave it unanswered", "say": "{rival} isn't a man who likes to wait.", "then": ["reprisal", 3, 0.5]},
		]},
	"pact": {
		"key": true, "cast": "rival", "weight": 3, "from": 3, "rest": 12, "title": "{rival} offers his hand",
		"text": ["We could spend the year burying each other's friends, or we could both get rich. You stay off mine, I stay off yours. Eight weeks."],
		"options": [
			{"id": "shake", "label": "Shake on it", "do": [["truce", PACT_TRUCE]], "hint": "Neither touches the other for 8 weeks. Break it and he'll answer", "say": "Eight weeks. You both count your fingers afterwards."},
			{"id": "sweeten", "label": "Ask him to pay for the peace", "odds": 0.4, "do": [["truce", PACT_TRUCE], ["cash", "gain"]], "say": "He laughs, and he pays. {gain}, and eight weeks of quiet.",
				"bad": {"say": "He stops smiling. There's no deal, and he won't forget you asked."}},
			{"id": "ignore", "label": "Leave his hand where it is", "say": "He puts it back in his pocket."},
		]},
	"sale": {
		"key": true, "cast": "seller", "weight": 2, "from": 6, "rest": 12, "title": "{rival} is short of cash",
		"text": ["I've a lawyer to pay, and he won't take shops. {count} of mine, near enough to you. {price} and my boys stop calling on them. Yours can start."],
		"options": [
			{"id": "buy", "label": "Buy them", "cost": "price", "do": [["buy_shops"]], "hint": "{count} of his shops pay you instead", "say": "He signs nothing, and neither do you. The envelopes come to you now."},
			{"id": "haggle", "label": "Offer half", "cost": "less", "odds": 0.4, "do": [["buy_shops"]], "say": "He swears for a minute, and takes it.",
				"bad": {"refund": true, "say": "\"I'd sooner burn them.\" He keeps his shops, and you keep your money."}},
			{"id": "ignore", "label": "Let him sweat", "say": "He finds the money somewhere else."},
		]},
	"contract": {
		"key": true, "cast": "contract", "weight": 2, "from": 5, "rest": 10, "title": "{rival} has a job for you",
		"text": ["There's a man called {mark}, at {markshop}. He pays {other}, and it makes him brave. I can't be seen near him. You can. {gain} when it's done."],
		"options": [
			{"id": "take", "label": "Take the job", "order": "assault", "won": [["cash", "gain"]], "word": "hit_paid", "missed": "hit_missed", "hint": "{gain} if it comes off", "say": "It's in your plan. {rival} will pay when he hears about it."},
			{"id": "warn", "label": "Warn {other} instead", "do": [["other_truce", 6]], "hint": "{other} will owe you 6 weeks of peace", "say": "{other} are grateful. {rival} will work out who told them.", "then": ["reprisal", 2, 0.7]},
			{"id": "ignore", "label": "Not your fight", "say": "He'll find somebody hungrier."},
		]},
	"reprisal": {
		"key": true, "cast": "reprisal", "weight": 0, "hours": "night", "title": "A message from {rival}",
		"before": [["wreck"]],
		"text": ["Shame about {shop}. All that glass. That's what a street looks like when nobody's minding it properly."],
		"options": [
			{"id": "hit", "label": "Answer him at {markshop}", "order": "trash", "won": [["fear", 0.03]], "hint": "One of the places that pays him", "say": "It's in your plan. He'll get his answer."},
			{"id": "settle", "label": "Pay to end it", "cost": "price", "do": [["truce", 4], ["fear", -0.04]], "hint": "4 weeks of peace", "say": "He takes it, and he takes his time counting it."},
			{"id": "ignore", "label": "Sweep up the glass", "do": [["fear", -0.05]], "say": "People saw it happen. They also saw nobody do anything about it."},
		]},
	"broken_word": {
		"key": true, "cast": "reprisal", "weight": 0, "hours": "late", "title": "You broke your word",
		"before": [["wreck"]],
		"text": ["We shook hands, Mr. Hulahan. I went to {shop} to ask what a handshake is worth to you. It didn't take long to find out."],
		"options": [
			{"id": "settle", "label": "Pay for what you did", "cost": "price", "do": [["truce", 4]], "hint": "4 weeks of peace", "say": "He takes the money. He doesn't take your hand."},
			{"id": "ignore", "label": "Then it's war", "do": [["fear", 0.03]], "say": "So it is."},
		]},
}
