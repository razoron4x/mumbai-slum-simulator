# Mumbai Slum to Billionaire (Roblox)

A funny, clippable Mumbai street-economy game. Start with a chai cart and ₹50, scavenge rare goods, sell to Pappu the Trader, defend your stash from thieves, and glow up from **Chai Cart Kid** to **Market Mogul**.

Everything is Luau code synced into Roblox Studio with [Rojo](https://rojo.space). The whole map, NPCs and UI are built from code, so there is nothing to build by hand in Studio.

## Setup (step by step, first time)

1. **Install Roblox Studio** from roblox.com/create and sign in.
2. **Install Rojo (two parts):**
   - The **Rojo plugin for Studio**: in Studio open the *Toolbox*, search "Rojo" (publisher: Rojo / "rojo-rbx"), and install it. (Or follow https://rojo.space/docs/v7/getting-started/installation/.)
   - The **Rojo program** (easiest: the **Rojo extension for VS Code**, which installs it for you). Or install the CLI with Rokit/Aftman per the Rojo docs.
3. **Get this code on your computer:** clone/download this repo (`git clone https://github.com/razoron4x/mumbai-slum-simulator`) and open the folder in VS Code.
4. **Make a place in Studio:** New → *Baseplate* template. (The game deletes the template's Baseplate automatically.)
5. **Turn on saving in Studio:** Home → *Game Settings* → *Security* → enable **Studio Access to API Services**. (You may need to publish the place once: File → Publish to Roblox. Without this the game still plays, it just won't save.)
6. **Start the Rojo server:** in VS Code click the Rojo icon → *Start*, or run `rojo serve` in the repo folder.
7. **Connect:** in Studio go to the *Plugins* tab → **Rojo** → **Connect**.
8. **Play:** press **Play** (F5). You spawn at your own chai cart.

Edits you make in the repo show up in Studio live while Rojo is connected.

## How to play

| Do this | How |
|---|---|
| Serve a customer | Walk up, hold/press **E** on the customer. 10% chance of a 3x tip. |
| Open garbage bags (loot) | Run north through the rickshaw gate. Press **E** on a bag. 10s cooldown. First bag is guaranteed Uncommon+. |
| Sell loot | **E** on Pappu the Trader (haggle roll, sometimes a huge win), or the *Sell* button in 🎒 Stash while near him. |
| Upgrade | **E** on the green board at your cart: Cart → Stall (₹500) → Shop (₹5,000). |
| Defend | Buy a padlock (₹200, thieves need 3 tries) and hire the **Guard Cow** (₹400, blocks 70% of snatches). |
| Snatch | Press **E** on another player's STASH. Locks and cows get in the way. You get marked **CHOR!** for 10s. |
| Chappal | **F**: throw a slipper at the mouse. Stuns, flings, and makes targets drop an item (not near their own cart). Hit your thief to get your item back. |
| Pani puri blaster | Epic item. **G** fires spicy pani puri: burn, funny reaction, never lethal. |
| Eat | 🎒 Stash → *Eat*. **Butter Chicken = 3x speed for 12s** (and a server-wide shout). |
| Trade | 🤝 Trade: pick a player, type a price, press *Offer* on an item. 5% bazaar tax. |
| Nokia 3310 / Golden Rickshaw | Legendary. Earn rupees per minute, **even offline** (up to 12h). |

World extras: wandering cows (and a rare **Golden Cow** that gives a Rare+ item), the **Goods River** (fish out floating sacks and crates; every 4th catch is Rare+), the **Kabadi Scrapyard** (every 5th dig is Rare+), **Mr. Poopsie** (a silly poop-emoji mascot who coughs up items when squeezed), whoopee cushions, and a timed boss: **River Raja**, a four-armed fish-man with a trident, rises from the Goods River (countdown announced), roams for 5 minutes, splashes players with his trident, and drops a Golden Pearl that everyone fights over. Hit him with chappals (F) and puri (G) to defeat him early. First one arrives about 3 minutes after the server starts (`Config.EVENT_*`).

Look (see TEXTURES.md for upgrading to CC0 PBR textures; in Studio also set Lighting Technology = Future and Workspace StreamingEnabled = true): enterable shacks and apartment blocks, DIY stick-and-scrap shanties (some super cramped), a leaning run-down mega tower with a client-side sway, a river that wraps around home, lanes lined with stalls, ~300 shacks and chawl apartment blocks with alleys to hide in, heavy smog with chimney and cooking smoke (visual only), thousands of bits of litter, a winding murky Goods River full of floating goods and debris, and 150+ junk piles in 8 varieties (about a third are diggable, the rest are scenery). NPCs are real animated R15 characters colored procedurally; everything is built from Roblox's built-in materials, so no outside assets or Toolbox models are used.

People: ~130 animated R15 NPCs with dozens of mix-and-match looks (builds from thin to very heavy, turbans, beards, dreads, saris, dhotis, vests, kurtas; everyone is always covered). Roles: vendors, shopkeepers in 6 real shops (including scammy Lucky Dabba mystery boxes), haggling shoppers, neighbors asking for coins, pickpockets, shakedown thugs in gangs (pay with E, or scare them with a chappal), and quiet sadhus as respectful background. NPC chat bubbles are rare (max 2 at once) and only show when you're close. Far-away NPCs stop animating to keep things fast.

Street life: a dense neighborhood of shacks and alleys (good for hiding during chases), hazy warm air, a murky Goods River, and ~20 **junk piles** you can dig for rupees or loot (rare jackpots possible; each pile needs 20s to refill). Foot traffic wanders the streets, **food vendors** sell snacks (butter chicken truck has limited stock), neighbors who ask for ₹10 give you a **90s luck buff** (better loot rolls) when you help, and **pickpockets** lift some of your rupees. Hit them with a chappal (F) to send the money back.

## Progression update (levels, fights, dealers, police)

| Do this | How |
|---|---|
| Level up | XP from serving, selling, digging, upgrading, scrap sales and knocking out thugs. Level-ups pay rupees and show a banner. |
| Death drops / Vault | Dying drops carried items for 40s (rupees stay safe). Store items in the **🏠 Vault** (key **V**) near your home: 100% safe. |
| Melee | **Q** or Strike button. Styles in the Skills tab: Street Brawl, Kalaripayattu, Gatka (from the Guru's spin). |
| Butter Chicken Launcher | **T**. Needs the launcher (Arms Dealer spin) and a Butter Chicken per shot. |
| Dealers | Arms Dealer and Guru cost 🎟️ Bazaar Tickets (found in bags, never sold for Robux). Curry Walla (rupees, limited stock). Odds always shown. |
| Curries | Buffs with a small chance of **Tummy Trouble** (slow, comic puffs, never lethal). Day-Old Curry always does it. Mystery Curry: super, mild, or tummy. |
| Rag-pickers | Sell scrap (metal, bottles, cardboard, paper, wire) for x1.5. |
| Gangs | Thugs now have HP; beat them (F, G, Q, T) for rupees, XP and better loot. They get back up after a minute. |
| Character creator / Tailor | First join: pick preset name and look. Fashion Tailor sells clothes. |
| Autos and potholes (off, `Config.AUTOS_ENABLED`) | Auto-rickshaws zip along the lanes and bump you (slapstick stun, no damage). |
| Police | Portly patrol cops with batons. They shake you down for a "tea fee" (pay with E or get a fake charge fine). Bribe a cop for a 90s blind eye. Stealing/assault gets reported by bystanders; running from a cop radios a 60s swarm. Caught = fine + 12s in the Chai Cell. Home is safe. |

## Districts and hazards

- **The Gully** (south-west, past Kabadi Road): a slum maze of long narrow alleys with dead ends, overhanging floors, doors popping out (many swung open), laundry lines and dead-end stash crates (Uncommon+ loot). Gangs and cops patrol it.
- **Call Center Row** (north-east, level `Config.CALLCENTER_LEVEL`, default 8): ~35 tall, wobbly, broken-down towers (they sway on the client), some with enterable lobbies, with office stash crates (Rare+ loot), many gangs and cops.
- **Electric hazards:** sparking transformers with tangled wires zap you (`Config.ZAP_DAMAGE`, never lethal) with knockback, a short stun and a funny announcement.
- Crowds are ~3x bigger (210 walkers, far ones idle) and NPC movement is stepped at ~20Hz to keep the server cheap. Buildings are packed tighter.

## Gameplay round: story, styles, temples, economy

- **Story mode:** a pointer + "❗" mentor (Dhoom Dada) walks you through Chapter 1 (scavenge, sell, bins, food, spin, fight, dung, temple), then Inspector Meena's undercover Chapter 2 in Call Center Row. Each step pays XP and rupees (`src/server/Story.luau`). After the story he hands out repeatable side missions. No level gate on districts.
- **Economy jobs:** search street bins for food, sell it to the Chaat Wala (x3). Cows drop dung patties; sell them to the Dung-Cake Wala. Rag-pickers buy scrap (x1.5). Rare finds: Rusty Knife (auto melee boost), Smartphone (passive income), Golden Boxing Glove.
- **Fighting:** Q auto-aims at the nearest enemy, 3-hit combos with a hard finisher, real damage to players (PvP on), thugs and the boss. Styles: Brawl, Kalari, Gatka, Pehlwani, Mallakhamb, Kabaddi, plus rare **VFX Editor** (edited fireballs, every 3rd cast an edited dragon), **Guardian Spirit** (DHISHOOM flurry) and **Gas Attack** (homing fart missiles, never lethal).
- **Martial-Arts Master:** roll styles for a ticket, ₹400, a Rare+ trade good, or a Golden Boxing Glove (3 free rolls with 6x rare odds). Temple blessings boost rare odds x2.5 for 5 minutes.
- **Temples:** small temples and a grand one, priests grant blessings, standing in the courtyard earns offerings.
- **World life:** AQI meter (information only), residents inside homes who object when you walk in, citizens tossing litter into the river, polite beggars.
- **Retention:** stat points per level (Strength/Health/Hustle/Luck), Rebirth (permanent income multiplier), daily quests + login streak, 60s stall shutter, free Arms Dealer spin every 10 minutes.

## Project layout

```
default.project.json     Rojo project file
src/shared/Config.luau   ALL tuning: items, rarities, tiers, prices, timers, jokes, sounds
src/shared/Remotes.luau  RemoteEvents
src/server/              Main (entry), Data (saving), State, Map, Plots, Loot, Combat, Trade, Tutorial, Extras, Neighborhood, Crowds, Util
src/client/              Main.client (input/remotes), UI (all screens built in code)
```

Want to change a price, rarity odds, or add an item? Edit `src/shared/Config.luau`.

## Notes

- **Sounds** use built-in Roblox sounds as placeholders (`Config.Sounds`). Swap in Creator Store IDs (`rbxassetid://...`) for a dhol beat, coin shower, cow moo, whoopee sound.
- **Moderation:** in-game text never says "slum"; humor targets the hustle and chaos, never people or poverty. Weapons are slippers, spicy snacks and cushions. Re-check Roblox Community Standards before publishing. If the title gets flagged, "Mumbai Hustle to Billionaire" is the fallback.
- **Not yet in this version:** teams, call center, monetization (passes/products), other zones, bounty board, alarm bell, rideable cow.
- This code was written without running Studio, so expect a few small bugs on first play. Send the Output window errors (View → Output) and they'll get fixed quickly.

## Systems round (latest)
- **Spin machines:** arms, guru (fighting styles), weapons, fashion (spin-only outfits), special abilities. Banners show the odds; the panel plays a card-strip reel.
- **Special abilities:** one equipped at a time, key `1` or the ⚡ button (`Abilities.luau`).
- **Pollution + health bar:** `AQIHazardous` / `AQIDangerous` tags (or the built-in districts) drain health slowly over minutes; hazardous zones give rarer loot.
- **Minimap:** click it to expand, tap a place or anywhere to set a waypoint.
- **Crew recruiter, petrol-pump cashier job, McDhaba, billboards, Trade Bazaar player market, river current push, cow dung reactions.**

## Karma, skills, arena
- **Karma** (stat key `luck`, saved data unchanged) plus the temple blessing raise rarity for every loot roll and spin (`Loot.karmaMult`).
- **Skill points** (3 per level): Power, Health, Defense, Ability, Karma. Defense cuts damage taken; Ability cuts special cooldown.
- **Arena** (`Arena.luau`): tag parts `ArenaEntry`, `ArenaRing`, optional `ArenaExit`. Two queued players duel; winner loots up to 2 items and gets rupees and arena XP. A simple fallback ring is built if nothing is tagged.
- **Spin machines**: tag a part `SpinSpot` with attribute `SpinKind` (arms, guru, weapons, fashion, ability) to place a machine at the central Spin Bazaar.

## Meditation, sprint, safe zone
- **Meditation (P / 🧘 button):** lotus pose, light levitation, saffron robe, slow healing, no moving or fighting. Damage or pressing P again ends it. The Meditation skill point (Skills tab) speeds up healing.
- **Sprint:** hold Shift (or the Sprint button). Stamina bar under the health bar; drains faster in polluted air.
- **Safe zone:** tag parts `SafeZone`. Without tags, 70 studs around spawn is safe. No PvP, stealing, shakedowns or ambushes inside.
