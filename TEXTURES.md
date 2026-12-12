# Texture upgrade guide

The game already uses Roblox's built-in 2022 PBR materials (`MaterialService.Use2022Materials`), and these are all procedural (no outside assets). To go further, upload **CC0** (public domain) PBR textures and paste their asset IDs into `Config.Textures` in `src/shared/Config.luau`. The game then builds `MaterialVariant`s from them automatically.

Good CC0 sources: **ambientCG.com** and **Poly Haven** (both CC0, safe to use commercially). Search for:

| Config key | Search term | Applied to |
|---|---|---|
| `GarbageBag` | "plastic" / "garbage bag" / "black plastic" | garbage bags, bag piles |
| `RustMetal` | "rust" / "corroded metal" | roofs, scrap piles |
| `RottenWood` | "wood planks" / "old wood" | DIY shacks, crates, stall counters |
| `MoldyConcrete` | "concrete" / "moss" / "dirty concrete" | buildings, tower |
| `CrackedGlass` | "broken glass" / "cracked glass" | tower windows |

For each texture download the **Color**, **NormalGL**, **Roughness** (and **Metalness** for metal) images, upload each in Studio (Asset Manager → Bulk Import, or the Create page) and copy the `rbxassetid://...` into `ColorMap`, `NormalMap`, `RoughnessMap`, `MetalnessMap`. Leave a key's `ColorMap` empty to keep the default material.

Tip: in Studio set **Lighting → Technology = Future** and **Workspace → StreamingEnabled = true** for the best look and performance with this many parts.
