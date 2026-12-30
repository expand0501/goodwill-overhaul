# Goodwill Overhaul

Goal: NPCs forgive an accidental hit when the player puts the weapon away in time, and what the player did in disguise
some game hours later, once the player is on another map; a kill nobody noticed costs nothing. Built from `mods\disguise-grudges` (never committed or released), which it replaces.

## Decisions (Expand's yes: 2026-12-24)

- **Name** (Expand 2026-12-30): Goodwill Overhaul, formerly Second Chance; one mod, not split. Tagline: "Accidents, disguise and
  stealth kills". Everything carries the new name since
  0.3.1-test5 (old MCM values and pending grudges in saves are dropped, no migration); the GitHub repository is to be
  `goodwill-overhaul`.
- **Accident rule** (disguised or not): starts with a hit on an NPC that is not hostile. Forgiven for the whole AI group
  when the hands become empty, if nobody of the group died by the player, hits <= limit and the time since the first hit
  is within the limit (judged when the hands became empty). Ladders, vehicles and animated item use empty the hands too: left
  as it is (Expand 2026-12-30). Once per group and map visit (**fixed**); a hit that made nobody hostile doesn't use it up.
- **Disguise rule:** personal goodwill lost through own hits and kills in disguise, minus what the accident rule gave
  back, returns `disguise_hours` game hours after the last such loss on that map (sleep counts), once the player is on
  another map. Arriving early keeps it pending; no further travel is needed (Expand 2026-12-29). Until then everyone
  stays hostile.
- **Unseen kill rule** (0.2.0): witness = living, non-companion NPC of the victim's faction or AI group that sees the player
  or the victim, or is within `hear_dist` of where the player stood at a hit without silencer (melee is silent, grenades are loud; an
  accident that was forgiven is no longer heard, Expand 2026-12-25).
  Checked at the first hit on a non-hostile NPC and at every kill by the player, hostile victims included. Only the victim's
  own hits and death decide about his kill; a seen attack on a comrade costs only itself (Expand 2026-12-29, strict reading
  confirmed 2026-12-30). No witness:
  faction goodwill, reputation and the group's personal goodwill are not lost. A witness: all losses stay for good, no
  time to silence him (Expand dropped that idea). A wounded living victim keeps his group's grudge until he dies.
  Companions' kills cost the same as before (Expand). Not returned: personal loss (up to 100 per hit or kill) of groups
  that were hostile already. Arena kills are left to GAMMA.
- Untouched (**fixed**): hostility set by scripts; the accident and disguise rules also leave faction goodwill and
  reputation alone; never above the goodwill before the hit.
- **MCM** `accidents` (on; off: holstering does nothing), `max_hits` (3), `holster_time` (30 s), `disguise` (on; off:
  nothing is given back),
  `disguise_hours` (24; 0-72, 0 = on leaving), `messages` (off: short tip for a forgiven accident and ended disguise
  grudges), `expose_keeps` (on: cover blown = the disguise rule forgives nothing of that visit; off: what
  was done before is still forgiven), `unseen` (on; off: kills cost what they cost in GAMMA), `hear_dist` (50 m; 0: only sight counts), `debug` (off; also logs the time of each pass). Exposure never affects accidents. No master switch or balance
  preset: three rules with few values, as approved.
- **Fixed** (script): `CHECK_TIME` 1 s between the two readings, `SAME_SHOT` 50 ms (buckshot counts as one hit).
- A bleeding victim's death counts by the disguise worn for the last hit, not at death.
- Costly method, approved for this use only: one pass over `db.OnlineStalkers` per check, at most about one check per
  second, opened only by the player's hit on a non-hostile NPC (or its open accident) or any stalker while disguised.
  Late disguised kills (bleeding) take one pass each. Witness rule: one pass at the first hit on a non-hostile NPC (plus
  the goodwill check) and one per kill by the player, a second one for an unseen kill of a non-hostile NPC; hits on hostile
  NPCs scan nothing, except one witness look at the first hit on a further member while the group waits for a wounded victim.
  The first kill in a group takes one more pass to note its members. While an accident can be forgiven, the hands are looked at four times a second.
