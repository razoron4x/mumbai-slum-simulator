# Performance rules for new features (mobile-first)

- Size spawn counts with `Perf.budget(base)` (server, `src/server/Perf.luau`): 40% on phones, 75% mid, 100% strong, based on the weakest connected device.
- Client particle/part counts: `Quality.budget(base)` (`src/client/Quality.luau`). All ParticleEmitters in Workspace are scaled automatically per tier (original rate kept in the `BaseRate` attribute).
- Tag the root of any new world content (train, Chowpatty, scooters, event props) with `PerfTune` and it gets shadows/query/light cleanup automatically, or call `Perf.tune(root)`.
- Per-frame loops: never call `CollectionService:GetTagged` every frame; cache with the added/removed signals. Throttle UI updates to 10-20 Hz. Server movers: 20 Hz max.
- Use `ModelStreamingMode.Atomic` for buildings, keep decor `CanQuery = false`, no shadow-casting lights, `CastShadow = false` on small parts.
- Tier 1 (phones) turns off DoF, bloom, sun rays and thins particles to 35%.
- Rain: monsoon uses WWeatherFx, scaled by `Quality.tier`; Rain.luau (workspace attribute `Rain`) is the demo path only.
- Pets: followers capped at 8/14/20 per tier, colour cycling 12 Hz (6 Hz on phones).
