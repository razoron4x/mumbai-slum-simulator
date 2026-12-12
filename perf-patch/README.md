# Perf patch (2026-12-11 night)

Full-file copies from the combined build (msb-work/lef4mz). They are NOT applied to
src/ because this branch lacks the other systems (train, monsoon, settings, etc.) these files depend on.
Copy into the combined tree when it is on GitHub.

Main win: src/server/Util.luau person() deletes unused Animate script, ragdoll constraints and
original-size values from NPC rigs (about 85% of instances). Studio: 25 ms -> 16.7 ms quiet frames,
instances 605k -> ~330k.
Also: crowd 415->260 walkers, 110-stud walk range, rooftop prop cuts, Graphics setting
(Auto/Low/Med/High/Ultra) in client/Settings + Quality, PerfProbe.client (Studio only).
