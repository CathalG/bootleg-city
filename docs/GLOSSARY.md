# Glossary: who says what, and what each thing still needs

Written by `tools/make_glossary.tscn` from `scripts/data/line_defs.gd` and the asset folders. Change those, not this file, then run it again.

423 lines in all. A voice recording for a line is to be named after its key: `greet/owner/afraid/0` is the first line under Greetings, owner, afraid. No voices are recorded yet.

## Buildings

The greeting is what an owner says who has no strong feelings about you.

| Building | Picture | Sound | Greeting |
|---|---|---|---|
| Office | `sheet-06/gang-hq-social-club` | none planned | Close the door. Now, what's the story?<br>Nobody comes in here without a name. |
| Bar | `sheet-03/bar` | **needed** `shop_bar` | Lemonade, ginger beer or milk. That's the law, isn't it?<br>We've sarsaparilla, and we've sorrow. |
| Pool hall | `sheet-03/pool-hall` | **needed** `shop_pool_hall` | Nickel a rack. Break a cue, buy a cue.<br>Table four's crooked. So are most of the players. |
| Deli | `sheet-03/deli` | **needed** `shop_deli` | Pickles are fresh, the news is stale.<br>Take a number. I don't care who you are. |
| Cafe | `sheet-03/cafe` | **needed** `shop_cafe` | Coffee's hot. The pie was yesterday's.<br>Sit anywhere the ceiling isn't dripping. |
| Convenience store | `sheet-03/grocery` | **needed** `shop_grocery` | Eggs are up two cents. Don't look at me like that.<br>No credit. Not since March. |
| Restaurant | `sheet-03/restaurant` | **needed** `shop_restaurant` | Have you a reservation? No? Then have the soup.<br>Kitchen shuts at ten, or when the cook quits. |
| Nightclub | `sheet-03/nightclub` | **needed** `shop_nightclub` | Band starts at nine. Trouble starts at eleven.<br>Smile, friend, it's a two-dollar cover. |
| Car wash | `sheet-04/car-wash` | **needed** `shop_garage` | Mud's a dime. Blood's extra.<br>Leave the keys. She'll shine like a church window. |
| Barbershop | `sheet-04/barbershop` | **needed** `shop_barbershop` | Shave and a trim? Sit back and tell me lies.<br>I hear everything in this chair and repeat about half. |
| Salon | `sheet-04/beauty-salon` | **needed** `shop_barbershop` | A bob, is it? Half the city wants a bob.<br>Sit down, love, that hat's doing you no favours. |
| Nail and tattoo parlor | `sheet-04/tattoo-parlour` | **needed** `shop_tattoo_parlour` | Hearts, anchors or your mother's name.<br>It only hurts while I'm doing it. |
| Gym | `sheet-04/boxing-gym` | **needed** `shop_boxing_gym` | Gloves are on the wall. Bring your own teeth.<br>Three rounds, no biting, wipe up after. |
| Auto body shop | `sheet-04/auto-repair` | **needed** `shop_garage` | It's the axle. It's always the axle.<br>Bullet holes? I call that rust. Same price. |
| Building contractor | `sheet-05/builders-yard` | none planned | You want it good, or you want it by Tuesday?<br>Bricks are honest. It's the invoices you watch. |
| Waste hauling | `sheet-05/waste-depot` | none planned | You'd be amazed what people throw out.<br>Where there's muck there's me. |
| Real estate agency | `sheet-05/real-estate-office` | none planned | Charming corner lot. Ignore the scorch marks.<br>Everything's for sale. Some of it even legally. |
| Wholesale supplier | `sheet-05/wholesale-warehouse` | none planned | By the crate or not at all.<br>Sign here. And here. Don't read that bit. |
| Vending supplier | `sheet-05/vending-supplier` | none planned | Penny in, gum out. A child could rob me, and they do.<br>I've machines on every corner. Half of them work. |
| Holding company | `sheet-05/holding-tower` | none planned | We hold things. I'd rather not say what.<br>Do you have an appointment? |
| Property investments | `sheet-05/property-investments` | none planned | Buy land, sir. They'll never vote it dry.<br>The market only goes up. Everyone says so. |
| Financial services | `sheet-05/financial-services` | **needed** `shop_bank` | Your money is safe as houses here.<br>Deposits to the left. Questions to nobody. |
| Residence | 14 looks | none planned | see Greetings, landlord |
| Church | `landmarks/church` | none planned | see Greetings, priest |
| Warehouse | 3 looks | none planned | If it's not on the manifest, it's not here.<br>Mind the hoist. It dropped a piano last week. |
| Factory | `landmarks/factory` | none planned | Forty men, two whistles, one of me. Be quick.<br>Can't hear you. Nobody can. What? |
| Pier warehouse | `landmarks/pier-warehouse` | none planned | Tide's turning. Talk while I count.<br>Crates come in, crates go out, some go missing. |
| Police station | `police/station` | none planned | see Greetings, police |

