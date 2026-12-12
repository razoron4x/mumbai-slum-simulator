# Gameplay handoff ("Mumbai Slum to Billionaire")

Rojo project in Luau. `src/shared` -> ReplicatedStorage.Shared, `src/server` -> ServerScriptService.Server, `src/client` -> StarterPlayerScripts.Client. Nothing here has been run in Studio by the gameplay thread. The only check is a syntax parse (see Tooling).

## Branch workflow
- Gameplay pushes only to `claude/project-thread-ebhysf` (PR 1 -> main). Pull/merge before pushing; never force-push.
- The visuals thread works on `claude/project-thread-wrwa0v` (PR 2 -> PR 1 branch). Gameplay merges `origin/claude/project-thread-wrwa0v` when it is ahead (clean fast-forward so far).
- Commit trailers: `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>` and the Claude-Session link.
- `gh api` REST only, and only for this repo.

## Tooling
- No Luau analyzer. `cargo install stylua --features luau --root /tmp/styluabin`, then `stylua --check <file>`. Only "error parsing" matters (formatting diffs are noise; `Avatars.luau` false-positives on an `error(` call). Catches syntax only, not runtime or nil errors.
- Never run a regex `sed` with empty-matchable patterns on source (it once corrupted five files).

## Module map (server)
- Main.server: wires everything; player join/leave. Init order matters (Pollution, Abilities, Pois are late).
- State: single place to change rupees/items/XP and push `StateUpdate`. Has `damageTaken` (Defense), `multiplier` (rebirth income).
- Data: DataStore load/save with pcall and profile defaults + sanitize. Safe in Studio without API access.
- Config (shared): every tuning number, items, styles, wardrobe, pools, abilities.
- Remotes (shared): remotes made from a `NAMES` list (server creates, client waits).
- Combat: snatch, chappal/puri/butter throws, `strike` (the one damage path), `nearestTarget`, weapon multiplier, stun, buffs, death drops, `setSprint`, `setMeditating`.
- Styles: special fighting styles (spin, dash, vfx fireball/dragon, guardian, gas missiles). Abilities: one equipped special on key 1.
- Spinners: 5 spin machines (arms, guru, weapons, fashion, ability) plus curry dealers, banners, strip payload.
- Loot: garbage bags, Pappu trader, `Loot.roll`, `Loot.karmaMult`. Pollution: AQI tiers, poison drain, rarer loot in bad air.
- Story: mentor + inspector steps and side missions. Meta: dailies, streak, skill points, rebirth, shutter.
- Arena: 1v1 duels (loot, rupees, arena XP). Crew: hireable followers. Jobs: petrol pump cashier, McDhaba, billboards. Market: player listings with escrow and 5% tax. Trade: direct offers.
- Safe: safe zones. Sprint: stamina. Meditate: P toggle. Pois: minimap points. Corners, Crowds, Police, Economy, Temples, Shops, Districts, Life, Plots, Creator, Extras, Autos (disabled by `Config.AUTOS_ENABLED=false`): world gameplay.
- Visuals-thread owned: AssetLib, Avatars, Catalog, Gully, Landmarks, Litter, Looks, Map, Neighborhood, Scenery, Shacks, Textures, Visuals, WorldPass, Util (shared helpers).

## Module map (client)
- Main.client: remote hookups, input keys (F G Q T 1 P V), loads Panels/Minimap/Vitals/Sprint each in its own pcall.
- UI: HUD, action bar (`UI.addAction`), toasts, sounds (`UI.sfxVolume`, Sound button), confetti.
- Panels: Vault/Skills, spin panel + card-strip reel, clothes shop, market, creator, dialog, story pointer, AQI, XP bar. Only one big panel is open at once.
- Minimap: small map, expanded map, waypoint beacon, story star. Vitals: bottom-centre HP bar, pollution tint, safe-zone tag. Sprint: stamina bar and run pose. Sway: tower sway.

## Key data
- Profile (`Data.profiles[player]`): rupees, items, vault, tier, level, xp, points, stats `{str,hp,def,ability,luck,med}` (`luck` is shown as Karma; key kept for old saves), styles, style, wardrobe, outfit, abilities, ability, crew, arenaWins, arenaXp, storyStep, storyProg, side, luckUntil (temple blessing), gloveRolls, freeSpinAt, rebirths, daily.
- Remotes (names in `Remotes.luau`): server->client StateUpdate, Notify, SpinResult, OpenPanel, Zone, MapData, MarketData, Stamina, Safe, Meditating, Pointer, Dialog, Objective; client->server Spin, UseAbility, EquipAbility, MarketList/Buy/Cancel/Open, Sprint, Meditate, SpendPoint, EquipStyle, and more. `HireCrew` is unused.
- Spin strip payload: `SpinResult(kind, label, emoji, symbols, panelData, strip, stripAt)`; strip cards `{emoji,label,pct,rare}`, winner at index 29.
- Tags read from the world: `AQIHazardous`, `AQIDangerous`, `SafeZone`, `ArenaEntry`, `ArenaRing`, `ArenaExit`, `SpinSpot` (+ string attribute `SpinKind`), `CornerBeggar`, `CornerThug`, `CornerCop`.
- Config knobs: `WeaponMult`, `RUPEE_SPIN`, `POISON_SECS`, `CREW_COST/CREW_MAX`, `STAT_NAMES/STAT_ORDER/STAT_BLURB`, `ARENA_REWARD`, `TEMPLE_RARE_BOOST`, `AUTOS_ENABLED`, pools (`ArmsPool`, `GuruPool`, `WeaponPool`, `FashionPool`, `AbilityPool`).
- Safe fallback: 70-stud radius around spawn when nothing is tagged `SafeZone`.

## Known gaps and untested risks
- Everything is untested at runtime. Expect nil/ordering bugs on first Studio run (init order, require cycles: Loot -> Pollution -> Districts is broken with a lazy require).
- Placement is guessed: crew recruiter (200,0,-72), petrol pump (-90,0,105), McDhaba (95,0,100), billboards, Trade Bazaar (-24,0,-46), default spin machine spots. The visuals thread may need to move them (spin machines accept `SpinSpot` tags).
- Story steps were reordered; old saves with a stored `storyStep` can land on the wrong step.
- Market escrow items are lost if a seller leaves after their profile is already saved.
- Meditation robe is welded parts over the outfit, not a true clothing swap. Sprint arm/lean pose writes Motor6D transforms and may fight the default animator.
- Duels can still kill if a single hit exceeds the remaining margin (duel ends at 25 HP, checked every 0.2s).
- Not built from the research doc: raid boss, festivals, cricket, dabbawala race, pets, weather, clans, photo mode, season pass.
- Potholes, ladders, balconies, antennas, etc. are visuals-thread tasks, not gameplay.

## Aaron's content rules (keep them)
- Funny and trendy above all, kid-friendly, clippable. Humor targets hustle and chaos, never Indians or poverty.
- No deity mockery and no deities or renamed deities as loot or events. Temples are respectful.
- No slurs and no accent jokes (no "saar"); beggar lines are polite.
- No defecation: nothing public, no NPCs pooping. Cow dung patties and the generic Mr. Poopsie mascot are fine.
- No "smelly" or filth stereotypes, no deodorant shop, no "India is dirty" framing, no trash-as-India jokes.
- No real brands (fictional "McDhaba", no beef). Avoid "slum" in in-game wording.
- Spins use in-game tickets or rupees only. Never sell random items for Robux, and show odds.
- Licensed assets only; prefer built-in materials and procedural parts.
