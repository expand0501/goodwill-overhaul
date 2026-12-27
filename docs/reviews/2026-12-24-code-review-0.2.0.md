# Code review: Second Chance 0.2.0

Second Chance 0.2.0 (`190c4b2`), 2026-12-24. Installed build: MO2 profile `Claude Test`; base GAMMA: `gamma-main`,
`gamma-dev2`; engine: `xray-monolith-baseline`. Full review of the main script, the MCM page, the English texts and the
offline tests. By reading and offline tests; nothing was run in game. No mod file was changed.

Status, 0.2.1: 1, 3, 4, 5 and 6 fixed (offline tests only); 2 declined by Expand, a known gap in `CLAUDE.md`.

Correction, 2026-12-25: finding 1 does not occur in the local profiles, because 3DSS for GAMMA registers `grok_bo` again after
us (`2026-12-25-code-review-0.2.1.md`, finding 3).

Verdict: fix 1 before the first game test. In GAMMA the mod misses most killing shots, so tests 7, 11, 12 and 13 of
`tests.md` would fail or pass for the wrong reason.

## Findings

### 1. High: a shot that kills is ignored (code path verified, reproduced offline; not seen in game)

`second_chance.script:322`, `npc_on_before_hit`, guard `npc:alive()`.

- **Cause:** GAMMA's `grok_bo.script` applies bullet damage inside the same callback: `npc:set_health_ex(npc.health -
  life_remove)`, or 0 for a wounded NPC. `alive()` is health > 0. Callbacks run in the order they were registered, and
  scripts register in file name order, so `grok_bo` always runs before `second_chance`. On a killing shot our handler
  sees a dead NPC and returns.
- **Consequences**, each reproduced offline with that order:
  - An unsilenced one-shot kill counts as silent (`weapons[id]` is missing, `is_loud(nil)` = false): a comrade 10 m away
    who doesn't see it is no witness, and the kill is free.
  - An unseen one-shot kill of a neutral still turns his group hostile: no case was opened, so -2000 stays.
  - A one-shot kill in disguise is not recorded, so leaving the map forgives nothing.
  - After a silenced hit, a loud killing shot still counts as silent (inference, same cause).
- **Inherited:** the disguise part exists since 0.1.0; the other two are new in 0.2.0.
- **Smallest fix:** remove `and npc:alive()`. The engine calls this callback only for an NPC that was alive when the hit
  arrived (`ai_stalker_fire.cpp`, `Hit`). Also return when `flags.ret_value == false`: Anomaly's silent kills run before
  us too, and without the guard their cancelled hits would open cases.
- **Checked:** with the guard removed, the three reproductions and all 39 existing tests pass. The `flags` check was not
  tried.
- **Settles it:** in-game tests 11 and 13 with one-shot kills. A kill by grenade or in several hits proves nothing here.
- The offline tests missed it because `w.hit(..., fatal)` calls the handler while the NPC is still alive. Add a variant
  where the health is already 0.

### 2. Medium: a group can stay hostile although the last wounded member is dead (verified, reproduced offline)

`second_chance.script:519-526` frees an owed group only from `npc_on_death_callback`. `xr_motivator.script:394` sends that
callback only when the killer is a stalker or a monster. Trigger: unseen kill while another member is wounded, then the
wounded one dies to an anomaly, a vehicle or Anomaly's silent kills (killer = the weapon). The group keeps its grudge until
the player's next unseen kill in it, or for good.
Fix: recheck owed cases at one more cheap event (for example when a check closes, or on save); needs a decision on which.
Check: offline test, wounded member dead without the callback; expected goodwill as before the attack.

### 3. Medium: a surrendered, wounded victim still costs 25 reputation (verified)

`statistic_loss` (`:434`) covers `killed_stalkers_n` and `_f`. `xr_motivator.script:341-345` also takes
`killed_prisoners` (-25) when the player kills a surrendered NPC that is still wounded. The MCM text and readme promise that
an unseen kill costs no reputation.
Fix: add that value under the same condition, or name the exception in the readme. Expand's choice.

### 4. Low: the group number can change between hit and kill (path verified, frequency unknown)

Cases and accidents are keyed by team / squad / group. `sim_board.script:270-281` renumbers a squad when it reaches or is
assigned another smart terrain. A hit before and a kill after that don't find each other: the reputation of the first hit
and the group's goodwill are not returned (reproduced offline).
Fix if wanted: when no case is found by key, look for the one whose `hit` holds the victim's id.

### 5. Low: at the reputation floor an unseen kill gains reputation (verified by reading)

`game_statistics` runs before us and clamps at -4000; we then add the full amount. At -4000 an unseen kill of a neutral
gives +75, with a counted first hit up to +425. Only for players at the lowest reputation.

### 6. Documentation: "the order of callbacks is not defined" is wrong

`second_chance.script:581`, `CLAUDE.md`, `docs\notes.md`, and finding 2 of the design review. That is Anomaly 1.5.3 without
modded exes. The baseline's `axr_main.script` and the one installed in `F:\Anomaly` run callbacks in registration order.
Taking over GAMMA's penalty is still needed, because it runs before ours and would already have charged. This wrong
fact is what hid finding 1.

## Questions from the handoff

1. **Fixes after the last review** (`settle_wound`, merge in `note_attack`, `calm_case`, `forgive_group`): no further bug
   found apart from 2 and 4. The order matters and is right: `calm_case` runs before the goodwill is given back.
2. **Three rules on one loss:** no double return found; `forgive` never goes above the old value, and `settle_masked`
   removes what another rule returned.
3. **Taking over GAMMA's penalty:** works in both dispatchers. An error in our death callback would also stop
   GAMMA's penalty; no concrete failing input found. Other users of the function: no patch, direct call or
   re-registration found in the installed mods. GHOST 1.8.5-beta.9 (`dch_main.script:616`, `szm_main.script:1488`) only
   writes to that script's `aggressive_npcs` table, which our takeover leaves alone.
4. **Cost per hit:** hits on hostile NPCs scan nothing. `drop_forced` reads the noted members per hit, pellets included.
   All squads with the same team in smart terrains with the same `squad_id` share one group, so that can be more than one squad.
   Not measured.
5. **Silent kills:** their nested hit names the weapon as attacker, so it costs nothing and never reaches our death
   callback. Today finding 1's guard also hides the outer hit; see its fix.
6. **Engine model:** a killing hit registers no ATTACK: confirmed (`Entity.cpp`, `Hit` applies the damage before
   `entity_alive.cpp` checks `g_Alive()`). Faction goodwill taken by the engine itself: none, all sympathies are 0.

## Order of work

1 with new offline tests, 6 in the same edit, then 3 and 2 after Expand's decisions, 4 and 5 if wanted. Then the game test.

## Coverage gaps

- Nothing in game: how fast NPCs calm down, times per pass, holstering through item animations.
- Russian texts and readme not proofread.
- Offline checks run: 39/39 tests; mod-check 0 errors, 1 expected warning.
