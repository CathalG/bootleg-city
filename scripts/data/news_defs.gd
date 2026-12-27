extends RefCounted
class_name NewsDefs
## Every word The Harbor Beacon prints. Newspaper picks and fills them in;
## NewspaperSheet sets them in type. All of it is written for this game: the
## people, shops and incidents are invented, apart from the three public events
## in DATED (Prohibition, votes for women, the 1920 election).
##
## A story is {head, deck, body, brief}. The lead prints all of it, smaller
## stories drop the deck, and what doesn't fit goes in the police blotter as its
## brief. Sentences are cut from the end of a body when space is short, so the
## first one or two must stand alone.
##
## Words in braces: {shop} the business, {where} its neighborhood, {victim} the
## owner, {age}, {role} "owner of ...", {heir} who runs it now, {gang} the gang
## concerned, {men} the arrested, {n} how many, and {he} {him} {his} for the
## victim. {Shop} and so on start a sentence.

const PAPER := "The Harbor Beacon"
const MOTTO := "All the news that will bear the light"

## How big the story is: the biggest one leads. "event/outcome" -> score.
## What isn't here never reaches the papers (scouting, bribes, rackets).
const WORTH := {
	"collapse/done": 100, "kill/done": 92, "police/indicted": 90, "attack/took": 86, "attack/destroyed": 86,
	"torch/done": 82, "police/raided": 78, "kill/failed": 72, "attack/failed": 68, "siege/took": 64, "siege/failed": 58,
	"takeover/took": 60, "takeover/failed": 46, "takeover/signed": 24,
	"torch/failed": 56, "police/arrested": 54, "raid/police": 53, "raid/rivals": 53, "raid/failed": 52, "raid/neighbours": 51, "raid/done": 50, "trash/done": 42,
	"assault/done": 38, "donate/orphanage": 34, "donate/church": 32, "donate/soup_kitchen": 30, "donate/radio": 28,
	"donate/newspaper": 27, "extort/refused": 26, "extort/paid": 22, "open_business/done": 20, "squeeze/done": 18,
	"intimidate/done": 16, "fortify/done": 14, "patrol/done": 12, "upgrade/done": 10,
}
## A story worth less than this doesn't push made-up news off the top of the page.
const LEAD_AT := 38

