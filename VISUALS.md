# Modern visuals: how this game gets a non-blocky look

What the research found (Roblox docs, DevForum, current avatar catalog) and what the code now does.

1. **Real avatar items for people.** NPCs are built from a `HumanoidDescription` using actual catalog hair, beards, mustaches, turbans, caps, glasses, layered T-shirts and Indian saris/lungis (IDs in `src/shared/Catalog.luau`, `src/server/Avatars.luau`). Each role builds a small pool of characters once and clones them, so it stays cheap. If the catalog is unreachable it falls back to the old procedural look.
2. **Real modeled props.** `src/server/AssetLib.luau` loads public Creator Store models by ID with `InsertService:LoadAsset`, strips every script/sound/seat, scales to a target height and caches. `Scenery.luau` uses it for street lamps, dumpsters, food stands, trash heaps, bag piles and a skyline of apartment blocks. IDs are in `Catalog.Props`; swap any you dislike.
3. **Lighting stack.** `Visuals.luau` sets a golden-hour sun, Atmosphere, ColorCorrection, Bloom, SunRays, DepthOfField and soft shadows. `default.project.json` sets `Lighting.Technology = Future` (scripts cannot set it).
4. **PBR materials.** 2022 materials are on. For a bigger jump, upload CC0 PBR sets and fill `Config.Textures` (see `TEXTURES.md`).

If you ever want even more polish: UGC-style meshes made with Blender/Meshy-type tools uploaded as MeshParts with SurfaceAppearance are what top games use for hero props.
