# Actions and rackets (v1 of the overhaul, 2026-12-18)

Orders live in a column on the left of the desk, in five folding categories.
Keys: **1-5** open a category, **Z X C V B N** pick an action in it. Pick an
action, then click its target on the map; it stays armed so you can aim it
again. Right-click or Esc puts it away. Every order costs one crew action and
resolves at End of Week.

**Night / Day** switch at the top: Night (quiet) = less heat and softening, only
the target is scared. Day (loud) = more heat, but the softening spreads to the
rest of the block (40%) and the blocks around (15%), and the block grows afraid
of you (fear lowers hostility). Loud violence costs popularity.

| Category | Action | Target | What it does |
|---|---|---|---|
| Muscle | Assault | business | Softens the owner (resistance down). |
| | Trash | business | Softens harder; takings halved 3 weeks. |
| | Torch | business | Destroys it; lot empty 4 weeks, new tenant arrives scared. 85% (95% scouted). |
| | Kill | business | Owner murdered; a relative or employee takes over, terrified. Can fail (scouting helps). |
| | Raid | business | Cash from the till. On your own businesses: some fall in line, ~1 in 3 stop paying. |
| | Attack | rival front | Crew strength vs garrison, then take over or destroy. Taking or destroying a rival's office wipes them out. |
| Intel | Scout | business | Owner, home, family, routine, hidden racket. +25% softening and better odds for 4 weeks. |
| Influence | Donate | block | Church / soup kitchen / orphanage (goodwill), newspaper / radio (popularity, heat down). |
| | Bribe police | block | Grease the precinct (-25 heat once), Look the other way ($40/wk, heat halved there), Dirty cops ($150/wk, heat x0.35 and they guard). Chief: late game, locked. |
| Protect | Defend | block | Strong guard this week vs rival extortion and attacks. |
| | Patrol | route of up to 6 blocks | Lighter guard along it; loud patrols scare the shops. |
| Business | Extort | selection | Owned by the crews thread (per-business, drag area). |
| | Buy business | business | Legal purchase (or rebuild a burnt lot) as your front. Works anywhere; 1.5x price where you don't operate yet. |
| | Open racket | your front | Hidden illegal operation: weekly income + weekly heat. Rivals see it only by scouting. |

Phase two (shown greyed): Kidnap, Heist, Bribe DA / judge.

Every chance and softening amount is multiplied by the crew captain's modifier
(CrewSystem.action_modifier, about 0.8-1.2, plus vehicle bonuses). Attacks use the
crew's strength; losses come out of hired thugs first.

## Rackets (our own list, from real 1920s vice)

| Racket | Kind | Fronts | Weekly | Special |
|---|---|---|---|---|
| Blind pig | Liquor | cafe, deli, restaurant, bar, barbershop | $260 | x1.5 with a liquor supplier |
| Alky cooking | Liquor | residence, convenience store, wholesale | $90 | supplier |
| Bootleg drop | Liquor | wholesale, waste hauling, auto body, contractor | $200 | supplier |
| Supper club | Liquor | nightclub, restaurant | $520 | x1.5 with a liquor supplier |
| Policy wheel | Gambling | convenience store, cafe, deli, barbershop, salon | $180 | +$25 per business paying you on the block |
| Handbook | Gambling | pool hall, bar, barbershop, gym | $240 | |
| Slot machine route | Gambling | vending / wholesale supplier | $60 | +$15 per business paying you, city-wide |
| Taxi-dance hall | Vice | nightclub, gym, pool hall | $300 | |
| Buffet flat | Vice | residence, salon | $150 | |
| Fence | Stolen goods | wholesale, convenience store, tattoo, auto body | $170 | raids pay 20% more |
| Hot car ring | Stolen goods | auto body, car wash | $230 | later: source of vehicles |
| Six-for-five loans | Money and labour | financial services, real estate, holding co, pool hall | $320 | |
| Trade association | Money and labour | contractor, waste hauling, wholesale | $120 | +$40 per business you hold in the same trade |
| Bucket shop | Money and labour | financial services, holding co, property investments | $600 | |

All numbers are first guesses in `scripts/data/action_catalog.gd` and
`scripts/data/racket_defs.gd`. Test: `godot --headless --path . res://tests/test_actions.tscn`.
