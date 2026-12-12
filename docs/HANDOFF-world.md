# World and looks handoff (PR 2, branch `claude/project-thread-wrwa0v`)

The world thread owned the world and how it looks. The build thread owns gameplay, systems, UI and fighting logic on PR 1's branch (`claude/project-thread-ebhysf`). PR 2 sits on top of PR 1. Nothing from the last rounds has been run in Studio; it was only syntax-checked (`luau-analyze FILE | grep -c SyntaxError`, 0 is OK).

## Module map (src/server unless noted)
- **Build order**: `Main.server` runs Map, Plots, Landmarks, Gully, Neighborhood, Crowds, and so on. `WorldPass.init` then runs the finishing steps in order: dull, smoke, shadows, poles, riverLook, river, litter, cables, riverLife, streetlife, aqi, then waits 75 s and runs `Perf.optimize`.
- **Map**: ground, plaza (radius 60), spawn, the Giant Vada Pav statue, the rickshaw gate, the welcome banner, and the `SpawnSafeZone` part.
- **Landmarks**: Grand Mandir and akhada, Spin Bazaar, two factories (Raju Chemical Works, Shetty Dyeing Mills), main dirt paths with plank bridges, small temples and statues. `Landmarks.place(half, rmin, rmax, fallback)` finds clear ground and reserves it. The spawn haveli was removed.
- **Districts**: maze (x -330..-110, z 138..288) and Call Center Row (x 150..338, z -330..-70). `Districts.zones` holds walkable rects for NPCs. `Districts.zapper` makes the electrical hazard boxes (only 2 in 5 are built).
- **Megablock** ("The Stack"): the Call Center Row rebuild, with a 16-stud grid of 12x12 buildings of 2 to 6 storeys, bridges, ramps, ladders, loot and upstairs NPCs. It is called through pcall from `Districts.buildCallCenter` and falls back to the old towers.
- **Gully**: 3 gullies. The first sets `Gully.footprint` and `Gully.zone`.
- **Neighborhood**: roads, lane dressing, block grid, building footprints (`addRect` / `inRect`).
- **Shacks**: shack kinds (plywood, brick, house, stilt, tall, container, tent), residents, interiors and ledge NPCs.
- **RiverLife**: carved river, current, a few static foam patches, sewage streams, bathers and swimmers.
- **Extras**: river geometry (`RIVER_W` 34, `RIVER_DROP` 3.2, `bankY(d)`, `riverDist`, `riverPath`), the scrapyard and the boss.
- **Streetlife**: pit potholes, grass, mopeds, bus stops, billboards, fires, homeless people, dancers, a film shoot, a school, cell towers.
- **Aqi**: air zones.
- **Ads**: fictional posters and billboards, plus `Ads.text`.
- **Props, Scenery, AssetLib, Avatars, Catalog, Visuals, Textures**: looks and assets (see below).
- **Util**: `person`, `billboard`, `ladder`, `setActivity`, `cleanLabel`, `tweenModel`.
- **Perf**: device tiers and a world clean-up pass.
- **Client**:
  - `Anim`: poses for tagged NPCs.
  - `River`: the current.
  - `Quality`: reports the device tier.
  - `Sway`.
  - `Minimap`: moved to `fromOffset(10, 160)`.

## World layout (studs)
- Plaza at the origin (r 60). Spawn is at (0, 0.5, 8). Plot ring radius 50.
- Bazaar Lane runs north (negative z). Chor Bazaar Lane is at z -242..-228, Spice Lane at x -81..-69, Dabba Lane at z -36..-24 and Kabadi Road at z 118..130. These are listed in `Neighborhood.roads`.
- Scrapyard at (55, -175). Run-down tower at (175, 150).
- The river is a carved trench (water top y -3.0, 3 studs wider than `RIVER_W`). Steps are 1.2 high so players can climb out. The old `Ground` is destroyed only after the `GroundTiles` exist.
- Ground top is y 0. Road asphalt tops out at 0.3.
- Air tiers: Call Center Row and the factories are tier 3, the maze, slum cores and the south are tier 2, and the plaza and bazaar lane are tier 1.

