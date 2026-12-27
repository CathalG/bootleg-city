# Bootleg City: racket and action sounds

There are 76 sounds here: a looping background for each of the 18 rackets, and 58 effects for the orders, police and money. **Start with the 24 marked ★.** They cover torching, breaking glass, fights, gunfire, arrests and the six bootlegging rackets.

**Status:** prompts only. Nothing is generated and no game code plays these yet. Racket loops go in `assets/audio/rackets/`, everything else in `assets/audio/sfx/`. File names use the racket ids from `racket_defs.gd`, so they survive the placeholder racket names being changed. City, shop, weather and music prompts are in [PROMPTS.md](PROMPTS.md). `shop_speakeasy` there is the muffled sound from the street; `racket_speakeasy` here is the room itself. Log each file in `AI-CONTENT-LOG.md` when it lands.

## Use a paid ElevenLabs plan

ElevenLabs says sounds made on its free plan can't be used commercially, and that upgrading later doesn't change that for sounds already made ([ElevenLabs help page](https://elevenlabs.io/docs/help-center/legal/can-i-publish-the-content-i-generate-on-the-platform)). Bootleg City will be sold, so free takes are fine as tests, but anything that ships has to be generated while on a paid plan.

The distant city hum already in the game is logged as a free-plan sound. The traffic, street, rain and thunder takes from the same day don't have a plan recorded. Any made on the free plan need generating again.

## How to generate them

1. Open Sound Effects and paste one prompt at a time. Each prompt works on its own.
2. Set the length shown. Turn Looping on only where the length says loop.
3. Each click makes four takes ([ElevenLabs guide](https://elevenlabs.io/docs/eleven-creative/playground/sound-effects)). Keep every good one, because variety stops gunshots and punches sounding repetitive.
4. Name them with the file name plus a number, such as `gun_pistol_1` and `gun_pistol_2`. MP3 is fine.
5. If a take sounds too modern, add "1920s, vintage, no electronic sounds" to the prompt and try again.

## Racket backgrounds

All of these are 30 seconds with Looping on. They are meant to play quietly when you select a racket.

| Racket | File name | Prompt |
|----|-----|---------------|
| ★ Speakeasy | `racket_speakeasy` | Inside a hidden 1920s speakeasy, close and lively: glasses clinking, low laughter and murmured chatter with no clear words, a cork popping now and then, an upright piano playing softly in the corner |
| ★ Moonshine still | `racket_moonshine_still` | A small copper moonshine still working in a cellar, mash bubbling thickly, a low burner flame hissing, steam escaping, liquor dripping steadily into a glass jar, close and damp |
| ★ Brewery | `racket_brewery` | Inside a secret 1920s brewery, large wooden vats foaming and gurgling, a belt-driven pump thumping slowly, bottles rattling along a bench, a barrel rolling on a stone floor |
| ★ Distillery | `racket_distillery` | Inside a large 1920s distillery, big copper boilers rumbling, steam pipes hissing and knocking, liquid rushing through pipes, a heavy valve creaking, a wide echoing factory room |
| ★ Rum running | `racket_rum_running` | A small wooden motor launch idling at a dark pier at night in the 1920s, low engine burble, water slapping the hull, ropes creaking, wooden crates of bottles being set down quietly |
| ★ Import ring | `racket_import_ring` | A 1920s harbour warehouse at night, a rope winch creaking, heavy crates thudding onto wooden boards, chains clinking, water lapping outside, a far-off ship's horn |
| Card games | `racket_card_games` | A quiet back-room poker game, cards shuffled and dealt onto a felt table, chips stacked and tossed, a chair creaking, a match struck, low male murmurs with no clear words |
| Dice games | `racket_dice_games` | A 1920s back-alley dice game, dice shaken in a hand and rattling against a brick wall, coins dropped on the ground, a small group of men groaning and cheering, no clear words |
| Gambling den | `racket_gambling_den` | A crowded 1920s gambling den behind a locked door, a roulette ball spinning and clicking into place, cards dealt, chips clattering, tense low chatter and a sudden small cheer, no clear words |
| Numbers racket | `racket_numbers_racket` | A 1920s back-room betting office, pencils scratching on paper slips, coins counted into piles, a mechanical adding machine cranking, paper shuffled, an old bell telephone ringing once in another room |
| Prizefight ring | `racket_prizefight_ring` | An underground 1920s bare-knuckle boxing match, men in a tight crowd roaring and stamping on wooden boards, dull body blows, shuffling feet, a brass ring bell struck occasionally |
| Casino | `racket_casino` | An elegant 1920s casino, roulette wheels spinning, stacks of chips clicking, champagne glasses touching, well-dressed crowd murmuring, a small jazz band playing softly in the background, no electronic sounds |
| Brothel | `racket_brothel` | A 1920s parlour late at night, a scratchy gramophone playing a slow waltz, women and men chatting and laughing softly with no clear words, ice in a glass, footsteps on creaking stairs |
| Grifters | `racket_grifters` | A street hustle on a busy 1920s corner, three cards slapped quickly onto a wooden crate, coins jingling, a small crowd murmuring and gasping, shoes shuffling, no clear words |
| Counterfeit press | `racket_counterfeit_press` | A hand-fed 1920s printing press running in a cellar, steady rhythmic clank and thump of metal plates, paper sheets sliding and flapping, gears turning, ink roller squeaking |
| Loan shark | `racket_loan_shark` | A small quiet 1920s office at night, banknotes counted slowly by hand, coins stacked, a wall clock ticking, a pen scratching in a ledger, a wooden chair creaking |
| Insider trading | `racket_insider_trading` | A 1920s stockbroker's private office, a stock ticker machine chattering and spooling paper tape, a typewriter in the next room, a candlestick telephone lifted off its hook, hushed voices with no clear words |
| Teamsters | `racket_teamsters` | A 1920s trucking yard, old truck engines idling roughly, crates loaded onto wooden truck beds, chains and tailgates clanking, men calling out in the distance with no clear words |

## Torch

| When it plays | File name | Length | Prompt |
|-----|------|---|---------------|
| ★ He lights the rag | `torch_rag_light` | 2 s | A match struck and flaring, then an oil-soaked rag catching fire with a soft flutter, very close |
| ★ The bottle hits the building | `torch_bottle_smash` | 2 s | A glass bottle full of fuel thrown and shattering against a brick wall, sharp burst of breaking glass and splashing liquid |
| ★ The fuel catches | `torch_ignite` | 3 s | A deep sudden whoosh as spilled fuel ignites into a large fire, a heavy rush of air and flame |
| ★ While the building burns | `torch_fire_loop` | 30 s, loop | A large building fire burning fiercely, deep roaring flames, wood crackling and popping, no voices, no sirens |
| ★ The explosion | `torch_explosion` | 4 s | A shop building exploding, a deep powerful blast, then bricks, timber and glass raining down onto a street |
| It becomes a burnt-out shell | `torch_collapse` | 5 s | Burning roof timbers cracking, giving way and crashing down inside a brick building, followed by settling rubble and embers |
| Over the ruin for the rest of the week | `torch_embers_loop` | 30 s, loop | The smouldering ruin of a burnt building, quiet embers ticking and popping, faint hiss of smoke, light wind |
| The torch fails | `torch_put_out` | 4 s | Buckets of water thrown over a fire, flames dying in a loud burst of hissing steam, then dripping water |

## Trash

| When it plays | File name | Length | Prompt |
|-----|------|---|---------------|
| ★ Each window breaks outwards | `trash_window_smash` | 3 s | A large shop window smashed with a bat, thick plate glass bursting outwards and showering onto the pavement |
| Wrecking the inside | `trash_furniture` | 3 s | Wooden shelves and a table smashed with a baseball bat, timber splintering, tins and crockery crashing to the floor |
| They walk away over the debris | `trash_glass_crunch` | 2 s | Leather shoes walking slowly over broken glass on a stone pavement, crunching |

## Assault

| When it plays | File name | Length | Prompt |
|-----|------|---|---------------|
| ★ Each blow | `assault_punch` | 1 s | A single hard punch landing on a body through a heavy wool coat, dull weighty thud, realistic |
| ★ Several men on one | `assault_beating` | 4 s | A rough fist fight, several heavy punches and scuffling shoes, a man grunting and gasping, no words |
| ★ The victim goes down | `assault_body_fall` | 2 s | A man falling heavily onto a wooden floor, knocking over a chair as he drops |
| Afterwards | `assault_groan` | 2 s | A hurt man groaning and breathing heavily, low and winded, no words |

## Intimidate and extort

| When it plays | File name | Length | Prompt |
|-----|------|---|---------------|
| The gang paces outside the shop | `intimidate_pacing_loop` | 15 s, loop | Several men in hard leather shoes pacing slowly back and forth on a stone pavement at night, unhurried and menacing, no voices |
| They walk in | `intimidate_door_kick` | 2 s | A shop door shoved open violently, hitting the wall, its small brass bell jangling wildly |
| The threat | `intimidate_bat_slap` | 3 s | A wooden baseball bat slapped slowly and repeatedly into an open palm, close, in a quiet room |
| A line of dialogue hits home | `intimidate_fist_table` | 1 s | A fist slammed hard onto a wooden shop counter, small objects rattling |
| ★ The owner pays | `extort_cash_handover` | 3 s | An old brass cash register ringing open, coins scooped out and banknotes quickly counted into a hand |
| The owner refuses | `extort_refused` | 2 s | A heavy wooden shop door slammed shut and its iron bolt shot firmly across |

## Gunfire: kill, raid and attack

| When it plays | File name | Length | Prompt |
|-----|------|---|---------------|
| ★ One pistol shot | `gun_pistol` | 2 s | A single 1920s revolver shot fired outdoors in a city street, sharp loud crack with a short echo off brick buildings |
| ★ Machine gun burst | `gun_tommy_burst` | 3 s | A Thompson submachine gun firing one short fast burst in a city street, hard rapid shots echoing off brick buildings, shell casings tinkling on the ground |
| ★ The owner fires back | `gun_shotgun` | 2 s | A single double-barrelled shotgun blast fired inside a small shop, deep and deafening, short room echo |
| The owner is armed | `gun_shotgun_cock` | 1 s | A double-barrelled shotgun snapped closed and both hammers cocked, crisp metal clicks, very close |
| A quiet night killing | `gun_muffled` | 2 s | One gunshot heard from the street, muffled behind the walls of a closed building at night, then silence |
| ★ Two gangs fight | `gun_shootout` | 8 s | A 1920s street gunfight, pistols and a Thompson submachine gun trading fire from both sides of a street, windows breaking, echoing off tall brick buildings, no voices |
| Shots that miss | `gun_ricochet` | 1 s | A bullet striking brick and ricocheting away with a short whining zing |
| A front is shot up | `gun_wood_hits` | 2 s | A row of bullets punching through a wooden shop front, splintering boards and cracking glass |
| Any loud daytime violence | `crowd_scream` | 4 s | A small crowd on a city street screaming in panic and running away, hurried footsteps on pavement, no clear words |
| The gang drives off | `car_getaway` | 5 s | A 1920s car engine revving hard and racing away down a cobbled street, tyres skidding, car doors slamming |

## Raid and take over

| When it plays | File name | Length | Prompt |
|-----|------|---|---------------|
| Robbing the till | `raid_till_smash` | 3 s | A brass cash register smashed open with a crowbar, coins spilling across a wooden counter and floor |
| Running with the cash | `raid_sack_run` | 4 s | A man running along a pavement in leather shoes carrying a sack of coins, coins jingling with each stride, breathing hard |
| The till is empty | `raid_empty_till` | 2 s | An old cash register drawer sliding open with a ding, one small coin rattling around inside, otherwise empty |
| Taken by force | `takeover_sign` | 3 s | A wooden shop sign pried off a wall and crashing to the pavement, then a new one hammered up with a few firm strikes |
| The owner signs it over | `takeover_signature` | 3 s | A fountain pen scratching a slow nervous signature on paper, then a rubber stamp thumped down on a desk |

## Police and arrests

| When it plays | File name | Length | Prompt |
|-----|------|---|---------------|
| ★ Police spot trouble; an arrest starts | `police_whistle` | 2 s | A 1920s metal police whistle blown in two long shrill urgent blasts on a city street, slight echo |
| Chase on foot | `police_running` | 4 s | Several policemen in heavy boots running along a cobbled street, keys and belts jangling, coming closer |
| ★ The arrest | `police_handcuffs` | 2 s | Heavy old steel handcuffs ratcheting closed around wrists, two sharp metallic clicks, close |
| ★ The police car arrives | `police_bell_car` | 5 s | A 1920s police car racing up with a hand-rung mechanical brass bell clanging fast, vintage engine, brakes squealing to a stop, no siren |
| The prisoner is taken away | `police_wagon_door` | 3 s | The heavy metal rear doors of an old police wagon slammed shut and latched, then the vintage engine pulling away |
| Police raid a racket | `police_door_raid` | 3 s | A locked wooden door smashed in by axes, boards splintering and bursting open, heavy boots rushing inside |
| In jail | `police_cell_door` | 3 s | A heavy iron jail cell door sliding shut with a loud clang, a key turning in the lock, echoing stone corridor |

## Scout, fortify and patrol

| When it plays | File name | Length | Prompt |
|-----|------|---|---------------|
| Scout | `scout_newspaper` | 3 s | A newspaper unfolded and slowly turned on a street corner, a match struck, a quiet drag on a cigarette |
| Scout learns something | `scout_camera` | 1 s | The mechanical shutter of a 1920s box camera clicking once, followed by the film being wound |
| Fortify | `fortify_build` | 5 s | Heavy sandbags thrown down and stacked, planks nailed quickly across a window with a hammer |
| Guards posted | `fortify_rifle` | 2 s | A bolt-action rifle loaded and its bolt pushed home, solid metal clicks, close |
| Patrol | `patrol_steps_loop` | 15 s, loop | Three men in hard leather shoes walking steadily together along a stone pavement at an even pace, coats rustling, no voices |

## Money and business

| When it plays | File name | Length | Prompt |
|-----|------|---|---------------|
| Bribe police | `money_bribe` | 2 s | A thick paper envelope of banknotes slid across a wooden desk, then a drawer quietly opened and closed |
| Donate | `money_donate` | 3 s | A handful of coins dropped into a metal collection box, a church bell tolling once far away |
| Buy business | `business_buy` | 3 s | A paper contract stamped, a ring of keys handed over, a shop door unlocked and its little bell ringing |
| ★ Open racket | `racket_open` | 3 s | A secret knock on a heavy wooden door, a small metal peephole sliding open, then bolts drawn back and the door creaking open |
| Upgrade | `racket_upgrade` | 4 s | Quick carpentry in a back room, sawing, a few hammer strikes, then a champagne cork popping |
| A neglected racket's warning | `racket_neglect` | 3 s | An empty back room, a lone glass rolling across a table, one slow creak of a door, quiet and deserted |

## Phase two, not needed yet

| When it plays | File name | Length | Prompt |
|-----|------|---|---------------|
| Kidnap | `kidnap_snatch` | 4 s | A brief struggle on a street, a man's muffled cry, a car door slammed and a 1920s car speeding off |
| Heist: cracking the safe | `heist_safe_dial` | 4 s | The dial of an old steel safe turned slowly, soft precise clicks, then a heavy clunk as the lock releases |
| Heist: blowing the safe | `heist_safe_blow` | 4 s | A small dynamite charge blowing a steel safe door open, a sharp contained blast, metal door clanging to the floor, debris settling |
| Bribe a judge | `court_gavel` | 2 s | A wooden judge's gavel struck twice in a large echoing courtroom |