- NPCs don't recognise the same disguise later: idea for a later version, needs its own design.

## Files

- `src/gamedata/scripts/goodwill_overhaul.script`: all logic, `DEFAULTS`, log tag `[goodwill_overhaul]`.
- `src/gamedata/scripts/goodwill_overhaul_mcm.script`: MCM page.
- `tests/unit/goodwill_overhaul_test.lua`: offline tests with a model of the engine's goodwill rules.
- `docs/notes.md`, `docs/game-facts.md`: the engine facts the mod relies on. `docs/rules.md`: what must stay true. `tests.md`: in-game test list.

## Dependencies and conflicts

- Modded exes (`actor_on_changed_slot`). Wraps `gameplay_disguise.expose_actor`; reads `is_actor_disguised`.
- Unregisters GAMMA's `grok_killing_friends_reduces_goodwill.relation_kill_check` from `npc_on_death_callback` and calls it
  itself: it is registered before our callback and would already have charged. Another mod that re-registers a wrapped copy would charge twice.
- Smart Standdown and Goodwill Reset (ModDB) zero personal goodwill, quest hostility included: don't use together.

## Related installed mods

- G.A.M.M.A. Disguise does not remove patches: the `gameplay_disguise.script` that loads (profile `Claude Test`).
- Wearable Devices: puts the item `wd_emptyhands` in the empty hands; `check_hands` treats it as nothing.
- G.A.M.M.A. Killing Friends Reduces Goodwill: faction goodwill and reputation for kills, called by our script.
- G.A.M.M.A. Economy: `game_relations.ltx`, the penalties read by the mod.
- Arena Reforged, Tosox Mini Mods Repo, FDDA Redone: patch other functions of `gameplay_disguise`.
- AlifeTactics: makes a squad hostile that sees the player at a body; such a loss inside an open check counts as ours
  unless it is below the engine's limit, otherwise it stays.

## Open items

- 0.3.1-test1: accident behind a window and an unseen script kill played in game once (`docs/history.md`, 2026-12-30). Offline tests
  only: weapon moved to the backpack, hit with empty hands, the new rule for seen kills, the Low fixes.
- 0.3.1-test2: several unseen victims in one group played in game once (`docs/history.md`); one of them attacked in sight (strict
  rule): offline tests only.
- Known limits from the review of 0.3.1-test1 (`docs/reviews/2026-12-30-code-review-0.3.1-test1.md`): findings 9 and 10.
- Known limits from the review of 0.3.0: `docs/reviews/2026-12-29-code-review-0.3.0.md`, status line. An attack left unsettled in a
  0.3.0 save does not give its 350 reputation back.
- 0.3.0: accident and disguise rules run in game once (`docs/history.md`); unseen kills and most of `tests.md` not tested.
- Known gap: hostility a script sets above the engine's limit (-3000), e.g. `set_relation(enemy)` = -1000, on an NPC that
  also holds a recorded grudge can be softened when that grudge is forgiven.
- Known gap: a comrade who comes within `hear_dist` of the place of a loud shot before the victim bleeds out counts as
  having heard it.
- Known gap: hostility a script sets while a wounded victim still lives is lifted when he dies unseen.
- Known gap: quest hostility set while a victim bleeds out is lifted to the engine's limit by the kill penalty and then
  looks like an ordinary grudge.
- Known gap (Expand, 2026-12-24: left as it is): after an unseen kill, a group that waits for a wounded member stays hostile
  when that member dies to an anomaly, a vehicle or Anomaly's silent kills. `xr_motivator` sends no death callback then.
- Known gap: at the lowest reputation (-4000) an unseen kill gives no reputation back, because the real loss is unknown.
- GitHub repository not created: `expand0501/goodwill-overhaul`, the name the readme and license link to (ask public / private).
