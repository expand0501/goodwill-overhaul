# Code review: Second Chance 0.2.2

Second Chance 0.2.2 (uncommitted, on top of `190c4b2`), 2026-12-25. Profiles checked: `Claude Test` and `G.A.M.M.A`;
engine: `xray-monolith-baseline`. Full review of `second_chance.script`, with the 0.2.2 changes first. By reading and
offline tests; nothing was run in game. No mod file was changed.

Status, 0.2.3: 1 and 2 fixed (offline tests only). Limit of 2: a comrade who comes within hearing distance of the place of
the shot before the victim dies still counts as having heard it.

## Findings

### 1. Medium: a second unseen kill also wipes hostility the group earned in between (reproduced offline)

`second_chance.script:553`, `forgive_group`: after everything is given back, the case keeps the goodwill from before the
first attack for the rest of the map visit.

- **Trigger:** kill one member unseen (all given back). Later a script makes the rest hostile, then another member is
  killed unseen.
- **How it happens in play:** GAMMA's `xr_danger.script` (AI Rework, base profile) sets a squad to -1000 when a member
  investigating a corpse sees the player who killed him. AlifeTactics does the same (`at_danger.script:587-601`,
  `Claude Test`).
- **Consequence:** the survivors are neutral again, though they caught the player. Without the first kill the same
  second kill leaves them hostile (offline: 300 instead of -1100). The other way round, goodwill gained between the two
  kills is lost (offline: 800 falls back to 300).
- **Origin:** not new in 0.2.2; the 0.2.2 fix for forgiven accidents just does not cover settled kills. Related to the
  known gap about script hostility, but here no grudge is left that would explain it.
- **Fix:** set `case.calm = true` at the end of `forgive_group`; the next attack then starts from the present goodwill.
  One line. Tried on a scratch copy: the repro tests pass, 47/47 unit tests pass, the random sequences pass.
- **Remaining limit:** hostility set while a wounded victim is still bleeding is still lifted when he dies.

### 2. Medium: a victim that bleeds out is "heard" as if the shot had just been fired (reproduced offline)

`second_chance.script:262` (`is_loud`), `:275-282` (`find_witness`). Loudness and distance are worked out when the
victim dies, from the player's position at that moment. The rule says "at a hit without silencer".

- Unsilenced hit far from everyone, then the player walks within 50 m of a comrade and the victim bleeds out: the
  comrade "heard" it, so all penalties apply.
- Unsilenced accident that was forgiven, comrade within 50 m who sees nothing, the victim bleeds out later: full
  penalties. This undercuts the 0.2.2 fix, and in-game test 21 fails if done with an unsilenced weapon.
- Silenced weapon that is gone from the level when the victim dies: counts as an unknown source, so as loud.
- **Fix:** store loudness and the player's position at the hit and use those at death; forget them when an accident is
  forgiven. The last part is a rule choice: a forgiven shot is then no longer heard.
- **Check:** the three offline cases, plus the existing hearing tests.

## The 0.2.2 fixes

- New squad under an old key, accident then bleeding out, reused ids: work as intended apart from finding 2.
- `se.team`, `se.squad`, `se.group` are exported to Lua in the baseline engine
  (`xrserver_objects_alife_monsters_script3.cpp:79-81`), so the offline branch of `living_member` is valid.
- Saves made with 0.2.0 and 0.2.1 load without errors: missing `members`, `calm` and `sec` are handled (by reading).
- Cost: the new checks look only at the few recorded members, and only on a hit or kill by the player.

## Checks run

- Offline tests 47/47; mod-check 0 errors, 0 warnings.
- 20,000 random sequences of unseen hits, kills, waits, saves and holstering: survivors and reputation always came back.
  They contain no script hostility and no unsilenced shots, so they could not find 1 or 2.

## Order of work

1 (one line), then 2, both with tests, as 0.2.3.

## Coverage gaps

- Nothing in game: how fast NPCs calm down, how often finding 1 comes up.
- Readmes, Russian texts and the known gaps in `CLAUDE.md` were not looked at again.