## People

| Who | Portraits | Walk sheet | Greetings used | Voice |
|---|---|---|---|---|
| Gangster, captain, recruit | 9 (light, dark, olive) | `gangster-a`, `gangster-b` | boss, captain, gangster, recruit, jailed | **needed** |
| Man in business | 2 (light) | `businessman` | owner, paying, holdout, front, rival, landlord, citizen | **needed** |
| Working man | 7 (light, dark, olive) | `workman` | as above | **needed** |
| Young man | 1 (light) | **needed** | as above | **needed** |
| Older man | 5 (light, olive) | **needed** | as above | **needed** |
| Woman | 5 (light, dark, olive, asian) | `woman-day` | as above | **needed** |
| Woman, evening dress | 1 (light) | `woman-evening` | as above | **needed** |
| Older woman | 5 (light, dark, olive) | `older-woman` | as above | **needed** |
| Child | 5 (light, dark, olive) | `newsboy` | child | **needed** |
| Policeman | 1 (light) | `police` | police | **needed** |
| Priest | 1 (light) | **needed** | priest | **needed** |

## Greetings

Said when someone is picked. `greet/<who>/<mood>/<number>`

| Who | Mood | Lines |
|---|---|---|
| boss | neutral | A new country, and the same old trouble. Good.<br>Right so. Where does the money go?<br>I didn't cross an ocean to sweep floors. |
| captain | neutral | Ready, boss.<br>What do you need, chief?<br>The boys are outside. Say where.<br>Give me an address. |
| captain | aggressive | Who's asking for it?<br>Tell me there's somebody to hit.<br>We're wasting daylight, boss. |
| captain | respectful | Anything you want, boss. You know that.<br>Say the word and it's done. |
| gangster | neutral | You want me, boss?<br>I'm listening.<br>Got nothing on tonight. Use me.<br>Yeah, boss? |
| gangster | aggressive | Point me at him.<br>My hands are getting soft here.<br>Who do I see about it? |
| gangster | respectful | You looked after me, boss. I don't forget.<br>Whatever it is, I'm in. |
| recruit | neutral | Heard you pay on time. That true?<br>I can drive, I can fight, and I can shut up.<br>I'm looking for steady work. It needn't be honest. |
| jailed | neutral | I told them nothing, boss. How long till you get me out?<br>The soup in here is a crime all by itself. |
| owner | afraid | Please, no trouble. I've customers in.<br>I know who you are. What do you want from me?<br>Take what you came for and leave us be. |
| owner | aggressive | Get out of here, son.<br>You've some nerve walking in here.<br>I've thrown out bigger than you. |
| owner | respectful | {boss}! Sit down, it's on the house.<br>Good to see you. The street's better for having you on it.<br>For you, the door's always open. |
| paying | neutral | You'll get your envelope, same as last week.<br>It's not collection day, is it?<br>We're square, you and me. |
| paying | afraid | I've paid! Ask your man, I've paid!<br>It's all there. Count it, please.<br>Nobody here talked to anybody, I swear. |
| paying | aggressive | You've had your cut. Now get out of my light.<br>I pay you. Nobody said I'd smile.<br>Choke on it. |
| paying | respectful | Money well spent, {boss}. It's been quiet since.<br>Your envelope's ready. There's a little extra in it. |
| holdout | aggressive | I'm not fucking paying!<br>Not a cent. Not today, not ever.<br>Bring all the boys you like. The answer's no. |
| holdout | afraid | I can't pay, and I can't fight you. What do you want me to do?<br>Just give me time. Please. One more week. |
| front | neutral | Books are clean, boss. The ones I'd show anybody.<br>Quiet day. Nobody's asked about the back room.<br>All in order here, boss. |
| front | afraid | Everything's how you left it, sir. I didn't touch a thing. |
| front | respectful | Best thing I ever did, selling to you. |
| rival | neutral | You're lost. Best get found somewhere else.<br>You know whose place this is? Then you know where the door is.<br>Drink up and go. The fellas in back don't like your face. |
| landlord | neutral | Rent's due Friday, and no, I don't fix the boiler.<br>Rooms by the week. No pets, no pianos.<br>Wipe your feet. This is a respectable house. |
| landlord | afraid | The tenants are good people. Leave the building out of it. |
| landlord | aggressive | You don't live here, so you don't stand here. |
| landlord | respectful | Need a room for one of your boys? No questions. |
| citizen | neutral | Do I know you?<br>Mind the tram, mister.<br>Can't stop, I'm late already.<br>Fine weather, if you like soot. |
| citizen | afraid | I didn't see anything. I never see anything.<br>Please, I've got a family.<br>I was just crossing the street. |
| citizen | aggressive | I know your sort. Keep walking.<br>This was a decent street before you.<br>What are you looking at? |
| citizen | respectful | God bless you, {boss}.<br>My mother says you're a good man, whatever they print.<br>Anything you need on this street, you ask me. |
| child | neutral | Got a nickel, mister?<br>Are you a real gangster? |
| child | afraid | My ma says I'm not to talk to you. |
| child | aggressive | My brother's bigger than you! |
| child | respectful | When I'm big I'm going to work for you! |
| priest | neutral | The door is open, my son. So is the poor box.<br>Mass is at ten. The roof is another matter.<br>Confession is Saturday. I'd come early if I were you. |
| priest | afraid | Whatever you're here for, not in this house. I beg you. |
| priest | aggressive | I bury the men you make widows of. Good day to you. |
| priest | respectful | The new roof doesn't leak a drop. Your name was mentioned on Sunday.<br>You're a puzzle, {boss}, but a generous one. |
| police | neutral | Move along there.<br>Evening. Keep it an ordinary one.<br>I've a long memory for faces. |
| police | afraid | I never saw you, and you never saw me. |
| police | aggressive | One slip, and I'll be there with the bracelets.<br>The captain has your picture on his wall.<br>Go on. Give me a reason. |
| police | respectful | Nothing to report on this beat, {boss}. Nothing at all.<br>I'm on my supper for the next hour, if that's any use to you. |