const STORIES := {
	"kill/done": [
		{"head": "{TRADE} OWNER SLAIN", "deck": "{Victim}, {age}, Shot Down in {where}; Police Without a Name",
			"body": "{Victim}, {age}, {role}, was shot dead this week in {where}. Neighbors heard three reports and then a motor pulling away without its lamps. Nobody could describe the car. Nobody could describe the men. \"I never saw a street so full of people looking at their shoes,\" said the detective in charge. {heir} is understood to be taking over the business. The funeral will be private.",
			"brief": "{Victim}, {age}, {role}, shot dead in {where}. No arrests."},
		{"head": "GUNMEN KILL {SURNAME}", "deck": "Dead Before the Ambulance Came; The Whole Street Keeps Silent",
			"body": "Gunmen this week took the life of {victim}, {age}, {role}. The attack lasted less time than it takes to read of it. Physicians counted four wounds and said any one would have served. Police have asked {where} for witnesses and so far have collected eleven people who were in the cellar at the time. {heir} opened the doors again next morning and declined to speak to this newspaper.",
			"brief": "{Victim}, {role}, slain by gunmen. {Heir} now has the keys."},
		{"head": "MURDER IN {WHERE}", "deck": "{Victim} Is Dead and Nobody Saw a Thing",
			"body": "A well-known face is gone from {where}. {victim}, {age}, {role}, was found with two bullets in {him} and {his} watch still running. Robbery has been ruled out, for the till was full. A captain of detectives called it \"business, of a kind.\" {heir} will carry on the trade. Flowers had begun to arrive by evening, several without cards.",
			"brief": "{victim}, {age}, found shot in {where}. The till was not touched."},
	],
	"kill/failed": [
		{"head": "{SURNAME} LIVES!", "deck": "Shots Miss {role}; {victim} Is Talking to Detectives",
			"body": "{Victim}, {age}, {role}, is alive tonight and in a temper. Two men fired on {him} in {where} and struck a hat stand, a mirror and a calendar. \"They will want to practice,\" {he} told this newspaper. {He} has since spent some hours with detectives, who described {him} as helpful.",
			"brief": "{Victim}, {role}, shot at and missed. Detectives are taking notes."},
		{"head": "ASSASSINS BUNGLE IT", "deck": "{Victim} Escapes Death in {where} With a Scratched Ear",
			"body": "An attempt was made this week on the life of {victim}, {role}. It failed by about four inches. The men fled on foot, one of them without his hat, which police are holding. Asked whether {he} had enemies, {victim} said {he} had not thought so on Monday. An officer is now posted outside.",
			"brief": "Attempt on {victim}, {role}, fails. Police hold one hat, size seven."},
	],
	"torch/done": [
		{"head": "FLAMES TAKE {SHOP}", "deck": "Building Is a Total Loss; Fire Marshal Smells Kerosene",
			"body": "Fire destroyed {shop} in {where} this week and left four black walls standing round a hole. Engine companies were on the scene inside ten minutes and could do nothing but wet the neighbors' roofs. The fire marshal found a kerosene tin where no kerosene was kept. \"Fires do not carry their own cans,\" he remarked. Nobody was killed. The lot is expected to stand empty for some weeks.",
			"brief": "{Shop}, {where}, burned to the ground. Marshal suspects a set fire."},
		{"head": "NIGHT OF FIRE IN {WHERE}", "deck": "{Shop} Burns to the Ground While Hundreds Watch",
			"body": "Hundreds stood in the street to see {shop} burn. The first alarm was turned in by a milkman, who took it for the sunrise. By the time the hoses were run out the roof had gone, and the fronts on either side were blistering. Residents said they knew of no reason for it, and said so before being asked. Insurance men have been at the site with notebooks.",
			"brief": "Fire guts {shop}. Adjoining buildings were saved."},
		{"head": "ARSON! {SHOP} IN ASHES", "deck": "Third Alarm Sounded; Police Seek Two Men and a Bottle",
			"body": "Police are calling it arson. {Shop}, which had stood in {where} longer than most of its customers, is in ashes tonight. A boy of nine saw two men and a bottle with a rag in it, and then, he says, \"a whoosh.\" Two firemen were treated for smoke. The owner sat on the opposite curb until morning and would give no statement.",
			"brief": "Arson at {shop}. A small boy saw two men and a bottle."},
	],
	"torch/failed": [
		{"head": "FIRE FAILS TO TAKE HOLD", "deck": "Quick Work With Buckets Saves {Shop}",
			"body": "Somebody tried to burn down {shop} this week and very nearly managed it. Neighbors in {where} formed a line from the hydrant and had the blaze beaten before the engines arrived. The front room is gutted and the stock is ruined. The building stands. Police found a broken bottle and a strong smell of kerosene.",
			"brief": "Attempt to burn {shop} beaten by neighbors with buckets."},
		{"head": "BUCKETS BEAT A FIREBUG", "deck": "{Shop} Scorched but Standing",
			"body": "{Shop} is scorched, soaked and still standing. The fire was laid at the back door, where the wood was wet from the week's weather. Trade will suffer for some weeks, the owner said, but there will be trade. The marshal has sent the door downtown.",
			"brief": "{Shop} scorched. The marshal has impounded a door."},
	],
	"takeover/took": [
		{"head": "{SHOP} CHANGES HANDS", "deck": "Owner Put Out on the Sidewalk; New Locks by Supper",
			"body": "{Shop} in {where} has new management, and the old management learned of it from the sidewalk. Several men called this week, stayed, and sent the furniture they did not care for out by the window. A locksmith was seen at work within the hour. Police say no complaint has been made. The new proprietors were asked for their names and offered this newspaper a cigar.",
			"brief": "{Shop}, {where}, seized by strangers. No complaint made."},
		{"head": "OUT BY THE FRONT DOOR", "deck": "Strangers Walk Into {shop} and Do Not Walk Out Again",
			"body": "Neighbors in {where} watched {shop} emptied of its owner this week. It took four men and about as many minutes. One carried out a hat and set it down with care. The sign over the door is to stay, and so, it seems, are the men. \"I suppose it is a kind of sale,\" said a woman across the way.",
			"brief": "Owner of {shop} put out by force. The sign stays."},
	],
	"takeover/signed": [
		{"head": "SUDDEN SALE OF {SHOP}", "deck": "Papers Signed in a Hurry; Price Not Given",
			"body": "{Shop} in {where} was signed over to new owners this week, in some haste. The clerk who stamped the deed noticed that the space for the price had been left blank. He was told that it was correct. The seller is understood to be taking a long rest.",
			"brief": "{Shop}, {where}, signed over. The price was left blank."},
	],
	"takeover/failed": [
		{"head": "SIEGE OF {SHOP} FAILS", "deck": "Owner Holds the Door With a Broom and a Bad Temper",
			"body": "Men who came to take possession of {shop} in {where} this week went away without it. The door was held from within by means of a counter, two barrels and a broom. The callers left a crowbar behind, which the owner has hung in the window. Police have been invited to come and look at it.",
			"brief": "Attempt to seize {shop} fails. One crowbar left behind."},
	],
	"attack/took": [
		{"head": "GANG WAR IN {WHERE}", "deck": "{Gang} Driven From {Shop}; New Faces on the Door",
			"body": "Armed men stormed a stronghold of {gang} this week and did not leave. Residents of {where} lay on their floors while the shooting went on, which one of them timed at six minutes by the kitchen clock. When it stopped, {shop} had new men on the door. Police arrived to find the windows out, the floor swept, and everyone present in good health and poor memory.",
			"brief": "{Gang} put out of {shop} by gunfire. The new men have not given names."},
		{"head": "BULLETS SETTLE A LEASE", "deck": "{Shop} Changes Hands in Six Minutes",
			"body": "Property in {where} changed hands this week without the help of a lawyer. {Shop}, long known as a haunt of {gang}, was taken by gunmen in broad view of the tram stop. Eighty shell cases were gathered from the sidewalk, chiefly by children. The alderman has called for more patrolmen. He called for them in October as well.",
			"brief": "{Shop} seized from {gang}. Eighty shell cases on the sidewalk."},
	],
	"attack/destroyed": [
		{"head": "STRONGHOLD WRECKED", "deck": "Gunmen Leave Nothing Standing at {shop}",
			"body": "{Shop}, known to police as a stronghold of {gang}, was shot to pieces this week and then pulled to pieces. Nothing was taken. \"This was a message,\" said a police captain, \"and not a short one.\" Hospitals received five men, none of whom could say how he came to be hurt.",
			"brief": "{Shop}, held by {gang}, shot up and wrecked."},
		{"head": "GUNS RAKE {SHOP}", "deck": "A Bad Night in {where} for {gang}",
			"body": "Machine guns were heard in {where} this week, and the city had better get used to the sound. {Shop} was the mark. It will not open again. {Gang} {are} thought to be counting heads and choosing somebody to blame. Mothers in the district kept their children from school.",
			"brief": "Gunfire destroys {shop}. {Gang} said to be angry."},
	],
	"attack/failed": [
		{"head": "GUN BATTLE REPULSED", "deck": "{Shop} Held by {gang} After Fierce Exchange",
			"body": "An attack upon {shop} was thrown back this week after a gun battle that emptied the streets of {where}. {Gang} had the windows and the attackers had the sidewalk, and the windows won. Bloodstains led to the curb, where a motor had been waiting. No wounded have been reported to any hospital, which police find instructive.",
			"brief": "Attack on {shop} beaten off by {gang}. Blood on the curb."},
	],
	"siege/took": [
		{"head": "GANGLAND GUNS AGAIN", "deck": "{Shop} Wrecked in a Raid by {gang}",
			"body": "{Gang} came to {where} in three motors this week and called at {shop}. A short, loud argument was conducted with revolvers. The tenants went out by the roof, and the house is a ruin. Police say they are aware of the matter.",
			"brief": "{Shop} shot up and wrecked. {Gang} blamed."},
	],
	"siege/failed": [
		{"head": "RAIDERS DRIVEN OFF", "deck": "{Gang} Beaten Back at {Shop}",
			"body": "{Gang} tried the door of {shop} this week and found it answered. Shots were traded across the street in {where} for some minutes before the callers thought better of it. A cab horse was struck and is recovering. Its driver is not yet able to discuss it.",
			"brief": "{Gang} driven off from {shop}. A cab horse was hurt."},
	],
	"collapse/done": [
		{"head": "{GANG} FINISHED", "deck": "Last House Falls; Shopkeepers Wake to No Collector",
			"body": "The name of {gang} will not be heard much longer in this city. Their last house is lost, their men are scattered, and the shops that paid them opened this week to find nobody at the door with his hand out. Detectives do not expect the quiet to last. \"Nature hates an empty street corner,\" said one. Railroad clerks report a brisk trade in single fares.",
			"brief": "{Gang} {are} broken up. The shops they squeezed are up for grabs."},
	],
	"raid/done": [
		{"head": "HOLD-UP AT {SHOP}", "deck": "Masked Men Empty the Till and Tip Their Hats",
			"body": "Masked men with pistols held up {shop} in {where} this week and emptied the till into a flour sack. The affair took two minutes. One of them held the door for a lady on the way out. The owner put the loss at \"all of it.\" Detectives say the men knew where the cash box was kept.",
			"brief": "{Shop} robbed at pistol point. The men were polite."},
		{"head": "BANDITS STRIKE IN {WHERE}", "deck": "{Shop} Robbed at Pistol Point",
			"body": "Bandits robbed {shop} this week and were gone before the kettle boiled. Staff were made to face the wall and count aloud to two hundred. One of them was still counting when the police came. The sum taken has not been given out. Merchants in {where} have asked for a patrolman of their own.",
			"brief": "Bandits rob {shop}. Staff counted to two hundred."},
	],
	"raid/failed": [
		{"head": "SHOTGUN ENDS A HOLD-UP", "deck": "Owner of {Shop} Meets Robbers at the Counter",
			"body": "Robbers who called at {shop} this week were met across the counter by both barrels. They left faster than they came, and one had to be helped. The owner keeps the gun, {he} says, for rats. {He} has been offered free drinks at several places which do not serve drink.",
			"brief": "Robbers at {shop} chased off with a shotgun."},
	],
	"raid/police": [
		{"head": "POLICE FOIL A HOLD-UP", "deck": "Patrolmen Reach {Shop} Before the Till Is Open",
			"body": "Police broke up a robbery at {shop} in {where} this week. A caller had reported strangers sitting in a motor with the engine running, and two patrolmen arrived as the men went in. The robbers left by a window which had been shut. The precinct says it has descriptions and means to use them.",
			"brief": "Police interrupt a robbery at {shop}. The till was saved."},
		{"head": "STRANGERS NOTICED IN {WHERE}", "deck": "Prompt Telephone Call Saves {Shop}",
			"body": "A telephone call saved {shop} from robbers this week. Residents of {where} did not know the faces at the door and rang the precinct at once. Officers chased the men for three streets and came back with a hat and a flour sack. The caller asked not to be named.",
			"brief": "Alert resident saves {shop} from robbers. Police hold a hat."},
	],
	"raid/rivals": [
		{"head": "ROBBERS PICK THE WRONG DOOR", "deck": "Men Already Inside {Shop} Object to a Hold-Up",
			"body": "Robbers who burst into {shop} in {where} this week found several large men at the back table. The men are said to be friends of {gang}. Chairs were thrown first and the robbers second. No complaint has been made by anybody, and the back table has been mended.",
			"brief": "Hold-up at {shop} ends badly for the robbers. {Gang} mentioned."},
	],
	"raid/neighbours": [
		{"head": "STREET TURNS OUT TO STOP THIEVES", "deck": "Brooms and Flatirons Save {Shop}",
			"body": "Robbers were chased from {shop} this week by the people of {where}. A shout went up, and some forty residents came down with brooms, flatirons and one soup ladle. The thieves reached their motor under a rain of vegetables. No money was lost. The ladle has not been returned to its owner.",
			"brief": "Neighbors with brooms drive robbers from {shop}."},
	],
	"trash/done": [
		{"head": "WRECKERS HIT {SHOP}", "deck": "Fixtures Smashed, Stock Ruined; Owner \"Did Not See\"",
			"body": "Men with bats and iron bars went through {shop} this week and left hardly a pane or a plate. They took no money. The owner first told police that a shelf had fallen. Shown the ceiling lamp, which was in the stove, {he} said {he} did not see. Trade will be halved for some weeks.",
			"brief": "{Shop} wrecked by men with bats. Owner blames a shelf."},
		{"head": "SHOP SMASHED TO KINDLING", "deck": "{Where} Asks Who Is Next",
			"body": "Every window of {shop} was put out this week and most of what lay behind them. Glaziers have been busy in {where} and say so with some pride. Neighbors heard the noise and put it down to the trams. The precinct has opened a file.",
			"brief": "Windows and fixtures smashed at {shop}."},
	],
	"assault/done": [
		{"head": "{SURNAME} BEATEN", "deck": "{Role} Tells Police {He} Fell on the Stairs",
			"body": "{Victim}, {age}, {role}, is nursing two black eyes and a cracked rib. {He} told police {he} fell on the stairs. {Shop} has no stairs. Two broad men were seen leaving in good spirits. A doctor has ordered a week's rest, and {he} was back at work the next day.",
			"brief": "{Victim}, {role}, hurt in a fall on stairs that do not exist."},
		{"head": "BRUISERS AT WORK", "deck": "{Victim} Hurt in {where}; No Complaint Is Made",
			"body": "{Victim}, {role}, was found by a customer this week in no state to serve anybody. {His} jaw is broken in one place and {his} nose in two. {He} will not make a complaint, partly because {he} cannot. It is the kind of accident that has grown common in {where}.",
			"brief": "{Victim}, {role}, badly beaten. No complaint made."},
	],
	"intimidate/done": [
		{"head": "UNWELCOME CALLERS", "deck": "",
			"body": "{Victim}, {role}, had visitors this week who bought nothing. They admired the windows, asked what glass cost nowadays, and wished {him} a long life. {He} has since taken to closing early. Police say no law forbids conversation.",
			"brief": "Strangers called at {shop} to ask the price of glass."},
	],
	"extort/refused": [
		{"head": "\"NOT ONE CENT,\" SAYS OWNER", "deck": "",
			"body": "There is one front door in {where} that does not open to order. {victim}, {role}, was asked this week to subscribe to a protective association {he} had never heard of. {He} told its agents where they might put their receipt book. Friends have urged {him} to be careful. {He} has bought a padlock.",
			"brief": "{Victim}, {role}, turns \"insurance\" men away."},
		{"head": "SHOPKEEPER STANDS FAST", "deck": "",
			"body": "{Victim} of {shop} has put a card in the window reading NO COLLECTORS. {He} will not say what sort of collector {he} has in mind. The men who called this week were well dressed and disappointed. Business in {where} is said to be watching with interest.",
			"brief": "{Shop} puts up a card: No Collectors."},
	],
	"extort/paid": [
		{"head": "\"INSURANCE\" SWEEPS {WHERE}", "deck": "",
			"body": "A new kind of insurance is being sold door to door in {where}. No company stands behind it and no policy is given. Merchants who have taken it out say they feel very safe and would rather not be quoted. The Chamber of Commerce is studying the matter. The precinct reports no complaints whatever, which is the trouble.",
			"brief": "Merchants in {where} take out a policy nobody will describe."},
		{"head": "MERCHANTS PAY AND SAY NOTHING", "deck": "",
			"body": "Ask a shopkeeper in {where} about the men who come on Fridays and he will ask you about the weather. This newspaper asked nine. All had noticed the weather. One finally allowed that it was \"cheaper than windows.\" An assistant district attorney invites anyone with information to write to him. His box is empty.",
			"brief": "Friday collectors seen in {where}. Nobody complains."},
	],
	"squeeze/done": [
		{"head": "COLLECTORS WORK {WHERE}", "deck": "",
			"body": "Shopkeepers in {where} report fresh callers with an old request. {Gang} {are} said to be passing the hat, and it is not a hat one lets go by. A grocer who paid called it \"rent on my own teeth.\" Police advise merchants to lock their doors and keep a light burning.",
			"brief": "{Gang} said to be collecting in {where}."},
		{"head": "{GANG} ON THE MOVE", "deck": "",
			"body": "{Gang} {have} been seen on corners in {where} where they were never seen before. They lean on lampposts and learn the names of children. Several shops there have changed their hours, and one has changed its locks twice.",
			"brief": "{Gang} seen on new corners in {where}."},
	],
	"patrol/done": [
		{"head": "SOMEBODY WALKS THE BEAT", "deck": "",
			"body": "Residents of {where} have a watch they never hired. Men in good overcoats have been walking the blocks in pairs, touching their hats to ladies. Pickpockets have moved elsewhere. \"I slept,\" said one householder, \"but I did not like how well.\"",
			"brief": "Men in overcoats walk {where} in pairs. Pickpockets complain."},
	],
	"fortify/done": [
		{"head": "SANDBAGS ON A CITY STREET", "deck": "",
			"body": "Passersby at {shop} this week were surprised to see sandbags going in by the front door. The foreman said they were for the damp. There has been no flood in {where} since 1889. A building inspector went in to look and came out satisfied, wearing a new scarf.",
			"brief": "{Shop} takes delivery of sandbags, \"for the damp.\""},
	],
	"open_business/done": [
		{"head": "NEW HANDS AT {SHOP}", "deck": "",
			"body": "{Shop} in {where} has been sold, for cash, to a buyer who did not haggle. The new management promises the same service and longer hours. Regulars note that the new barrow men have clean fingernails. Deliveries will be taken at the rear.",
			"brief": "{Shop} sold for cash. Deliveries at the rear."},
		{"head": "{SHOP} IS SOLD", "deck": "",
			"body": "The deed to {shop} passed this week to a local concern. The price was paid in small bills and took the notary an hour to count. \"A gentleman's transaction,\" said the seller, who sails on Thursday. The new owners say {where} is a district with a future.",
			"brief": "{Shop} changes hands. The notary was paid in small bills."},
	],
	"upgrade/done": [
		{"head": "A SMARTER {SHOP}", "deck": "",
			"body": "Carpenters and painters have been in at {shop}, and {where} is the handsomer for it. There is new glass, new brass and a new electric sign. The owners spared no expense and gave no names.",
			"brief": "{Shop} reopens with new brass and an electric sign."},
	],
	"donate/church": [
		{"head": "CHURCH ROOF FUND FILLED", "deck": "", "face": "priest",
			"body": "The parish roof fund in {where}, which has stood at eleven dollars since the spring, was filled this week by a single envelope. The pastor announced it from the pulpit and was heard to say a name. \"The Lord moves in mysterious ways,\" he told this newspaper, \"and so does Mr. {Boss}.\" Slaters begin on Monday.",
			"brief": "Church roof in {where} paid for by one envelope."},
	],
	"donate/soup_kitchen": [
		{"head": "SOUP FOR FOUR HUNDRED", "deck": "", "face": "older-woman",
			"body": "Four hundred bowls were served in {where} this week, and nobody was asked to sing for one. The kitchen had been near closing when a Mr. {Boss} settled its accounts with the butcher and the baker. \"I don't ask where it comes from,\" said the cook. \"I ask do you want bread with it.\"",
			"brief": "Soup kitchen in {where} saved. Four hundred fed."},
	],
	"donate/orphanage": [
		{"head": "ORPHANS GET NEW SHOES", "deck": "", "face": "newsboy",
			"body": "Sixty-two children of the orphan asylum near {where} have new shoes, and sixty-two pairs were heard on the stairs at five the next morning. The gift came from Mr. {Boss}, who stayed for cocoa. The matron calls him a gentleman. She was told certain other things about him and said she was busy.",
			"brief": "New shoes for sixty-two orphans, from a Mr. {Boss}."},
	],
	"donate/newspaper": [
		{"head": "A FRIEND TO THE CITY", "deck": "", "face": "businessman",
			"body": "Among the rising men of the city, few have risen so quietly as Mr. {Boss}. He employs his neighbors, pays on the nail and is kind to horses. Rumors to the contrary have not been found worth printing. Readers will see his firm's handsome advertisements in these pages, beginning today.",
			"brief": "This newspaper welcomes a new advertiser, Mr. {Boss}."},
	],
	"donate/radio": [
		{"head": "MUSIC OUT OF THE AIR", "deck": "", "face": "woman-evening",
			"body": "Owners of wireless sets heard a full dance band on Tuesday, playing from an attic across the city. The evening was got up at the expense of Mr. {Boss}, whose name was read out between the numbers. One listener in {where} danced with his wife, his headphones and eleven feet of wire.",
			"brief": "Wireless concert paid for by Mr. {Boss}. Reception fair."},
	],
	"police/indicted": [
		{"head": "GRAND JURY INDICTS!", "deck": "{Boss} Outfit Named; District Attorney Promises More", "face": "police",
			"body": "A grand jury has returned indictments against the {Boss} outfit after hearing nine days of testimony. The district attorney read the charges aloud on the courthouse steps and then read them again for the photographers. \"No man in this city is too large for a cell,\" he said. Counsel for the accused called it a bouquet of hearsay. Bail has been set high.",
			"brief": "Indictments returned against the {Boss} outfit."},
	],
	"police/raided": [
		{"head": "POLICE RAID {BOSS} HOUSE", "deck": "Axes at Dawn; Wagons Filled at the Curb", "face": "police",
			"body": "Police went in with axes at dawn this week and closed a place kept by the {Boss} outfit. Two wagons were filled at the curb, one with men and one with evidence. The second was guarded more closely. The captain said the premises would stay shut. A crowd gathered to watch the bottles go down the drain, and took their hats off.",
			"brief": "{Boss} premises closed by police with axes."},
	],
	"police/arrested": [
		{"head": "POLICE NET {N}", "deck": "{Boss} Men Taken in Week of Arrests",
			"body": "Taken by police this week: {men}. All are said to be in the employ of the {Boss} outfit, and all gave their occupation as salesman. None could say what he sold. They were lodged in the county jail, where the food is reported to be improving.",
			"brief": "Arrested: {men}. Occupation given as salesman."},
		{"head": "SALESMEN IN THE CELLS", "deck": "Arrests Thin the Ranks of the {Boss} Outfit",
			"body": "The county jail has new guests. {Men} went in this week and did not come out. Detectives had been following their motor for some days, and it was the motor that gave them away, being the only clean one in the street. A lawyer arrived before the prisoners did.",
			"brief": "{Men} in county jail. The lawyer got there first."},
	],
	"rival_police/done": [
		{"head": "DETECTIVES CALL ON {GANG}", "deck": "", "body": "", "brief": "Detectives paid a call on {gang}. Several men went back with them."},
	],
}

