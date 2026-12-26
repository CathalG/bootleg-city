# Actions and rackets (v1 of the overhaul, 2026-12-18)

Pick someone and the menu at the top left shows what they can do: a captain's
crew does the work, Francie spends the money. Pick an action, then click its
target on the map. Or pick a building first: the menu then holds only what fits
it, and an action is planned there at once. Right-click or Esc backs out.
Orders resolve when you press Start week.

**Crew work** costs one action from that captain's crew. **Francie's money
moves** (Donate, Bribe police, Buy business, Open racket, Upgrade) cost cash and
no actions, and no crew carries them out (2026-12-24). Each can be planned once a
week per target, so an upgrade can't be stacked at its first price.

**Night / Day** switch at the top: Night (quiet) = less heat and softening, only
the target is scared. Day (loud) = more heat, but the softening spreads to the
rest of the block (40%) and the blocks around (15%), and the block grows afraid
of you (fear lowers hostility). Loud violence costs popularity.

| Category | Action | Target | What it does |
|---|---|---|---|
| Muscle | Intimidate | business | Threats, no fists: small softening, little heat. |
| | Assault | business | Softens the owner (resistance down). |
| | Trash | business | Softens harder; takings halved 3 weeks. |
| | Torch | business | Destroys it; lot empty 4 weeks, new tenant arrives scared. 85% (95% scouted). |
| | Kill | business | Owner murdered; a relative or employee takes over, terrified. Can fail (scouting helps). |
| | Raid | business | Cash from the till. On your own businesses: some fall in line, ~1 in 3 stop paying. |
| | Attack | rival front | Crew strength vs garrison, then take over or destroy. Taking or destroying a rival's office wipes them out. |
| Intel | Scout | business | Owner, home, family, routine, hidden racket. +25% softening and better odds for 4 weeks. |
| Influence | Donate | block | Church / soup kitchen / orphanage (goodwill), newspaper / radio (popularity, heat down). |
| | Bribe police | block | Grease the precinct (-25 heat once; one a week across the city, `GREASE_PER_WEEK`), Look the other way ($40/wk, heat halved there), Dirty cops ($150/wk, heat x0.35 and they guard). Chief: late game, locked. |
| Protect | Fortify | your business | Replaced Defend (2026-12-19). Strong guard on its block this week vs rival extortion and attacks; a front also keeps +2 garrison for good (max 12). |
| | Patrol | route of up to 6 blocks | Lighter guard along it; loud patrols scare the shops. |
| Business | Extort | selection | Owned by the crews thread (per-business, drag area). |
| | Buy business | business | Legal purchase (or rebuild a burnt lot) as your front. Works anywhere; 1.5x price where you don't operate yet. |
| | Open racket | your front | Hidden illegal operation: weekly income + weekly heat. Rivals see it only by scouting. |
| | Upgrade | your front | +25% takings and protection for good, up to 3 times. Price = max($300, 2 weeks' takings) x (upgrades + 1). |

Residences can be targeted like any business. Phase two (shown greyed): Kidnap, Heist, Bribe DA / judge.

Every chance and softening amount is multiplied by the crew captain's modifier
(CrewSystem.action_modifier, about 0.8-1.2, plus vehicle bonuses). Attacks use the
crew's strength; losses come out of hired thugs first.

**Who goes (2026-12-19).** Every crew order is given to one member (`order["gangster_id"]`).
TurnManager picks the best fit for it (average of the order's CrewDefs.CAPTAIN_STATS),
skipping anyone already busy while someone is free; the Orders and Personnel lenses can
send someone else. That gangster adds +-2.5% per point above/below 5 (max +-12%) on top
of the captain, and the result goes on his record (Gangster.history).

## Rackets

**Placeholder names.** Cathal asked (2026-12-18) to use the racket names from
Gangsters: Organized Crime (1998) as temporary labels. They must be replaced with
our own names before any public build, store page or trailer (IP rule). The
earlier original list (blind pig, alky cooking, policy wheel, handbook, slot
route, six-for-five loans, trade association, bucket shop...) is in git history
(commit c9d069c) as a starting point for the final names.

Your starting office can host card games, dice games, a speakeasy or a numbers
racket. A racket can go into a business you're buying the same week.

| Racket (placeholder) | Kind | Fronts | Weekly | Special |
|---|---|---|---|---|
| Speakeasy | Liquor | cafe, deli, restaurant, bar, office | $260 | pours 2 crates, +$75 each |
| Moonshine still | Liquor | residence, convenience store, wholesale, auto body, warehouse, pier warehouse, factory | $100 | makes 4 crates |
| Brewery | Liquor | factory, warehouse | $250 | makes 10 crates |
| Distillery | Liquor | factory | $350 | makes 14 crates |
| Rum running | Liquor | warehouse | $200 | lands 8 crates |
| Import ring | Liquor | pier warehouse | $500 | lands 20 crates; needs a warehouse as well (5 without) |
| Card games | Gambling | cafe, barbershop, convenience store, residence, office | $120 | pours 1 crate, +$55 |
| Dice games | Gambling | pool hall, bar, residence, office | $140 | pours 1 crate, +$55 |
| Gambling den | Gambling | pool hall, barbershop, nightclub | $280 | pours 2 crates, +$60 each |
| Numbers racket | Gambling | convenience store, cafe, deli, barbershop, salon, office | $180 | +$25 per business paying you on the block |
| Prizefight ring | Gambling | gym, pool hall, auto body, wholesale | $240 | pours 1 crate, +$55 |
| Casino | Gambling | nightclub, holding co, property investments | $700 | pours 3 crates, +$80 each |
| Brothel | Vice | salon, nightclub, residence, gym | $300 | pours 1 crate, +$60 |
| Grifters | Vice | tattoo, pool hall, convenience store, car wash | $150 | |
| Counterfeit press | Money | financial services, wholesale, vending supplier | $380 | |
| Loan shark | Money | financial services, real estate, holding co, pool hall | $320 | |
| Insider trading | Money | financial services, real estate, property investments | $600 | |
| Teamsters | Money | contractor, waste hauling, wholesale | $120 | +$40 per business you hold in the same trade |

### Booze

Bootlegging is the centre of the game (Cathal, 2026-12-26); most other rackets stay
simple. `scripts/systems/booze.gd` works the week out from who runs what:

- **Sources** (still, brewery, distillery, rum running, import ring) bring in crates.
- Crates go first to the gang's own places that pour drink, best payer first. Each is
  worth the bonus in the table there. The rest sell to strangers at $25 a crate, so a
  source pays with nothing else.
- A place with no crates of its own still earns its weekly figure. It is buying drink
  at street prices.
- A trashed source brings in half. Lose a source and what it fed goes dry that week.
- A new racket is priced in the menu with its effect on the rest of your chain counted.

All numbers are first guesses in `scripts/data/action_catalog.gd` and
`scripts/data/racket_defs.gd`. Test: `godot --headless --path . res://tests/test_actions.tscn`.