## Taking an order

`accept/<action>/<number>`

| Order | Lines |
|---|---|
| Any order | I'll get it done.<br>On it.<br>Consider it handled.<br>Good as done, boss. |
| Extort | I'll explain how insurance works.<br>They'll pay. People do. |
| Intimidate | Just a chat. My kind of chat.<br>I'll wear the good coat. It scares them more. |
| Assault | {He}'ll be eating through a straw.<br>I'll bring the short stick. |
| Trash | Glass first. It gets their attention.<br>I never liked the wallpaper in there. |
| Torch | Somebody bring matches.<br>It'll be a warm night for it. |
| Kill | You're sure? Then don't tell me {his} kids' names.<br>{He} won't see the weekend. |
| Raid | In, out, and nobody's a hero.<br>I'll bring a big bag. |
| Attack | Every man we've got? About time.<br>Tell the boys to say their prayers and load up. |
| Take over | I'll bring the deed. {He} can bring the pen.<br>Tell {him} to pack a bag. Or don't. |
| Scout | I'll sit across the road with a paper.<br>{He} won't sneeze without me writing it down. |
| Fortify | Sandbags and coffee. We're not going anywhere.<br>Nobody gets through that door. |
| Patrol | We'll stretch our legs and show our faces.<br>A nice walk. With company. |
| Donate | Give, and see that it's talked about.<br>It costs less than bullets. |
| Bribe police | Every badge has a price on the back.<br>One envelope, no note. |
| Buy business | An honest business. My mother would weep.<br>Buy it. Cash, and no haggling. |
| Open racket | Out front, trade. Out back, money.<br>Put a good lock on it and a better man. |
| Upgrade | New paint, new lamps, new prices.<br>Spend a little. It should look like it earns it. |

## How it went

`outcome/<action>/<outcome>/<who>/<mood>/<number>`, without the mood where there is only one tone. An outcome an action has no lines for uses the ones under Any order, or Any money move.