## News that really happened, by week number: it leads if nothing local is bigger.
const DATED := {
	2: {"head": "THE CITY GOES DRY", "deck": "Prohibition Is Law; Last Glasses Raised at Midnight Friday", "photo": "bar",
		"body": "At midnight on Friday the nation took the pledge. In this city it did so standing three deep at the bar. By eleven the hotels had run out of champagne and by half past they had run out of glasses. A mock coffin was carried down the avenue behind a brass band. Prohibition agents are sworn, badged and forty strong, for a harbor with nine miles of waterfront. Druggists report a sudden interest in cough medicine.",
		"brief": "Prohibition in force since midnight Friday."},
	34: {"head": "WOMEN WIN THE VOTE", "deck": "Nineteenth Amendment Is Proclaimed; Bells Rung at the Harbor", "photo": "church",
		"body": "The vote belongs to the women of the United States. Bells were rung at the harbor when the wire came in, and a procession in white went the length of the avenue and back. The clerk of elections has ordered more pencils. Aldermen who had opposed the measure for years were seen this week carrying other people's groceries.",
		"brief": "Votes for women are the law of the land."},
	44: {"head": "HARDING BY A LANDSLIDE", "deck": "Returns Read From the Beacon's Own Balcony Till Dawn", "photo": "uptown",
		"body": "Senator Harding of Ohio will be the next President by a margin nobody at the Beacon had guessed. Thousands stood in the street while the returns were read from our balcony. In some precincts the wireless had the figures before we did, and we do not care to discuss it. Women voted in great numbers and, the clerk admits, a good deal faster.",
		"brief": "Harding elected President."},
}

