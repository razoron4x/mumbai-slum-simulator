# Modern visuals: how this game gets a non-blocky look

What the research found (Roblox docs, DevForum, current avatar catalog) and what the code now does.

1. **Real avatar items for people.** NPCs are built from a `HumanoidDescription` using actual catalog hair, beards, mustaches, turbans, caps, glasses, layered T-shirts and Indian saris/lungis (IDs in `src/shared/Catalog.luau`, `src/server/Avatars.luau`). Each role builds a small pool of characters once and clones them, so it stays cheap. If the catalog is unreachable it falls back to the old procedural look.
2. **Real modeled props.** `src/server/AssetLib.luau` loads public Creator Store models by ID with `InsertService:LoadAsset`, strips every script/sound/seat, scales to a target height and caches. `Scenery.luau` uses it for street lamps, dumpsters, food stands, trash heaps, bag piles and a skyline of apartment blocks. IDs are in `Catalog.Props`; swap any you dislike.
3. **Lighting stack.** `Visuals.luau` sets a golden-hour sun, Atmosphere, ColorCorrection, Bloom, SunRays, DepthOfField and soft shadows. `default.project.json` sets `Lighting.Technology = Future` (scripts cannot set it).
4. **PBR materials.** 2022 materials are on. For a bigger jump, upload CC0 PBR sets and fill `Config.Textures` (see `TEXTURES.md`).

If you ever want even more polish: UGC-style meshes made with Blender/Meshy-type tools uploaded as MeshParts with SurfaceAppearance are what top games use for hero props.

## World round 3 (crowds, slums, river, factory, streets)
- Crowds: 60% of walkers are "tile walkers" owning a small patch of open ground (alleys/yards) so people spread across the whole map; a per-60-stud-cell head-count prints to Output ~40 s after start (`[Crowds] ...`).
- Shacks: new `ply` (painted plywood towers) and `brick` (brick/plaster, rebar roofs) kinds; stacks/ply/brick/tall have balcony and rooftop residents, some toss trash down; climbable ladders on tall/ply/brick/stack.
- RiverLife: channel walls (gaps every ~5 segments), client-side current (`River.luau`, driven by the `RiverDir` character attribute), soap foam, sewage streams, bathers, swimmers.
- Landmarks.factory: Raju Chemical Works (smoke, sewage pipe into the river, workers).
- Streetlife: potholes, patchy grass, mopeds, bus stops (+bus), fictional billboards.
- Aqi: `Aqi.at(pos)` and `CollectionService:GetTagged("AqiZone")` (attrs Tier 1-3, Level, AQI, LootBonus, ThugBonus).

## The Stack (Call Center Row megablock)
`Megablock.luau`, called from `Districts.buildCallCenter` (falls back to the old towers on error). 16-stud grid of 12x12 buildings, 2-6 storeys (tallest in the middle), 4-stud alleys, a 20-wide avenue and cross street. Each storey has a slab with a stair slot and a steep ramp, walls with doors, interior clutter; plank bridges link neighbours at every level incl. roofs; exterior ladders; wires, laundry, pipes, signs. Loot crates, upstairs thugs/cops/residents, corner markers on the ground, alley zappers.