| Order | Outcome | Who | Mood | Lines |
|---|---|---|---|---|
| Any order | done | your man | | That's done, boss. |
| Any order | failed | your man | | It went bad. Let's get out of here!<br>Not this time, boss. |
| Any order | gave in | your man | | {He}'s folded. {He} pays from now on.<br>That did it. We've got ourselves a customer. |
| Any order | gave in | the owner | | Enough! Enough. I'll pay, God forgive me.<br>All right, you win. Every week, you'll have it. |
| Any order | called off | your man | | No point now, boss. We turned the car round.<br>Things changed. I called it off. |
| Any money move | failed | Francie | | It fell through. These things do. |
| Any money move | called off | Francie | | No deal. The ground shifted under it.<br>Forget that one. Things changed. |
| Any money move | broke | Francie | | The safe's too light for that this week.<br>A grand plan, and no money to do it with. |
| Extort | paid | your man | | They saw sense. First envelope's in my pocket.<br>They're paying, boss.<br>Easy. I barely took my hat off. |
| Extort | paid | the owner | neutral | Fine. Call it rent.<br>All right, all right. How much?<br>Everyone else pays, I suppose. |
| Extort | paid | the owner | afraid | Okay, okay, Jesus Christ, take it, take it.<br>Whatever you say. Just don't hurt anyone. |
| Extort | paid | the owner | aggressive | Take it. I hope it chokes you.<br>You'll get your money. You'll get nothing else. |
| Extort | paid | the owner | respectful | For {boss}? Gladly. I sleep better already.<br>I was wondering when you'd ask. |
| Extort | hostile | your man | | Told us to go to hell, boss. I counted three words I'd never heard.<br>That one's going to be trouble. |
| Extort | hostile | the owner | aggressive | Get out of here, son.<br>You want money? Work for it, like I do!<br>Try it, and I'll break that arm for you. |
| Extort | hostile | the owner | afraid | No. I... no. I can't. Go away! |
| Extort | hostile | the owner | respectful | I like you, {boss}. I won't pay you, but I like you. |
| Extort | resisted | your man | | Still no. It'll take more than talk.<br>Dug in like a tick. We'll have to do some softening first. |
| Extort | resisted | the owner | aggressive | You again? I'm not fucking paying!<br>Same answer as last week, and louder. |
| Extort | resisted | the owner | afraid | I told you, I haven't got it! Leave me alone! |
| Extort | resisted | the owner | respectful | You're a decent man, so take a decent no. |
| Extort | guarded | your man | | Somebody else's boys were on the door.<br>Place is spoken for, and they weren't shy about it. |
| Extort | guarded | the owner | neutral | I've got protection already. Take it up with them. |
| Intimidate | done | your man | | I straightened {his} collar. {He} got the idea.<br>We talked. Well, I talked. |
| Intimidate | done | the owner | afraid | I heard you. I heard you! Please go.<br>He knew the name of my daughter's school. |
| Intimidate | done | the owner | aggressive | Big talk. Come back when you mean it.<br>I've been threatened by better men, in two languages. |
| Intimidate | done | the owner | respectful | I spoke up for you on this street. More fool me. |
| Assault | done | your man | | The boss sends his regards.<br>{He}'ll live. {He}'ll limp, but {he}'ll live. |
| Assault | done | the owner | afraid | Not the hands, please, I need my hands!<br>Stop! Stop it! What do you want? |
| Assault | done | the owner | aggressive | Is that... all you've got?<br>I'll remember your face, you son of a bitch. |
| Assault | done | the owner | respectful | I told people you were one of the good ones. |
| Trash | done | your man | | Mind the glass on your way out.<br>Redecorated the place. No charge. |
| Trash | done | the owner | afraid | Eleven years I built this. Eleven years.<br>Everything's broken. Everything. |
| Trash | done | the owner | aggressive | You'll pay for every plate, you animals!<br>I've a broom and a bad temper. Get out! |
| Trash | done | the owner | respectful | Why? I'd have done anything you asked. Why? |
| Torch | done | your man | | The boss sent this.<br>You can see it from the river, boss. |
| Torch | done | the owner | | It's gone. It's all gone.<br>Water! Somebody! Oh God, it's all gone. |
| Torch | failed | your man | | Let's get out of here!<br>Fire wagon was round the corner. Rotten luck. |
| Torch | failed | the owner | | It's still standing! You hear me? Still standing!<br>The whole street brought buckets. The whole street! |
| Kill | done | your man | | It's finished. Nobody saw a face.<br>{He} won't be opening tomorrow. |
| Kill | done | the owner | | They told me it's mine now. I don't want any trouble. I'll do what you say.<br>We buried {him} this morning. What do you want from us? |
| Kill | failed | your man | | {He} moved. Go, go, get in the car!<br>I missed, boss. I don't know how. |
| Kill | failed | the owner | | I'm alive, you bastards! And I'm telling the police everything!<br>You should have aimed better. Now I'm going to talk. |
| Raid | done | your man | | Everything in the till, and a ham.<br>Nobody move, nobody bleed. It went like that. |
| Raid | done | the owner | afraid | Take it! Just point that thing somewhere else!<br>That's the rent. That's all of the rent. |
| Raid | done | the owner | aggressive | I hope you're proud. That's a week's wages for four people. |
| Raid | done | the owner | respectful | You could have asked me for it, {boss}. I'd have given it. |
| Raid | failed | your man | | {He} had a shotgun under the counter! Back in the car!<br>Who keeps a gun behind the bread? |
| Raid | failed | the owner | | Come back any time. I've got the other barrel.<br>Run! Go on, run, you cowards! |
| Raid | police | your man | | Cops! Out the back, out the back!<br>Nobody knows us on that street, boss. Somebody rang the precinct before we'd our hats off. |
| Raid | police | the owner | | Officer! Over here! That's them!<br>The police come when I call. Remember that. |
| Raid | rivals | your man | | There were men sitting inside, boss, and they weren't customers.<br>That place is spoken for. They made sure we knew it. |
| Raid | rivals | the owner | | You see? This is what I pay them for.<br>My friends in the back would like a word with you. |
| Raid | neighbours | your man | | The whole street came out, boss. Rolling pins, the lot.<br>I can't shoot a grandmother. We left. |
| Raid | neighbours | the owner | | That's my neighbors out there. All of them. Now get out.<br>You picked the wrong street, mister. |
| Raid | empty | your man | | Eleven cents and a button, boss. That was the till.<br>{He}'d been to the bank already. We were an hour late. |
| Raid | empty | the owner | | Look all you like. It went to the bank this morning.<br>You're robbing me? Get in line behind the landlord. |
| Raid | own kept | your man | | Robbed one of our own. {He} took it as a lesson. |
| Raid | own kept | the owner | | But I pay you! All right. All right. I understand. |
| Raid | own lost | your man | | {He}'s finished with us, boss. Can't say I blame {him}. |
| Raid | own lost | the owner | | I pay you to stop this! Not one more cent, you hear me? |
| Attack | took | your man | | Place is ours. Somebody mop the floor.<br>New management, boss. |
| Attack | took | the owner | | Don't shoot! I only run the place for them. I can run it for you. |
| Attack | destroyed | your man | | There's nothing left to take, boss. That was the idea.<br>They'll need a new address. |
| Attack | destroyed | the owner | | You've started something now. You know that? |
| Attack | failed | your man | | Too many of them! Fall back!<br>They were waiting for us, boss. We lost good men. |
| Attack | failed | the owner | | That all you brought? Send flowers next time.<br>Crawl home and tell them how it went. |
| Take over | took | your man | | {He}'s on the sidewalk and we're behind the counter.<br>Changed the locks already, boss. |
| Take over | took | the owner | afraid | Let me get my coat. Please, just my coat.<br>Take the keys. Take them. I never want to see the place again. |
| Take over | took | the owner | aggressive | My name's over that door! You hear me? Mine!<br>Enjoy it. I'll be back with a crowbar. |
| Take over | took | the owner | respectful | I'd have sold to you, {boss}. You only had to ask. |
| Take over | signed | your man | | {He} signed. Didn't even read it.<br>Not a hand laid on {him}. {He} had the pen out before I sat down. |
| Take over | signed | the owner | | There. It's signed. Now will you leave us be?<br>It's only a building. That's what I'll tell the family. It's only a building. |
| Take over | failed | your man | | We got as far as the door, boss. Then the door hit back.<br>{He}'s barricaded in. We'll have to wear {him} down first. |
| Take over | failed | the owner | | You'll carry me out of here in a box, and not today!<br>Tell your boss it's not for sale, and it's not for stealing. |
| Scout | done | your man | | I know when {he} opens, when {he} shuts and where {he} sleeps.<br>Sat there all week. I could draw you the place. |
| Fortify | done | your man | | Let them come. We've a man on every window.<br>Nobody's getting in there without knocking. |
| Fortify | done | the owner | neutral | Is all this going to be bad for trade?<br>I'll sleep tonight, at least. Thanks, {boss}. |
| Patrol | done | your man | | Walked the lot. Folks were very polite.<br>All quiet, and they know why. |
| Donate | done | Francie | | Let them say what they like about me now.<br>Good deeds. They even feel like it, for a minute. |
| Donate | done | The parish priest | | The parish will remember this, and so will I.<br>God sees where it came from, {boss}. I shan't ask. |
| Donate | done | The soup kitchen | | That's two hundred dinners. Two hundred, {boss}! |
| Donate | done | The matron | | The little ones drew you a picture. You're the tall one. |
| Donate | done | The editor | | Page one: local businessman, big heart. Leave the rest to us. |
| Donate | done | The announcer | | And tonight's program comes to you with the compliments of {boss}! |
| Bribe police | done | Francie | | It's a pleasure doing business with the law.<br>He counted it twice. An honest man. |
| Bribe police | done | The desk sergeant | | Funny thing, that whole file has gone missing.<br>Paperwork burns lovely in this weather. |
| Bribe police | done | The desk sergeant | | My boys have terrible eyesight on that beat. |
| Bribe police | done | The desk sergeant | | Anyone bothers your places there, he bothers us. |
| Bribe police | done | The desk sergeant | | No envelope? Then I've started noticing things again. |
| Buy business | done | Francie | | Signed and paid for. I'm a respectable man.<br>Mine, down to the doorknob. |
| Buy business | done | the owner | | It's yours. I'll keep it running, if you'll keep me on.<br>A fair price. I expected worse, to tell the truth. |
| Open racket | done | Francie | | The back room's open. Knock twice.<br>Now it's a business. |
| Upgrade | done | Francie | | Look at that. You'd nearly pay the prices.<br>It'll earn that back by the summer. |
| Upgrade | done | the owner | neutral | Customers are asking who died and left us money.<br>I've never seen the place so full. |