## The front page when the outfit gave the paper nothing to lead with.
const QUIET := [
	{"head": "ICE CLOSES THE HARBOR", "season": "winter", "photo": "docks", "deck": "Eleven Vessels Held; Coal Barges Cannot Reach the Piers",
		"body": "Ice shut the harbor this week from the breakwater to the coal piers. Eleven vessels are held, among them a fruit steamer whose cargo is ripening in the wrong place. Tugs broke a channel on Wednesday and it had healed by Thursday. Boys have been seen skating round a freighter. The harbor master asks them to stop, and asks where they got the oranges."},
	{"head": "DOCK STRIKE LOOMS", "photo": "docks", "deck": "Longshoremen Ask Ten Cents More; Shippers Ask for Patience",
		"body": "Two thousand longshoremen may put down their hooks on Monday. They want ten cents more on the hour and a roof on the hiring shed. The shippers say the roof can be talked about. Both sides met for nine hours this week and agreed on the sandwiches. Merchants are laying in sugar, flour and anything else that comes by sea."},
	{"head": "TRAM RUNS WILD ON THE HILL", "photo": "uptown", "deck": "Motorman Stays at His Post; Forty Passengers Shaken",
		"body": "A tram with forty aboard ran away downhill this week and stopped only when it met a brewery wagon, which was empty, as they all are now. The motorman rang his bell the whole way. \"There was nothing else that worked,\" he said. Nobody was badly hurt. The company has suspended the brakes and commended the man."},
	{"head": "FACTORY WHISTLE FALLS SILENT", "photo": "factory", "deck": "Six Hundred Hands Idle as Orders Slacken",
		"body": "Six hundred hands were sent home this week when the works in the harbor district put out its boilers. The owners blame the price of coal. The men blame the owners. Grocers in the streets nearby have begun to write things down instead of ringing them up. A meeting is called for Sunday, and the hall has asked for payment in advance."},
	{"head": "ALDERMEN BRAWL AT CITY HALL", "photo": "uptown", "deck": "Inkwell Thrown in Debate on Paving; Two Ejected",
		"body": "The debate on paving ended this week when an inkwell crossed the chamber. It was aimed at one alderman and struck two others and the portrait of a third. Members were on their feet for a quarter of an hour. Order was restored by the janitor. The paving contract, which nobody now recalls opposing, passed without a vote."},
	{"head": "WATER MAIN BURSTS", "photo": "street", "deck": "Avenue Under Two Feet; Cellars Flooded for Six Blocks",
		"body": "A main laid in 1871 gave way before dawn and put the avenue under two feet of water. Cellars were flooded for six blocks. In a number of them the owners begged firemen not to trouble about pumping, and stood in front of the doors. An odor of malt was remarked on. Trams were running again by noon."},
	{"head": "HEAT WAVE GRIPS THE CITY", "season": "summer", "photo": "park", "deck": "Thousands Sleep in the Parks; Ice Is Sold by the Hatful",
		"body": "The glass stood at ninety-eight on Thursday and the city went to sleep in the park. Policemen stepped over whole families and wished them good night. Ice is being sold by the hatful at prices the health officer calls criminal. Nine horses fell in one afternoon. No rain is promised, though several people have been promising it."},
	{"head": "HARBOR FOG HALTS SHIPPING", "photo": "docks", "deck": "Ferry Lost for Three Hours With Bride Aboard",
		"body": "Fog so thick that a man could lean on it lay over the harbor for two days. The ferry was lost for three hours with a wedding party aboard, and the bride's father is understood to have proposed turning back twice. Pilots were steering by the smell of the fish market. It lifted on Friday to show several boats nobody had expected and which soon left."},
	{"head": "CHURCH BELL CRACKS AT NOON", "photo": "church", "deck": "Heard for Forty Years, Now Heard as a Clank",
		"body": "The great bell that has told the city its dinner hour for forty years cracked on the seventh stroke this week. It now gives a clank. Whole streets have been late for work. A subscription is open for a new casting, and the sexton is keeping time in the meantime with a dinner gong, which he strikes, some say, when he is hungry."},
	{"head": "WINTER GALE LASHES CITY", "season": "winter", "photo": "street", "deck": "Chimneys Down; Billboard Travels Half a Mile",
		"body": "A gale off the water took down thirty chimneys this week and carried a hoarding for cough drops half a mile. It was found standing upright in a schoolyard. Trams stopped when the wires came down. The weather man, who had promised light airs, was not at his office. His hat was."},
]