## Tags and attributes we expose
- `SafeZone` (tag and attribute) on `SpawnSafeZone`.
- `ArenaRing`, `ArenaEntry` and optional `ArenaExit` on the temple akhada.
- `SpinSpot` with a `SpinKind` attribute (arms, guru, weapons, fashion, ability, market).
- `CornerBeggar`, `CornerThug`, `CornerCop` with a `Facing` attribute.
- `AqiZone` plus `AQIHazardous` / `AQIDangerous`. `Aqi.at(pos)` returns the tier, and zones carry Tier, Level, AQI, LootBonus and ThugBonus.
- `ActNpc` with an `Activity` attribute: scrub, wash, bathe, dance, warm, stir, sweep, throw, laundry, wave, chai, smoke, kite, chat, meditate. The client `Anim` drives the joints. `throw` reads the `ThrowT` attribute (server time). `Phase` offsets the animation.
- `RiverDir` is a character attribute, set while a player is in the river, and read by the client `River`.
- `Wobble` for sway. `Util.npcs` is the NPC registry. Character attribute `Meditating` belongs to the build thread's meditation.

## Assets and props
- Hand-inserted props live in `ServerStorage.Props` as models named by key (dumpster, ...). `AssetLib` loads Creator Store models by ID through `InsertService:LoadAsset`, which strips scripts, sounds and seats and caches the result. IDs are in `Catalog.Props`. NPC hair, clothes and saris are in `Catalog` and `Avatars`. If any load fails, the code falls back to procedural parts.
- Place names go on real sign boards, as SurfaceGuis. Other `Util.billboard` labels are small, short range and never always-on-top, and emoji are stripped. See `VISUALS.md` for lighting and texture notes.

## Performance system
- `src/client/Quality.luau` reports tier 1 to 3 (graphics level, touch-only device, frame rate), rechecked every 15 s. `Perf.minTier()` takes the weakest player.
- Crowd walkers stop moving beyond 85, 133 or 170 studs on tier 1, 2 and 3 (`Perf.activeRadius`). The last 40% of walkers spawn only on tier 3, and 20% on tier 2. Rooftop animation and throw ranges scale the same way.
- `Perf.optimize` is a one-off pass. It turns off shadows on tiny parts, takes pure decor out of spatial queries, uses smooth plastic on tiny parts, sets mesh fidelity to Performance, removes parts hidden under the ground and sets models to automatic LOD. It prints a `[Perf]` line with the counts. Aaron's last measurement was about 46 fps, 609k instances and 141k primitives.
- Streaming radius must NOT be lowered (Aaron said no). `Workspace.StreamingMinRadius` and `TargetRadius` are set by hand in Studio, because a script can't set them.
- Foam is down to a few static patches with no emitters. Building density is 5% lower. Electrical boxes are down by 60%.

## Merge workflow with PR 1
Run `git fetch origin && git merge --no-edit origin/claude/project-thread-ebhysf`, then push to PR 2's branch only. No force-push. Past conflicts were in `Extras` (river constants), `Spinners` and `Minimap` (took theirs), and `Remotes`, `Config` and `Data` (took theirs). The build thread's own meditation replaced the duplicate I wrote. Use the python assert trick when scripting edits: a replace that silently fails has already bitten twice.

## Known gaps and untested risks
- Nothing has been run in Studio since the big world rounds. The riskiest parts are the carved river, enterable houses, the Stack, the pit potholes (cut through asphalt and ground parts at run time), and the Perf pass.
- Parts are not merged into unions or meshes, models are not reused by cloning templates, and there is no client-side culling of tiny decor beyond about 150 studs.
- The texture pass was light. No clipping, z-fighting or stuck-NPC pass has been done in Studio. A static audit found and fixed one real bug (`showMarket` used before it was defined in `Panels`).
- Floating labels left: the Giant Vada Pav, capped at 60 studs.
- Flat pothole discs in `Autos` are invisible and only drive the rickshaw hop.
- A "Showcase/admin" mode for recording promo clips was deferred.

## Aaron's content rules
- Funny and trendy first. Fictional brands only (McDhaba is the only burger joint).
- No "saar" accent jokes or slur greetings. No NPC street defecation or poop spawns, no deities or renamed deities, no "India is filthy" framing. Temples are built respectfully as architecture. No smelly-people or deodorant ideas.
- The poop-emoji-with-a-face gag (pet, crate reveals) is Aaron's signature and is fine to use generically.
- Keep replies short and direct, and no AI-sounding copy in signs or text.