## Rival gangs against you

`rival/<event>/<outcome>/<who>/<number>`. {rival} is the gang.

| Event | Outcome | Who | Lines |
|---|---|---|---|
| siege | took | your man | {rival} took the place, boss. We couldn't hold it.<br>They came with everything, boss. It's {rival}'s now. |
| siege | failed | your man | {rival} came for us, boss. They went home lighter.<br>Still ours. Tell {rival} to bring more men next time. |
| squeeze | done | your man | {rival} are leaning on our people, boss. This one pays them now. |
| squeeze | done | the owner | They said you couldn't protect me. And where were you?<br>I pay {rival} now. What was I to do? |

## The police

`police/<event>/<who>/<number>`

| Event | Who | Lines |
|---|---|---|
| arrested | the man taken | Get your hands off me! Call the boss! Somebody call the boss!<br>I want a lawyer, and I want my hat.<br>I don't know any {boss}. Never heard of him. |
| arrested | the police | In the wagon, sunshine.<br>You're pinched. Mind your head. |
| raided | the police | This is a raid! Everybody against the wall!<br>Padlock it. All of it. |
| indicted | the police | {boss}? You'd better come with us. |

## A neglected racket

Said by whoever minds the shop over it. `neglect/<racket>/<stage>/<number>`. {gang} is the nearest rival.