## Second-string stories, one or two on most pages. face: a Portraits kind.
const FILLERS := [
	{"head": "GOAT RIDES TROLLEY TO END OF LINE", "body": "A goat boarded the Harbor Avenue trolley on Tuesday and rode to the end of the line. The conductor asked for a fare and was given a look. It is now at the car barn, where it has eaten a timetable. The owner may call for it, and for the bill."},
	{"head": "GIRL, 11, OUT-SPELLS PROFESSOR", "body": "A girl of eleven won the city spelling match with \"chrysanthemum\" after the visiting professor left out an h. She was given a dictionary and says she already has one."},
	{"head": "HEN LAYS ON COURTHOUSE STEPS", "body": "Proceedings were held up on Wednesday by a hen on the courthouse steps. She laid, looked about her and left by the public exit. The egg was entered as found property and claimed by nobody until lunch."},
	{"head": "HARBOR DIVER FINDS WEDDING RING", "face": "workman", "body": "A diver clearing a fouled screw came up this week with a wedding ring on his glove. It is engraved \"M. to J., for good.\" Nineteen women have written to claim it and two men have asked him to put it back."},
	{"head": "BARBERS DENOUNCE THE SAFETY RAZOR", "body": "The Master Barbers met on Monday and resolved that the safety razor is a passing craze and a danger to conversation. The motion was carried. Several members were seen to have shaved at home."},
	{"head": "WOMAN, 101, CREDITS ONIONS", "face": "older-woman", "body": "The oldest resident of the harbor district kept her hundred and first birthday this week with a cigar. She puts her age down to raw onions and never having lent money to relatives. She has outlived four doctors who advised against the cigar."},
	{"head": "NEWSBOYS' NINE BEATS FIREMEN", "face": "newsboy", "body": "The newsboys' ball club beat Engine Company Four by nine runs to eight. The winning run came home while the firemen were attending a fire. They have asked for the game to be replayed, and for the boys to be asked about the fire."},
	{"head": "SUGAR SCARCE; GROCERS BAFFLED", "body": "Grocers cannot keep sugar on the shelf. One customer bought ninety pounds and told the clerk she was fond of cake. Yeast is also going briskly. The health officer supposes that the city has taken up baking."},
	{"head": "PIANO FALLS FIVE FLOORS", "body": "A piano got away from movers on Thursday and fell five floors to an empty sidewalk. A music teacher who heard it land gave the chord as E flat. The owner had been trying to sell it."},
	{"head": "DOCTORS WARN AGAINST JAZZ", "face": "older-man", "body": "A physician told the Ladies' Civic League that jazz music inflames the nerves and loosens the knees. He played three records by way of proof. The League has asked him back on Friday and requested that he bring more records."},
	{"head": "DRUGGIST SELLS 900 PRESCRIPTIONS", "body": "One druggist near the avenue filled nine hundred prescriptions for medicinal whisky this month. He has a very sick clientele, he says, and they are bearing up well. Lines formed on Saturday night, when the illness is at its worst."},
	{"head": "GHOST LAID AT PIER NINE", "body": "The ghost that has walked Pier Nine since autumn was caught by a watchman and proved to be a tarpaulin. The watchman says that explains the moaning. It does not, he adds, explain the crates."},
	{"head": "TELEPHONE GIRL SAVES A BABY", "face": "woman", "body": "An operator at the harbor exchange heard a mother's cry on the wire, rang a doctor on another line and passed the advice from one to the other for eleven minutes. The baby is well. The company has docked nobody."},
	{"head": "MAYOR'S HAT STOLEN AT HAT SHOW", "body": "The mayor opened the Milliners' Exhibition on Friday and was relieved of his hat while praising the others. It was gray, and had his speech in it. He was thought to have spoken better than usual."},
	{"head": "PIGEON CARRIES A BET", "body": "Detectives have learned how results were reaching a certain billiard room ahead of the wire. The bird has been detained. It has two associates still at large."},
	{"head": "BOY PULLED FROM ICY SLIP", "face": "young-man", "season": "winter", "body": "A deckhand went into the slip on Sunday after a boy who had gone in after a dog. All three are doing well. The dog, it turns out, can swim, and had been enjoying itself."},
	{"head": "RENT WAR ON TENEMENT ROW", "face": "older-woman", "body": "Tenants of three houses met their landlord's agent on the stairs with a petition and a quantity of dishwater. The increase has been put off for a month. The agent's coat is with the cleaner."},
	{"head": "NEW MOTOR BUS LOSES TO HORSE", "body": "The city's new motor bus was beaten over a mile this week by a milk horse named Duchess, who stopped twice for deliveries. The bus company blames the hill. Duchess was given a carrot."},
	{"head": "EVANGELIST BREAKS FORTY BOTTLES", "body": "A visiting evangelist smashed forty bottles from the back of a wagon before a crowd of two thousand. The bottles held cold tea. A man in the front row, who had tested several, was led away weeping."},
	{"head": "NIGHT SCHOOL IS FULL", "face": "young-man", "body": "Three hundred enrolled at the harbor night school this term to learn English, arithmetic and bookkeeping. Bookkeeping filled first. The teacher says his pupils are keen, pay in cash and ask very good questions about what need not be written down."},
	{"head": "OPERA SINGER LOSES VOICE, FINDS PARROT", "face": "woman-evening", "body": "The soprano engaged for Saturday lost her voice at rehearsal. Her understudy lost her nerve. The second act was saved by the soprano's parrot, which knows the aria and had to be thanked from the stage."},
	{"head": "SEVEN WED IN ONE MORNING", "face": "priest", "body": "Seven couples were married between eight o'clock and noon at one parish on Saturday, a record. The organist has a blister. One bride, leaving, was handed the wrong bouquet and very nearly the wrong groom."},
	{"head": "CIRCUS ELEPHANT STOPS TRAFFIC", "season": "summer", "body": "An elephant walking up from the freight yard sat down at the avenue crossing and stayed for forty minutes. Motorists sounded their horns, which it seemed to like. It rose at last for a barrow of cabbages. The barrow man has been paid."},
	{"head": "LAMPLIGHTER PUTS OUT LAST LAMP", "face": "older-man", "body": "After thirty-one years the last lamplighter of the harbor district climbed his ladder on Friday and put out the last gas lamp. Electric light replaces it. He walked home, he said, by the moon, which nobody has been able to improve."},
]

