# Code review: Second Chance 0.2.1

Second Chance 0.2.1 (uncommitted, on top of `190c4b2`), 2026-12-25. Installed builds: MO2 profiles `Claude Test` and
`G.A.M.M.A`; engine: `xray-monolith-baseline` and the installed `axr_main.script`. Full review of the main script, with
the 0.2.1 changes first. By reading and offline tests; nothing was run in game. No mod script was changed.

Status, 0.2.2: 1, 2 and 4 fixed (offline tests only); 3 notes and changelog corrected (every GAMMA player has 3DSS, so that
bug reached nobody); 5 left as it is.

## Findings

### 1. Medium: a new squad inherits the record of an earlier one (reproduced offline; frequency in game unknown)

`second_chance.script:271` (`case_of` falls back to the case under the same key), `:327` (`wound.seen = case.seen`),
`:204-206` (`accident_of`, `acc.dead`).

- **Trigger:** cases and accidents are kept per team / squad / group for the whole map visit. `sim_board.script:280` takes
  the squad number from the smart terrain and always uses group 1, so a squad that comes to that place later has the same
  key as the one that was there before.
- **Consequence**, after a kill there that was seen:
  - an unseen kill in the new squad counts as seen: goodwill, faction goodwill and reputation are all lost;
  - an accidental hit on the new squad is not forgiven when the weapon is put away.
- **Partly a regression:** in 0.2.0 the accident was also refused and a kill after a first hit also counted as seen when
  the earlier kills went through the hit handler. The 0.2.1 change sends one-shot kills through it in every callback
  order, so all kills are affected now.
- **Fix:** before a case or a dead accident is used for an NPC that is not in it, check whether any member recorded in it
  is still alive in that group. If not, drop it and start a new one. An accident with a kill has to remember its members for that.
- **Check:** offline: group killed in sight of a member, all dead, new NPCs under the same key. Expected: unseen kill free,
  accident forgiven. Also: with one old member alive, everything stays as it is now.

### 2. Medium: accident forgiven, then the victim bleeds out: the group turns hostile again (reproduced offline)

`second_chance.script:434`, `calm_case` empties `case.npc`.

- **Trigger:** hit an NPC, put the weapon away (forgiven), nobody sees or hears anything, and the victim dies of the wound
  without another hit.
- **Consequence:** faction goodwill and reputation are spared, but the engine's -2000 for the kill stays on the group:
  the goodwill from before is no longer known. Without putting the weapon away the same death costs nothing. So the
  careful player is worse off. Also in 0.2.0.
- **Fix:** after `forgive_all`, note the members' goodwill of that moment in the case instead of leaving it empty.
- **Check:** offline: hit, holster, wait, death without a hit; expected goodwill as before the hit.

### 3. Correction: the High finding of the 0.2.0 review does not occur in either local mod list (verified by reading)

3DSS for GAMMA (`z_3dss_silencer_grok_bo_patch.script:43-55`, on in both profiles in its own version) takes `grok_bo`'s
hit handler out of the callback list and registers it again from its own `on_game_start`, which runs after ours. In
`Claude Test`, AlifeTactics (`at_compat.script`) does the same later. So `grok_bo` runs **after** `second_chance` there,
and the NPC is still alive in our handler on a killing shot. The previous review stopped at the file name order.

- The 0.2.1 fix is still right: it makes the mod independent of the order, and it matters without that 3DSS script.
- `docs\notes.md:15-16` and the comment at `second_chance.script:333` state the order as a fact: correct them. The
  changelog line "with GAMMA's damage script, shots that kill were ignored" should say that it depended on the mod list.
- In-game tests 11, 13 and 18 can't prove this fix in these profiles; they still test the witness rule. The offline tests
  cover both orders.

### 4. Low: a reused id can keep a grudge waiting (by reading)

`second_chance.script:480`, `has_living_victim` checks the section only when the victim is also in `case.npc`. Since 0.2.1
the wound itself holds `sec`: compare with that. Needs a dead victim's id to be given to another stalker on the same visit.

### 5. Low: GAMMA remembers a forgiven NPC as an attacker (inference)

`grok_killing_friends_reduces_goodwill.script:8` marks an NPC that is fighting the player when hit; the mark stays after
we forgive. Killing him later costs 10 faction goodwill instead of 140 and 300 reputation. No change recommended: it is
in the player's favour and would mean writing into GAMMA's table.

## The 0.2.1 fixes

- Killing shots, surrendered victims, moved squads, reputation floor: work as intended, no new fault found apart from 1.
- Removing the `alive()` check is safe: the engine sends the callback only for a living NPC (`ai_stalker_fire.cpp:408`).
- `flags.ret_value == false` is a real cancel: the engine then skips the hit, so no goodwill is lost.
- Cost: a one-shot kill of a non-hostile NPC now takes a goodwill pass and two witness passes; inside the approved use.

## Checks run

- Offline tests 43/43; mod-check 0 errors, 0 warnings.
- 20,000 random sequences of unseen hits, kills, waits, saves and holstering, ending with every victim dead: survivors'
  goodwill and reputation always came back, except for finding 2 (found this way and then left out of the sequences).

## Order of work

1 and 2 with offline tests, 4 in the same edit, texts of 3; then the game test.

## Coverage gaps

- Nothing in game: how fast NPCs calm down, how often finding 1 comes up, times per pass.
- Russian texts not proofread. Known gaps in `CLAUDE.md` were not looked at again.
