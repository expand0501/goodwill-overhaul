# Second Chance

Goal: NPCs forgive an accidental hit when the player puts the weapon away in time, and what the player did in disguise
when they leave the map. Working title. Built from `mods\disguise-grudges` (never committed or released), which it replaces.

## Decisions (Expand's yes: 2026-12-24)

- **Accident rule** (disguised or not): starts with a hit on an NPC that is not hostile. Forgiven for the whole AI group
  when the hands become empty, if nobody of the group died by the player, hits <= limit and the time since the first hit
  is within the limit. Once per group and map visit (**fixed**); a hit that made nobody hostile doesn't use it up.
- **Disguise rule:** personal goodwill lost through own hits and kills in disguise, minus what the accident rule gave
  back, returns on arrival on another map. Until then everyone stays hostile.
- Untouched (**fixed**): faction goodwill, reputation, hostility set by scripts; never above the goodwill before the hit.
- **MCM** `accidents` (on; off: holstering does nothing), `max_hits` (3), `holster_time` (30 s), `disguise` (on; off:
  leaving does nothing), `expose_keeps` (on: cover blown = the disguise rule forgives nothing of that visit; off: what
  was done before is still forgiven), `debug` (off). Exposure never affects accidents. No master switch or balance
  preset: two switches and two values, as approved.
- **Fixed** (script): `CHECK_TIME` 1 s between the two readings, `SAME_SHOT` 50 ms (buckshot counts as one hit).
- A bleeding victim's death counts by the disguise worn for the last hit, not at death.
- Costly method, approved for this use only: one pass over `db.OnlineStalkers` per check, at most about one check per
  second, opened only by the player's hit on a non-hostile NPC (or its open accident) or any stalker while disguised.
  Late disguised kills (bleeding) take one pass each.
- NPCs don't recognise the same disguise later: idea for a later version, needs its own design.

## Files

- `src/gamedata/scripts/second_chance.script`: all logic, `DEFAULTS`, log tag `[second_chance]`.
- `src/gamedata/scripts/second_chance_mcm.script`: MCM page.
- `tests/unit/second_chance_test.lua`: offline tests with a model of the engine's goodwill rules.
- `docs/notes.md`: the engine facts the mod relies on. `tests.md`: in-game test list.

## Dependencies and conflicts

- Modded exes (`actor_on_changed_slot`). Wraps `gameplay_disguise.expose_actor`; reads `is_actor_disguised`.
- Smart Standdown and Goodwill Reset (ModDB) zero personal goodwill, quest hostility included: don't use together.

## Related installed mods

- G.A.M.M.A. Disguise does not remove patches: the `gameplay_disguise.script` that loads (profile `Claude Test`).
- G.A.M.M.A. Killing Friends Reduces Goodwill: faction goodwill and reputation for kills, left alone.
- G.A.M.M.A. Economy: `game_relations.ltx`, the penalties read by the mod.
- Arena Reforged, Tosox Mini Mods Repo, FDDA Redone: patch other functions of `gameplay_disguise`.
- AlifeTactics: makes a squad hostile that sees the player at a body; such a loss inside an open check counts as ours
  unless it is below the engine's limit, otherwise it stays.

## Open items

- 0.1.0 is not tested in game (`tests.md`). Unknown: how fast NPCs stop fighting after forgiving.
- Known gap: hostility a script sets above the engine's limit (-3000), e.g. `set_relation(enemy)` = -1000, on an NPC that
  also holds a recorded grudge can be softened when that grudge is forgiven.
- GitHub repository not created (ask public / private).