## A line or two to close a column that comes up short.
const SQUIBS := [
	"A man on the harbor ferry last week counted his change and found it correct.",
	"Eggs are up two cents. The hens have not been told.",
	"The city now has one motor car to every eleven persons, and most days they meet.",
	"Lost: a glass eye, blue. The finder will know it at once.",
	"A clerk who slept through his trial for lateness was fined a dollar.",
	"The new hospital wing wants only a roof, walls and money.",
	"Coal is dear, and kindling is not what it was.",
	"An honest cabman turned in a purse on Monday. He is thought to be from out of town.",
	"It is no longer legal to sell beer, nor easy to avoid being offered it.",
	"The town clock is right again. It is not known for how long.",
	"Fish is plentiful. So, on Pier Three, is advice.",
	"A bachelor writes to ask what a skillet is for.",
	"The census man reports nine Napoleons, all in one building.",
	"Skirts are to rise two inches by spring. Sermons to follow.",
	"The harbor police boat has been found. It was behind the other one.",
	"Tuesday was the quietest night of the month, says the coroner.",
	"Two aldermen agreed on Thursday. A correction may follow.",
	"The public library asks for the return of its book.",
	"A gentleman's umbrella was left on the Number 6 tram. So was the gentleman.",
	"Butter is up. Tempers likewise.",
	"The fortune teller on Dock Street has moved without notice.",
	"A bass singer is wanted by the Lutherans.",
	"Gulls have taken the statue in the square. No terms are offered.",
	"The skating pond is closed, being water.",
	"Rooms to let over the bakery. Warm. No sleepers.",
	"The flood relief dance was called off owing to rain.",
]

