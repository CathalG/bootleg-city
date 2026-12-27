# Glossary: who says what, and what each thing still needs

Written by `tools/make_glossary.tscn` from `scripts/data/line_defs.gd`, `scripts/data/voice_defs.gd` and the asset folders. Change those, not this file, then run it again.

749 lines in all. A voice recording for a line is to be named after its key: `greet/owner/afraid/0` is the first line under Greetings, owner, afraid. No voices are recorded yet.

Contents: [Torch, for the first voices](#torch-for-the-first-voices), [Buildings](#buildings), [People](#people), [Greetings](#greetings), [Communities](#communities), [Taking an order](#taking-an-order), [Doing the job](#doing-the-job), [How it went](#how-it-went), [Bystanders](#bystanders), [The police](#the-police).

## Torch, for the first voices

Everything anyone says about a torching, in the order it plays. The key is the recording's file name.

| When | Voice | Tone | Line | Key |
|---|---|---|---|---|
| Takes the order | Gangster |  | Somebody bring matches. | `accept/torch/0` |
| Takes the order | Gangster |  | It'll be a warm night for it. | `accept/torch/1` |
| Throws it | Gangster | neutral | Light it. Stand back. Now! | `doing/torch/neutral/0` |
| Throws it | Gangster | neutral | Here's a drink on the house! | `doing/torch/neutral/1` |
| Throws it | Gangster | neutral | One good throw, that's all it takes. | `doing/torch/neutral/2` |
| Throws it | Gangster | neutral | Watch the window. Watch it... there she goes. | `doing/torch/neutral/3` |
| Throws it | Gangster | aggressive | Burn, you son of a bitch! | `doing/torch/aggressive/0` |
| Throws it | Gangster | aggressive | Let the whole street see it! | `doing/torch/aggressive/1` |
| Throws it | Gangster | respectful | Compliments of Mr. Hulahan! | `doing/torch/respectful/0` |
| Throws it | Gangster | respectful | You were asked nicely. You were asked twice. | `doing/torch/respectful/1` |
| Sees the fire | Anyone | neutral | Fire! There's a fire! | `react/torch/neutral/0` |
| Sees the fire | Anyone | neutral | Somebody ring for the engines! | `react/torch/neutral/1` |
| Sees the fire | Anyone | neutral | Did you see that? He threw it from across the street! | `react/torch/neutral/2` |
| Sees the fire | Anyone | afraid | Run! Run, before it reaches us! | `react/torch/afraid/0` |
| Sees the fire | Anyone | afraid | I didn't see who. I didn't see anybody! | `react/torch/afraid/1` |
| Sees the fire | Anyone | aggressive | Murderers! There are families on this street! | `react/torch/aggressive/0` |
| Sees the fire | Anyone | aggressive | I saw you! I saw your face! | `react/torch/aggressive/1` |
| Sees the fire | Anyone | respectful | They were warned. Still, I wouldn't wish that on anyone. | `react/torch/respectful/0` |
| Sees the fire | Irish |  | Jesus, Mary and Joseph, the whole place is going up! | `voice/irish/react/torch/0` |
| Sees the fire | Irish |  | Get the children out! Knock on every door! | `voice/irish/react/torch/1` |
| Sees the fire | Italian |  | Madonna mia, fire! Fire! | `voice/italian/react/torch/0` |
| Sees the fire | Italian |  | Water! Everybody, buckets, quick! | `voice/italian/react/torch/1` |
| Sees the fire | Jewish |  | Gevalt, there's people upstairs! Wake them, wake everybody! | `voice/jewish/react/torch/0` |
| Sees the fire | Jewish |  | I've seen a street burn before. I hoped never again. *(born abroad)* | `voice/jewish/react/torch/1` |
| Sees the fire | German |  | Mein Gott, it is spreading! Wet the roofs! | `voice/german/react/torch/0` |
| Sees the fire | German |  | Make a line! Pass the buckets! Quickly! | `voice/german/react/torch/1` |
| Sees the fire | Polish |  | Matko Boska, the roof is catching! | `voice/polish/react/torch/0` |
| Sees the fire | Polish |  | My cousin lives next door! Let me through! | `voice/polish/react/torch/1` |
| Sees the fire | Russian |  | Bozhe moi. Stand back, the windows will go! | `voice/russian/react/torch/0` |
| Sees the fire | Russian |  | I have seen palaces burn. It never sounds different. *(born abroad)* | `voice/russian/react/torch/1` |
| Sees the fire | Black American |  | Lord have mercy, that's fire! Who's still inside? | `voice/black/react/torch/0` |
| Sees the fire | Black American |  | Get Mrs. Tate's boys off the third floor! Move! | `voice/black/react/torch/1` |
| Sees the fire | Chinese |  | Fire! Wake the men upstairs, they work nights! | `voice/chinese/react/torch/0` |
| Sees the fire | Chinese |  | Wet the blankets! It'll jump the alley! | `voice/chinese/react/torch/1` |
| Sees the fire | Yankee |  | Fire! For God's sake, somebody ring the alarm! | `voice/american/react/torch/0` |
| Sees the fire | Yankee |  | Stand back, stand back! The whole front's coming down! | `voice/american/react/torch/1` |
| Sees the fire | Child |  | Look at the fire! Look how big it is! | `react/child/torch/0` |
| Sees the fire | Child |  | Is there somebody in there, mister? | `react/child/torch/1` |
| Sees the fire | Priest |  | Is everyone out? Tell me everyone is out! | `react/priest/torch/0` |
| Sees the fire | Police | neutral | Get back, all of you! Who saw this start? | `react/police/torch/neutral/0` |
| Sees the fire | Police | neutral | Ring for the engines! And nobody leaves! | `react/police/torch/neutral/1` |
| Sees the fire | Police | respectful | Bad wiring, I'd say. I'll write down bad wiring. | `react/police/torch/respectful/0` |
| It burns down | Gangster |  | The boss sent this. | `outcome/torch/done/doer/0` |
| It burns down | Gangster |  | You can see it from the river, boss. | `outcome/torch/done/doer/1` |
| It burns down | Owner |  | It's gone. It's all gone. | `outcome/torch/done/victim/0` |
| It burns down | Owner |  | Water! Somebody! Oh God, it's all gone. | `outcome/torch/done/victim/1` |
| It burns down | Owner, Irish |  | My father's name was over that door. God forgive you. | `voice/irish/victim/torch/0` |
| It burns down | Owner, Italian |  | Twenty years of my life, and it burns in ten minutes. | `voice/italian/victim/torch/0` |
| It burns down | Owner, Jewish |  | Everything we carried here was in that room. Everything. *(born abroad)* | `voice/jewish/victim/torch/0` |
| It burns down | Owner, German |  | I laid that floor myself. Every board. | `voice/german/victim/torch/0` |
| It burns down | Owner, Polish |  | We saved nine years for this. Nine years. | `voice/polish/victim/torch/0` |
| It burns down | Owner, Russian |  | Second time I lose everything. The second time is quieter. *(born abroad)* | `voice/russian/victim/torch/0` |
| It burns down | Owner, Black American |  | Built it with my own two hands. I can build it again, too. | `voice/black/victim/torch/0` |
| It burns down | Owner, Chinese |  | Four of us shared that shop. Four families. | `voice/chinese/victim/torch/0` |
| It burns down | Owner, Yankee |  | My grandfather opened those doors. I shall have to tell my father. | `voice/american/victim/torch/0` |
| It's put out | Gangster |  | Let's get out of here! | `outcome/torch/failed/doer/0` |
| It's put out | Gangster |  | Fire wagon was round the corner. Rotten luck. | `outcome/torch/failed/doer/1` |
| It's put out | Owner |  | It's still standing! You hear me? Still standing! | `outcome/torch/failed/victim/0` |
| It's put out | Owner |  | The whole street brought buckets. The whole street! | `outcome/torch/failed/victim/1` |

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

## Communities

How each community talks, on top of the lines everyone shares. Citizens greet you this way two times in three. `voice/<community>/...`. *(born abroad)* marks a line only an immigrant says.

### Irish

| When | Lines |
|---|---|
| Greeting, neutral | Grand day, for them that has the time.<br>You've the look of a man with a story. I've no time for it. |
| Greeting, afraid | I saw nothing, heard nothing, and I'm away home.<br>Ah now, I've children waiting on their tea. |
| Greeting, aggressive | We'd landlords like you at home. We ran them out. *(born abroad)*<br>Your mother must be fierce proud. |
| Greeting, respectful | God bless the work, {boss}.<br>You're one of our own, and we don't forget it. |
| Sees violence or a robbery | Holy Mother, would somebody not stop them? |
| Sees a fire | Jesus, Mary and Joseph, the whole place is going up!<br>Get the children out! Knock on every door! |
| Sees a killing | Lord have mercy on {him}. Somebody go for Father. |
| Sees a shakedown | Another hand out for the rent. It's home from home. *(born abroad)* |
| Sees a gift to the neighbourhood | Fair play to him. There's many a rich man wouldn't. |
| Their place is torched | My father's name was over that door. God forgive you. |
| Hurt or robbed, and hostile | May you never have a day's luck from it! |
| Working for you | Say the word and I'm your man.<br>Sure, what else would I be doing? |

### Italian

| When | Lines |
|---|---|
| Greeting, neutral | You look hungry. Everybody in this city looks hungry.<br>Good morning. You want something, or you're just standing? |
| Greeting, afraid | I mind my own business. My family, my work, that's all.<br>Madonna. Please, not in front of the children. |
| Greeting, aggressive | I crossed an ocean to get away from men like you. *(born abroad)*<br>My nonna would chase you with a spoon. |
| Greeting, respectful | {boss}, you come eat with us on Sunday. I insist.<br>My house is your house. I mean it. |
| Sees violence or a robbery | Basta! Enough! {He}'s had enough! |
| Sees a fire | Madonna mia, fire! Fire!<br>Water! Everybody, buckets, quick! |
| Sees a killing | {He} has a family. Somebody has to tell the family. |
| Sees a shakedown | First they ask nicely. I know this song. |
| Sees a gift to the neighbourhood | A man who gives like that, I light a candle for him. |
| Their place is torched | Twenty years of my life, and it burns in ten minutes. |
| Hurt or robbed, and hostile | You have no shame. No shame at all! |
| Working for you | For you, boss, with pleasure.<br>I know a guy on that street. I know a guy on every street. |

### Jewish

| When | Lines |
|---|---|
| Greeting, neutral | You're buying, or you're keeping me company?<br>How am I? Don't ask. Better you should ask tomorrow. |
| Greeting, afraid | Please. We came here so nobody should knock at night. *(born abroad)*<br>Whatever it is, I don't know from it. |
| Greeting, aggressive | My family outlasted a tsar. We'll outlast you.<br>For this kind of nerve there should be a tax. |
| Greeting, respectful | You should live and be well, {boss}.<br>A mensch. I said it at supper, and nobody argued. |
| Sees violence or a robbery | Look at this. In daylight, like it was nothing. |
| Sees a fire | Gevalt, there's people upstairs! Wake them, wake everybody!<br>I've seen a street burn before. I hoped never again. *(born abroad)* |
| Sees a killing | {He} said good morning to me. This morning, {he} said it. |
| Sees a shakedown | There's always somebody with his hand out. Only the hats change. |
| Sees a gift to the neighbourhood | So he gives. Let him give. The children eat either way. |
| Their place is torched | Everything we carried here was in that room. Everything. *(born abroad)* |
| Hurt or robbed, and hostile | You feel big now? You should be ashamed. |
| Working for you | I've figured the angles. It can be done.<br>You want it quick, or you want it smart? |

### German

| When | Lines |
|---|---|
| Greeting, neutral | Good day. I am due at work in six minutes.<br>The street was swept this morning. Please keep it so. |
| Greeting, afraid | I want no trouble. I have papers, I have work, I have a clean name.<br>Please, let me pass. |
| Greeting, aggressive | There are rules here. You will learn them.<br>Honest people work for their money. You should try it. |
| Greeting, respectful | You keep your word, {boss}. That is worth something.<br>Good order on this street, since you came. |
| Sees violence or a robbery | This is a disgrace. Somebody will answer for it. |
| Sees a fire | Mein Gott, it is spreading! Wet the roofs!<br>Make a line! Pass the buckets! Quickly! |
| Sees a killing | Cover {him}. Have some decency, cover {him}. |
| Sees a shakedown | A tax with no receipt. I know what to call that. |
| Sees a gift to the neighbourhood | Money well spent. I would have asked for a receipt. |
| Their place is torched | I laid that floor myself. Every board. |
| Hurt or robbed, and hostile | I shall remember every one of your faces. |
| Working for you | It will be done properly.<br>I have a plan. Also a second plan. |

### Polish

| When | Lines |
|---|---|
| Greeting, neutral | Twelve hours at the yards. Whatever it is, ask me Sunday.<br>Good day to you. Cold wind, no? |
| Greeting, afraid | Please, there's a baby coming at home. Let me by.<br>I say nothing to nobody. You have my word. |
| Greeting, aggressive | Three empires could not move us. You think you can?<br>Go on, pick on somebody who works for a living. |
| Greeting, respectful | Sto lat, {boss}. May you live a hundred years.<br>My mother put you in her prayers, right after the Pope. |
| Sees violence or a robbery | Leave {him} be! What did {he} ever do to you? |
| Sees a fire | Matko Boska, the roof is catching!<br>My cousin lives next door! Let me through! |
| Sees a killing | Take your hat off. That was a person. |
| Sees a shakedown | We work, they collect. Same as the old country. |
| Sees a gift to the neighbourhood | That is a week of bread for somebody. God sees it. |
| Their place is torched | We saved nine years for this. Nine years. |
| Hurt or robbed, and hostile | Do your worst. I still know what is right. |
| Working for you | Heavy work? Good. I like heavy work.<br>Tell me once. It is enough. |

### Russian

| When | Lines |
|---|---|
| Greeting, neutral | You call this cold? This is spring.<br>I worked for a count once. Now I wait for the tram. *(born abroad)* |
| Greeting, afraid | I have met men with your eyes before. I left the country. *(born abroad)*<br>Take the hat, take the coat. Leave me the way home. |
| Greeting, aggressive | I walked across Siberia. You, I can walk around. *(born abroad)*<br>Your threats are small. I grew up with large ones. *(born abroad)* |
| Greeting, respectful | We should drink to your health, {boss}. Twice, to be safe.<br>At home we would call you a serious man. It's a compliment. *(born abroad)* |
| Sees violence or a robbery | So. It is the same here. *(born abroad)* |
| Sees a fire | Bozhe moi. Stand back, the windows will go!<br>I have seen palaces burn. It never sounds different. *(born abroad)* |
| Sees a killing | Close {his} eyes, somebody. Please. |
| Sees a shakedown | Pay, or don't pay. Either way you do not sleep. |
| Sees a gift to the neighbourhood | Perhaps he has a soul after all. A small one. |
| Their place is torched | Second time I lose everything. The second time is quieter. *(born abroad)* |
| Hurt or robbed, and hostile | You are not the first. You are not even the worst. |
| Working for you | Is it dangerous? Good, I was getting bored.<br>I will go. I dress warm, and I go. |

### Black American

| When | Lines |
|---|---|
| Greeting, neutral | Afternoon. You're a long way from your side of town.<br>Choir practice at six, second shift at eight. Make it quick. |
| Greeting, afraid | I don't want any part of this. I've got people depending on me.<br>Mister, I'm just trying to get home. |
| Greeting, aggressive | My folks didn't come north to bow to the likes of you.<br>This is our block. We built it and we'll keep it. |
| Greeting, respectful | You've done right by us, {boss}. Folks noticed.<br>Come by on Sunday. There's a plate with your name on it. |
| Sees violence or a robbery | Lord, look at that. Somebody's child, being done that way. |
| Sees a fire | Lord have mercy, that's fire! Who's still inside?<br>Get Mrs. Tate's boys off the third floor! Move! |
| Sees a killing | Somebody hold {his} hand. Don't let {him} lie there alone. |
| Sees a shakedown | Working people pay twice for everything. Always did. |
| Sees a gift to the neighbourhood | Well now. That'll feed some folks, and I won't say otherwise. |
| Their place is torched | Built it with my own two hands. I can build it again, too. |
| Hurt or robbed, and hostile | I've stood up to worse than you, and I'm still standing. |
| Working for you | I've got you, boss. Smooth and quiet.<br>Tell me where, and I'll have it done by supper. |

### Chinese

| When | Lines |
|---|---|
| Greeting, neutral | Good morning. If it's about the laundry, Thursday.<br>You're standing in my light, friend. |
| Greeting, afraid | We keep to ourselves here. Please, let it stay that way.<br>I have a father to support. I can't have trouble. |
| Greeting, aggressive | We've been told to leave by professionals. We're still here.<br>The family association will hear about this. |
| Greeting, respectful | You're welcome here, {boss}. Have some tea before you go.<br>My uncle speaks well of you, and he speaks well of nobody. |
| Sees violence or a robbery | Come inside. Shut the door. Don't let them see you looking. |
| Sees a fire | Fire! Wake the men upstairs, they work nights!<br>Wet the blankets! It'll jump the alley! |
| Sees a killing | Send word to {his} family. They shouldn't hear it from a newspaper. |
| Sees a shakedown | The city charges us, the police charge us, and now him. |
| Sees a gift to the neighbourhood | A gift is a gift. We'll remember it at New Year. |
| Their place is torched | Four of us shared that shop. Four families. |
| Hurt or robbed, and hostile | Break what you like. You won't see me kneel. |
| Working for you | Leave it with me. Nobody notices me until it's done.<br>I've already walked the street twice. I'm ready. |

### Yankee

| When | Lines |
|---|---|
| Greeting, neutral | Good day. I don't believe we've been introduced.<br>I'm expected at the office, if you'll excuse me. |
| Greeting, afraid | I have a wallet. Take it, and let's say no more.<br>I really don't want to be involved. |
| Greeting, aggressive | My family has lived here since 1790. Yours is just passing through.<br>I dine with a judge, you know. |
| Greeting, respectful | {boss}! The committee would love to have you at dinner.<br>Whatever they say at the club, I find you perfectly civil. |
| Sees violence or a robbery | Good heavens. Is nobody going to telephone the police? |
| Sees a fire | Fire! For God's sake, somebody ring the alarm!<br>Stand back, stand back! The whole front's coming down! |
| Sees a killing | Dear God. Don't look, darling. Don't look. |
| Sees a shakedown | This sort of thing never used to happen on our side of town. |
| Sees a gift to the neighbourhood | Generous, I'll grant him that. One does wonder where it comes from. |
| Their place is torched | My grandfather opened those doors. I shall have to tell my father. |
| Hurt or robbed, and hostile | You'll hear from my attorney! Do you understand me? |
| Working for you | Consider it a gentleman's agreement.<br>I know the type. Leave him to me. |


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

## Doing the job

What your man says in the middle of it. Hotheads (aggressive) and loyal men (respectful) mix in their own. Not played in the game yet. `doing/<action>/<mood>/<number>`

| Order | Mood | Lines |
|---|---|---|
| Extort | neutral | Nice place. Be a shame if it had a run of bad luck.<br>Same day every week. In an envelope.<br>Think of it as rent on your good health. |
| Extort | aggressive | Open the till. I won't ask it twice. |
| Extort | respectful | {boss} looks after his own. Now you're one of them. |
| Intimidate | neutral | You lock up alone, do you? Every night?<br>I'm only here to talk. You wouldn't like the next fella. |
| Intimidate | aggressive | Look at me when I'm talking to you! |
| Intimidate | respectful | {boss} asked me to be polite. So this is polite. |
| Assault | neutral | Nothing personal. Hold still.<br>This is the short lesson. There's a long one. |
| Assault | aggressive | Get up! Get up, I'm not finished! |
| Assault | respectful | That's for wasting {boss}'s time. |
| Trash | neutral | Everything on the shelves. Everything.<br>Mind your eyes, lads. |
| Trash | aggressive | Give me that chair. No, the big one! |
| Trash | respectful | {boss} says you should redecorate. |
| Torch | neutral | Light it. Stand back. Now!<br>Here's a drink on the house!<br>One good throw, that's all it takes.<br>Watch the window. Watch it... there she goes. |
| Torch | aggressive | Burn, you son of a bitch!<br>Let the whole street see it! |
| Torch | respectful | Compliments of {boss}!<br>You were asked nicely. You were asked twice. |
| Kill | neutral | Turn around. Slowly. That's it.<br>Sorry, friend. It's only business. |
| Kill | aggressive | You had this coming a long time! |
| Kill | respectful | {boss} wants you to know he did ask. |
| Raid | neutral | Hands on the counter! This'll take one minute.<br>The till. Then the box under the till. |
| Raid | aggressive | Move and I'll put you through that wall! |
| Raid | respectful | In and out, boys, the boss is waiting. |
| Attack | neutral | Go! Go! Through the front!<br>Keep firing! Watch the upstairs window! |
| Attack | aggressive | Come out, you cowards! Come on out! |
| Attack | respectful | This is {boss}'s street now! |
| Take over | neutral | Keys on the counter. You don't work here any more.<br>Sign it. The pen works, I checked. |
| Take over | aggressive | Out! It's my door you're standing in now! |
| Take over | respectful | This place belongs to {boss} from tonight. |
| Scout | neutral | Opens at eight. Walks to the bank at noon. Alone.<br>Two on the door, one asleep. |
| Scout | aggressive | Three hours looking at a door. Let me kick it. |
| Scout | respectful | The boss will want to know about that side gate. |
| Fortify | neutral | Two bags deep on the windows. And one on the stairs.<br>You take the roof. I'll take the coffee. |
| Fortify | aggressive | I hope they try it. I hope they try it tonight. |
| Fortify | respectful | Nobody touches what's {boss}'s. |
| Patrol | neutral | Afternoon, all. Don't mind us.<br>Slow down. Let them get a good look. |
| Patrol | aggressive | What are you looking at? That's right. Nothing. |
| Patrol | respectful | Any trouble on this street, you tell {boss}'s boys. |
| Donate | Francie | Take it. And spell the name right. |
| Bribe police | Francie | You dropped this envelope, officer. |
| Buy business | Francie | Where do I sign? And who do I make smile? |
| Open racket | Francie | Put the barrels behind the false wall. No, the other false wall. |
| Upgrade | Francie | Brass on the bar, and lamps you can't read by. |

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

## Bystanders

What people nearby make of it, by how they feel about you. Half the time they use their community's words instead. Not played in the game yet. `react/<action>/<mood>/<number>`

| Order | Mood | Lines |
|---|---|---|
| Extort | neutral | That's the insurance man. The other kind. |
| Extort | afraid | Don't stare. They'll do our door next. |
| Extort | aggressive | Robbers with clean collars. Don't give them a cent! |
| Extort | respectful | Pay him. It's the only money on this street that buys anything. |
| Intimidate | neutral | That didn't look like a friendly chat. |
| Intimidate | afraid | Did you see {his} face? White as a plate. |
| Intimidate | aggressive | Big man, scaring shopkeepers! |
| Intimidate | respectful | {He} should have listened the first time. |
| Assault | neutral | Somebody get {him} a doctor. |
| Assault | afraid | Oh God, there's blood. Keep walking, keep walking. |
| Assault | aggressive | Four against one! Is that how you do it? |
| Assault | respectful | {He} must have done something. {boss} isn't like that. |
| Trash | neutral | There goes the window. There goes the other window. |
| Trash | afraid | Get away from the glass! Get back! |
| Trash | aggressive | Who's going to pay for that, you thugs? |
| Trash | respectful | Shame about the shop. It'll be settled, you'll see. |
| Torch | neutral | Fire! There's a fire!<br>Somebody ring for the engines!<br>Did you see that? He threw it from across the street! |
| Torch | afraid | Run! Run, before it reaches us!<br>I didn't see who. I didn't see anybody! |
| Torch | aggressive | Murderers! There are families on this street!<br>I saw you! I saw your face! |
| Torch | respectful | They were warned. Still, I wouldn't wish that on anyone. |
| Kill | neutral | Is {he}... Somebody check if {he}'s breathing. |
| Kill | afraid | I was never here. You never saw me here. |
| Kill | aggressive | Butchers! {He} never hurt a soul! |
| Kill | respectful | I won't say who. But I won't sleep tonight. |
| Raid | neutral | They're robbing the place! In broad daylight! |
| Raid | afraid | They've got guns. Get down, get down! |
| Raid | aggressive | Thieves! Somebody stop that car! |
| Raid | respectful | Leave it. They're after the till, not us. |
| Attack | neutral | That's not a car backfiring. That's not a car! |
| Attack | afraid | Get under something! Stay down! |
| Attack | aggressive | Shoot each other somewhere else! |
| Attack | respectful | Good. That other crowd had it coming. |
| Take over | neutral | They went in as customers. I don't think they're coming out as customers. |
| Take over | afraid | They've put {him} out of {his} own shop. Say nothing. |
| Take over | aggressive | That's {his} place! You can't just take it! |
| Take over | respectful | New owner. I'd say the hours will improve. |
| Scout | neutral | Same fella, same newspaper, three hours now. |
| Scout | afraid | Somebody's watching the shop. Pull the blind. |
| Scout | aggressive | Can I help you, or are you just nailed there? |
| Scout | respectful | That's one of {boss}'s. Bring him a coffee. |
| Fortify | neutral | Sandbags? Is there a flood coming? |
| Fortify | afraid | If they need all that, I don't want to live next door. |
| Fortify | aggressive | It's a street, not a fort! |
| Fortify | respectful | Safest corner in the city, that. |
| Patrol | neutral | There they go again, taking the air. |
| Patrol | afraid | Cross over. Don't look at them. |
| Patrol | aggressive | You don't own the pavement! |
| Patrol | respectful | I leave my door unlocked since they started walking by. |
| Donate | neutral | Free soup or a new roof, I'm not asking questions. |
| Donate | afraid | What does he want for it, though? |
| Donate | aggressive | Blood money. It spends the same, but it's blood money. |
| Donate | respectful | That's {boss} for you. Doesn't even wait for thanks. |
| Bribe police | neutral | Funny, that policeman's suddenly very fond of the river view. |
| Bribe police | afraid | If the police are his, who do we call? |
| Bribe police | aggressive | Bought and paid for, badge and all. |
| Bribe police | respectful | At least he pays them to leave us alone too. |
| Buy business | neutral | New name over the door, I see. |
| Buy business | afraid | Be polite in there from now on. Very polite. |
| Buy business | aggressive | That used to be an honest shop. |
| Buy business | respectful | About time somebody with money took that place on. |
| Open racket | neutral | Lot of people going in there. Not many bags coming out. |
| Open racket | afraid | I don't know what's in the back. I don't want to know. |
| Open racket | aggressive | We all know what goes on in that back room! |
| Open racket | respectful | Knock twice and say I sent you. |
| Upgrade | neutral | Very fancy. I suppose the prices are fancy too. |
| Upgrade | afraid | Nice lamps. I wonder who paid for them. |
| Upgrade | aggressive | You can paint it. It still stinks. |
| Upgrade | respectful | Look at that! The whole street looks better for it. |

Children, priests and policemen have their own. A policeman you pay is under respectful. `react/<who>/<what>/<number>`

| Who | Sees | Mood | Lines |
|---|---|---|---|
| child | violence or a robbery |  | Ma! Ma, they're fighting! |
| child | a fire |  | Look at the fire! Look how big it is!<br>Is there somebody in there, mister? |
| child | a killing |  | Why isn't {he} getting up? |
| child | a shakedown |  | Why's {he} giving that man money? |
| child | a gift to the neighbourhood |  | Is it for us? All of it? |
| child | a bribe |  | That cop just got a present! |
| child | your men about |  | Are those real gangsters? Can I hold the hat? |
| child | you open for business |  | Will they have candy? |
| priest | violence or a robbery |  | Stop this! In God's name, stop! |
| priest | a fire |  | Is everyone out? Tell me everyone is out! |
| priest | a killing |  | Let me through. Let me pray with {him}. |
| priest | a shakedown |  | The wages of that, my son, are not paid in dollars. |
| priest | a gift to the neighbourhood |  | Charity covers a multitude of sins. He'll need it to. |
| priest | a bribe |  | Render unto Caesar. I don't believe that's what was meant. |
| priest | your men about |  | Walk in peace, lads. I'd settle for walking past. |
| priest | you open for business |  | An honest trade is a fine thing. If it is one. |
| police | violence or a robbery | neutral | Break it up! Break it up, all of you! |
| police | violence or a robbery | respectful | I'll walk round the block. Slowly. |
| police | a fire | neutral | Get back, all of you! Who saw this start?<br>Ring for the engines! And nobody leaves! |
| police | a fire | respectful | Bad wiring, I'd say. I'll write down bad wiring. |
| police | a killing | neutral | Nobody move! Nobody touch {him}! |
| police | a killing | respectful | Heart trouble, was it? I'll put down heart trouble. |
| police | a shakedown | neutral | You want to make a complaint, or you want to stay healthy? |
| police | a shakedown | respectful | I see two friends having a chat. |
| police | a gift to the neighbourhood | neutral | Buying himself a halo. I've seen it done. |
| police | a gift to the neighbourhood | respectful | There's a fund for police widows too, {boss}. Just saying. |
| police | a bribe | neutral | I know which of my lads take it. I know every one. |
| police | a bribe | respectful | Pleasure, {boss}. Same time next week. |
| police | your men about | neutral | Keep moving, boys. Hands where I can see them. |
| police | your men about | respectful | Evening, lads. Quiet night, thanks to you. |
| police | you open for business | neutral | I'll be looking in on that place. Often. |
| police | you open for business | respectful | Grand opening, is it? I'll not be wanting to see the back. |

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