| Racket | Stage | Lines |
|---|---|---|
| Speakeasy | slipping | You got to start showing your face in this bar. Half of them are drinking on the cuff. I think I even saw one of {gang} at the back table.<br>Fellas are bringing their own bottles in, {boss}. Nobody's here to tell them no. |
| Speakeasy | fading | I poured four drinks tonight, {boss}, and two were mine. |
| Moonshine still | slipping | Nobody's been by the still in weeks. Jars are walking off, and I'm not a big man, {boss}.<br>One of {gang} was sniffing round the still. Said he liked the smell. |
| Moonshine still | fading | The mash has turned and the fire's out. Send somebody, or I'm pouring it down the drain. |
| Brewery | slipping | Barrels are going out the side door, {boss}, and not to our customers.<br>One of {gang} had a tour of the vats. I don't know who let him in. Nobody's here to stop him. |
| Brewery | fading | The vats are cold and the brewer's looking for honest work. |
| Distillery | slipping | The men are watering the good stuff, {boss}, and drinking the difference. They need to see you.<br>One of {gang} wanted to know how many cases we run. He knew already. |
| Distillery | fading | Not a drop this week. Copper that size makes an awful lonely sound. |
| Rum running | slipping | The boats come in and nobody's here to count the crates, {boss}. So the crates come up short.<br>One of {gang} was waving a lantern on our stretch of water. A boat went to him. |
| Rum running | fading | No boats tonight, nor last night. The skippers think we've shut. |
| Import ring | slipping | The customs man wants his envelope from a face he knows, {boss}. He hasn't seen one in weeks.<br>A cargo was signed for by {gang}. Our cargo, our pier. |
| Import ring | fading | The ships tie up at somebody else's pier now, {boss}. I just watch them. |
| Card games | slipping | You got to start showing your face around this card game. People are stopping to pay. I think I even saw one of {gang} over here.<br>They're playing on promises, {boss}. A promise is no good to the house. |
| Card games | fading | It's two old fellas playing for matches now, {boss}. |
| Dice games | slipping | Somebody's brought his own dice, {boss}, and nobody's here to check them.<br>One of {gang} was holding the stakes last night. Our stakes. |
| Dice games | fading | The blanket's rolled up. They shoot craps down the street now. |
| Gambling den | slipping | The big losers have noticed nobody comes to collect, {boss}. They're losing bigger.<br>One of {gang} stood by the wheel all evening, counting. He wasn't counting his chips. |
| Gambling den | fading | The wheel hasn't turned since Tuesday. I dust it. |
| Numbers racket | slipping | The runners are coming in light, {boss}. They know nobody's checking the slips.<br>Two of my runners are carrying slips for {gang} as well. They didn't even hide it. |
| Numbers racket | fading | I had nine bets today. My own mother plays somewhere else. |
| Prizefight ring | slipping | The fighters want to know who's paying them, {boss}. So do I. Come and stand ringside.<br>One of {gang} told my best boy when to fall down. He fell down. |
| Prizefight ring | fading | No crowd, no purse, no fighters. It's just a rope and a floor. |
| Casino | slipping | The dealers are dealing to their cousins, {boss}. A place like this wants watching.<br>One of {gang} took the good table and asked for the manager. I said you were busy. |
| Casino | fading | The carriage trade's gone home, {boss}. I've sent the band home too. |
| Brothel | slipping | My girls want a man on the door, {boss}, and there hasn't been one in weeks.<br>One of {gang} offered to mind the house for me. I didn't care for how he said it. |
| Brothel | fading | Three rooms empty and the rest packing. I can't keep a house nobody protects. |
| Grifters | slipping | The boys are working the crowds, {boss}, and keeping the lot. Who's to stop them?<br>My best dip is showing his takings to {gang} now. Says at least they turn up. |
| Grifters | fading | There's one lad left on the corner, and I think he's robbing us. |
| Counterfeit press | slipping | Fellas are taking samples home, {boss}. Then spending them. Come and put a scare in somebody.<br>One of {gang} asked me what I print. I said wedding cards. He laughed too long. |
| Counterfeit press | fading | Out of ink, out of paper, and the printer's gone back to wedding cards. |
| Loan shark | slipping | They owed six by Friday, {boss}. It's Monday, and nobody's scared.<br>Folks are paying off {gang} first and us after. They know who'll come knocking. |
| Loan shark | fading | The book's full of names and the drawer's empty, {boss}. |
| Insider trading | slipping | Our friends on the exchange have stopped ringing, {boss}. They like to be taken to lunch.<br>I hear one of {gang} is getting the tips before we do. That's rather the whole business. |
| Insider trading | fading | I read it in the paper this morning, {boss}, same as everybody else. |
| Teamsters | slipping | The drivers are missing their dues, {boss}. They say the union's never at the union hall.<br>One of {gang} stood on a truck and made a speech. They clapped. |
| Teamsters | fading | The hall's empty and the trucks are rolling without us. |