## Trade adverts beside the ones real shops take (BusinessNames.ad).
const ADVERTS := [
	["DR. PELLMAN'S NERVE TONIC", "For Lassitude, Low Spirits & Tram Shock. 60 cents the bottle. Not a beverage."],
	["CORRIGAN GALOSHES", "Keep the harbor out of your socks."],
	["LEARN BOOKKEEPING BY MAIL", "Two sets a specialty. Write Box 40."],
	["GRAPE BRICKS", "Dissolve in a gallon of water. Do NOT leave in a warm cupboard for twenty days."],
	["THE LARKSPUR PHONOGRAPH", "An orchestra in the parlor. A dollar down, a dollar a week."],
	["MADAME ORLOVA", "Palms, cards & teacups. She knew you would read this."],
	["HOLLIS TRUNKS", "For the traveler who may have to leave quickly."],
	["BRISCOE COLLARS", "Stiff on Sunday. Still stiff on Saturday."],
	["SNOWDROP SOAP", "Removes ink, grease, gravy and most evidence of lunch."],
	["WANTED", "Steady men with motor boats. Night work. Good pay. No questions either way."],
]

## Weather by season, for the corner of the masthead.
const WEATHER := {
	"winter": ["Snow, then more of it.", "Cold and clear. Wind off the water.", "Sleet by evening. Wear the good boots."],
	"spring": ["Showers. Some sun on Thursday.", "Mild, with fog at the harbor.", "Bright and blowy."],
	"summer": ["Hot. Hotter on Friday.", "Fair and close. Thunder likely.", "Fine. Ice will be scarce."],
	"autumn": ["Rain and falling leaves.", "Fog until noon, then gray.", "Crisp. First frost expected."],
}
