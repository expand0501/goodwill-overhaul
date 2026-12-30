# In-game tests

Turn the debug log on in MCM; search the log for `[goodwill_overhaul]`.

Accidents (no disguise)
1. Hit a neutral NPC once, holster. Expected: "accident forgiven"; the group stops shooting. Note how long it takes.
2. Hit again on the same visit, holster. Expected: still hostile.
3. Hit another group 4 times, or holster after more than 30 s, or kill one of them. Expected: still hostile.
4. Hit, open and close the inventory without holstering. Expected: still hostile; then holster: forgiven.
5. Hit, save, load, holster within the time. Expected: forgiven.

Disguise
6. Disguised, not exposed: hit a neutral guard, get away, leave the map, sleep 24 h there. Expected: "given back" a few
   seconds after waking, guards neutral on return. Coming back before 24 h: still hostile. With the slider at 0: given
   back on arrival. Also with a save and load before leaving.
7. Kill with one shot; kill by bleeding. Expected: the rest of the group is recorded both times.
8. Get exposed, then leave. Expected: "cover was blown", still hostile. Repeat with "Exposure keeps grudges" off.

Unseen kills (no disguise; the log names witnesses and the time of each pass in us)
11. Kill a lone neutral with a silenced headshot, nobody near. Expected: "killed unseen", no goodwill loss message, faction
    goodwill and reputation in the PDA unchanged.
12. The same with a comrade looking at you or the victim. Expected: "is a witness", all losses. Kill him too: nothing returns.
13. Unsilenced shot, comrade out of sight within 50 m, then farther than 50 m. Expected: witness, then unseen.
14. Two hits before the kill, unseen, group members elsewhere. Expected: they are neutral again; note how fast.
15. Normal shootout with enemies. Expected: "looked for witnesses" only at kills; note the times.
16. A companion's kill of a neutral. Expected: the usual GAMMA loss.
17. Anomaly's silent kills on: a silent kill still costs nothing, no errors.
18. Without Anomaly's silent kills: one unsilenced headshot, comrade out of sight within 50 m. Expected: "is a witness".
19. Kill a surrendered, wounded NPC unseen. Expected: reputation unchanged.
20. Kill a neutral squad with a witness; when another squad of that faction has taken its place on the same visit, kill one of
    them unseen. Expected: "killed unseen", nothing lost.
21. Wound a neutral unseen, holster ("accident forgiven"), let him bleed out. Expected: his group stays neutral. Also with an
    unsilenced weapon and a comrade out of sight within 50 m.
22. Kill a neutral unseen, get caught at the body (the group turns hostile), hide, kill another one of the group unseen.
    Expected: the rest stays hostile.
23. Unsilenced hit far from everyone, don't holster, walk within 50 m of a comrade out of sight, let the victim bleed out.
    Expected: "killed unseen".

Messages
24. Messages on: an accident forgiven and disguise grudges ending each show one tip. Off: none.

General
9. Load a save made without the mod; new game; MCM page in English and Russian, change + Apply, Default.
10. A firefight in disguise in a busy base with the debug log off. Expected: no stutter.
