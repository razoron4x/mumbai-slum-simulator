# Live systems: setup and demo guide

Pets, shop, season pass, daily wheel, codes, gangs, trading, bounties, leaderboards, throw rupees. Code lives in
`src/server/Live*.luau`, `Pets`, `Shop`, `Season`, `Social`, `Gangs`, `Trading` and `src/client/Live*.luau`, `PetRig`, `Tags`.
Every Roblox id is `0` in `src/shared/LiveConfig.luau` until created. With id `0`: Studio grants the item straight away
(for testing), the live game shows "coming soon".

## What Aaron must create on Roblox (Creator Hub, Razoronblox account)

Paste each id into `LiveConfig.luau` (`Passes` and `Products`). Suggested prices are in the file.

**Game passes (6)**: 2x Rupees (399), Mumbai Season 1 Pass (499), 6 Pet Slots (299), Extra Lucky Spin (199),
Auto-Collect (299), VIP Chai Cart (249).

**Developer products (16)**: Rupee Pile 49, Rupee Sack 149, Rupee Vault 499, 5 Pet Spins 79, 25 Pet Spins 299,
Instant Revive 19, Aura Boost 39, Luck Potion 59, Starter Pack 99, Diwali Dhamaka Bundle 199, Collect 2x 25,
Gift 3 Pet Spins 99, Skip 1 Season Tier 49, Cosmetic small 49, Cosmetic medium 99, Cosmetic big 199.

Also: enable Studio API access / publish for DataStores (saves, gangs, leaderboards use `OrderedDataStore`).

## Demo commands (Studio or game owner, type in chat)
`/demo pets [rarity|petId|show]`, `/demo petspin`, `/demo season`, `/demo shop`, `/demo daily [day 1-7]`,
`/demo trade` (mock trade screen with a fake partner), `/demo gang`, `/demo phone`, `/demo offline`, `/demo starter`,
`/demo throw`. Helpers: `/pet <petId>`, `/spins <n>`, `/season <xp>`.

## Notes
- Pets are built from parts on the client (`PetRig.luau`); art icons can be added later as `icon_pet_<id>.png`
  (`Assets.icon("pet:<id>")` is picked up automatically).
- Pet perks hook into `State.multiplier` (rupees), `State.addXp`, `Loot.karmaMult` (luck), `Combat` speed and damage.
- Throwing rupees at a player fighter gives them an Audience damage boost (+4% per stack, up to 10).
- Cult/deity-free, no accent jokes; poop emoji pets are Aaron's signature gag.