## Events

People who come to you with a choice (`scripts/data/event_defs.gd`). `event/<name>/<number>` is what they say; what comes of each choice follows it.

| Event | Key | Said | Choices |
|---|---|---|---|
| A mouth on the street (loudmouth) |  | {mark} at {markshop} is telling the whole street not to pay you. People are starting to listen, {boss}.<br>I pay you and say nothing. {mark} pays nobody, and laughs at me for it. In front of my customers! | **Send a man to {mark}** It's in your plan. {who} will be watching the window.<br>**Buy {mark} a new opinion** {mark} counts it twice, and finds nothing more to say.<br>**Let him talk** He talks. Nobody stops him. |
| Rent day (rent) |  | They're putting us in the street on Friday, {boss}. I've nobody else to ask.<br>I'm short on the rent, and the landlord won't hear another word. They say you're a man who remembers a favour. | **Pay the rent** By nightfall every kitchen on the block has heard about it.<br>**Have a man visit the landlord** It's in your plan. The landlord has no idea yet.<br>**Not your trouble** The furniture is on the footpath by Friday. |
| Fell off a wagon (iron) |  | Revolver, {boss}. Army issue, hardly fired. I need it gone tonight and I'm not asking shop prices. | **Buy it** It's clean, and it's yours. One more gun for the boys.<br>**Take it off him** He leaves lighter than he came. / He was quicker on the stairs than your man. No gun, and he'll tell the story.<br>**Send him on his way** He shrugs, and tries the next street. |
| A light envelope (short) |  | It's not all there this week, {boss}. The boy's been sick, and the doctor doesn't take excuses.<br>I'm short. I won't lie to you. Give me the week and I'll make it right. | **Let him off, and add to it** He doesn't know where to look. He'll not forget it.<br>**Take it out of the till** The till is empty, and the street watched it happen.<br>**Take what's there** You take the light envelope. He'll wonder how light the next one can be. |
| Somebody at the door (hopeful) |  | I threw a man through a window last night for less than you'd pay me, {boss}. I'd sooner do it for you.<br>I'm done breaking my back for the foreman. Give me a week. If I'm no good, throw me out. | **Take {who} on** No signing money, only the wage. {who} starts today.<br>**A few dollars, and home to the family** A steady job somewhere else, then. The family will thank you for it.<br>**No work here** There's always somebody else hiring. |
| The church roof (roof) |  | The rain's coming in over the altar, Mr. Hulahan. God provides, but He does like a hand with the slates. | **Pay for the slates** He says your name from the pulpit. People turn round to look.<br>**Lend him the boys for a day** They're bad roofers, but the whole parish came out to watch.<br>**Say a prayer for him** He puts another bucket under it. |
| Somebody saw (witness) |  | I was at my window, {boss}. I saw your man's face. I haven't told anybody. Not yet.<br>The police came asking what I saw. I said I'd have to think about it. I'm still thinking. | **Help {who} forget** It was dark. It could have been anybody.<br>**Send a man round to explain** {who} saw nothing, and is very sure of it now. / {who} went straight from your man to the precinct.<br>**Take your chances** {who} thinks better of it. This time. / {who} talked. The police have a description. |
| A bad debt (debt) |  | Cards, {boss}. I owe {price} to people who don't send letters. Clear it, and you can have your envelope every week, and no argument. | **Clear the debt** {shop} pays you now. No heat, and nobody hurt.<br>**Wait until he's desperate** He's sold the good chairs. He won't put up much of a fight now. / A brother-in-law came through with the money. He has no need of you.<br>**His cards, his trouble** He goes to look for somebody else. |
| The press would like a word (reporter) |  | Vera Lindqvist, Harbor Beacon. I'm writing about the man who runs this end of town. I can spell your name right, or I can spell it out. | **Give her the interview** Half the city knows your name now. The other half can read.<br>**Buy a different story** It runs on page six: local man generous to orphans.<br>**No comment** She writes it anyway. "Declined to comment" looks bad in print. |
| A better offer (poached) |  | I got an offer, boss. {gang}. More than I'm getting here. I'd sooner stay, but I can count. | **Give {who} a raise** He shakes on it. That's the end of that.<br>**Money in his hand** He puts it away without counting it. He's staying. / He took the money and took the job. You'll not see either again.<br>**Tell him to think about it** He thinks about it, and he's at work on Monday. / His chair is empty on Monday. |
| A boat that isn't on the list (boat) |  | There's a boat in tonight with forty cases of Canadian under the fish. The buyer got cold feet. {price}, and it's yours. Sell it on by the weekend. | **Take the lot** Sold before it was off the truck. {gain} in hand. / There were lanterns on the pier. The whisky's in the harbor, and so is your money.<br>**Tell the police about it** The sergeant gets his picture in the paper. The docks remember who told.<br>**Leave the fish alone** Somebody else drinks it. |
| Trouble at the gate (picket) |  | The company's bringing in strike-breakers tomorrow. Twenty of them. We could use some lads who don't frighten easy, {boss}. | **Stand with the strikers** The strike-breakers took one look. The whole shift knows your name.<br>**Sell your men to the company** The company pays {gain}, cash. The men at the gate saw who came.<br>**Stay out of it** It's in the paper by Sunday, without you. |
| Word gets round (thanks) |  | I heard what you did about {mark}, {boss}. The street heard too.<br>It's quiet since your man called on {mark}. I'm in your debt. | **Think nothing of it**  |
| Nothing came of it (let_down) |  | You said you'd see to {mark}. I waited all week, {boss}. He's still laughing. | **Send something for the trouble** It helps, a little.<br>**These things happen** It gets around that you don't always deliver. |
| Paid in full (hit_paid) | yes | A clean job. {gain}, as agreed. I'll remember you the next time I've something that needs doing. | **Pleasure doing business**  |
| No job, no money (hit_missed) | yes | I asked for one thing. {mark} opened up on Monday morning, whistling. I'll ask somebody else the next time. | **Let him hang up**  |
| A policeman at your table (payoff) | yes | You've been noisy, Mr. Hulahan. My captain can't sleep. {price} would help him sleep. For a while.<br>I could write down everything I've heard about you this month, or I could lose my pencil. Pencils cost {price}. | **Pay him** He finishes your coffee and leaves by the back. It buys you time, and only time.<br>**Show him the door** "Suit yourself." There's a man across the street by evening, writing.<br>**Say nothing at all** He waits a minute, puts his hat on, and leaves. He'll be back, and he won't be cheaper. |
| {rival} wants his share (tribute) | yes | You're doing well for a man nobody asked here. {price}, and my boys won't notice you for a while. That's a friendly number.<br>Every street has a price, Mr. Hulahan. Yours is {price}. Ask anybody what happens when it isn't paid. | **Pay him** It sticks in the throat, but {gang} will keep their hands off for six weeks.<br>**Send his messenger back bruised** The city hears about it by breakfast. So does {rival}.<br>**Tell him no** "Then we'll speak another way."<br>**Leave it unanswered** {rival} isn't a man who likes to wait. |
| {rival} offers his hand (pact) | yes | We could spend the year burying each other's friends, or we could both get rich. You stay off mine, I stay off yours. Eight weeks. | **Shake on it** Eight weeks. You both count your fingers afterwards.<br>**Ask him to pay for the peace** He laughs, and he pays. {gain}, and eight weeks of quiet. / He stops smiling. There's no deal, and he won't forget you asked.<br>**Leave his hand where it is** He puts it back in his pocket. |
| {rival} is short of cash (sale) | yes | I've a lawyer to pay, and he won't take shops. {count} of mine, near enough to you. {price} and my boys stop calling on them. Yours can start. | **Buy them** He signs nothing, and neither do you. The envelopes come to you now.<br>**Offer half** He swears for a minute, and takes it. / "I'd sooner burn them." He keeps his shops, and you keep your money.<br>**Let him sweat** He finds the money somewhere else. |
| {rival} has a job for you (contract) | yes | There's a man called {mark}, at {markshop}. He pays {other}, and it makes him brave. I can't be seen near him. You can. {gain} when it's done. | **Take the job** It's in your plan. {rival} will pay when he hears about it.<br>**Warn {other} instead** {other} are grateful. {rival} will work out who told them.<br>**Not your fight** He'll find somebody hungrier. |
| A message from {rival} (reprisal) | yes | Shame about {shop}. All that glass. That's what a street looks like when nobody's minding it properly. | **Answer him at {markshop}** It's in your plan. He'll get his answer.<br>**Pay to end it** He takes it, and he takes his time counting it.<br>**Sweep up the glass** People saw it happen. They also saw nobody do anything about it. |
| You broke your word (broken_word) | yes | We shook hands, Mr. Hulahan. I went to {shop} to ask what a handshake is worth to you. It didn't take long to find out. | **Pay for what you did** He takes the money. He doesn't take your hand.<br>**Then it's war** So it is. |
