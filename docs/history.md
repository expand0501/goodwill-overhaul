# History

## 0.3.1-test5: game run after the rename (2026-12-30)

- 20261230-142926: `accident` and `disguise` PASS (profile `Claude Test`, live link, Quark, save `claude_test`). Grudges were kept
  under the new save keys through a load and a map change.

## 0.3.1-test2: game runs (2026-12-30)

Profile `Claude Test` (live link), Quark, save `claude_test`, suite `sc`, script hits.

- 20261230-133645: `window` and `takedown` PASS on the final code (same checks as in test1).
- 20261230-133204, 20261230-133421: `victims` (two members hit and killed unseen) UNCLEAR, test faults: empty hands forgave the hit,
  a test NPC was a witness, then no free place. 20261230-134020: UNCLEAR, the script hit has no weapon and counts as loud.
- 20261230-134233: `victims` with hearing off. Goodwill -2000, -2100, -2300, not given back while the second victim lived, 0 after
  his death. Reputation: 425 and 75 given back, end value 5 instead of 0. The runner says FAIL for that; the 5 are the engine's
  reward for hitting a hostile NPC (`free_enemy_attack_reputation`), the test expected 0. Corrected, not rerun.
- Not proven in game: an attack on a comrade in sight (strict rule).

## 0.3.1-test1: game runs (2026-12-30)

Profile `Claude Test` (live link), Quark, save `claude_test`, suite `sc`, scenarios `window` and `takedown`, script hits.

- 20261229-180748 and 20261230-123214: `window` FAIL. After the inventory closed, the hands held `wd_emptyhands` of Wearable
  Devices, which the check took for a weapon. Fixed, with an offline test. `takedown` UNCLEAR (a witness; then no free place).
- 20261230-123623: both PASS. Accident forgiven about 1 s after the inventory closed, not while it was open. A kill without a hit
  that nobody saw: the comrade's 2000 goodwill and 75 reputation came back.
- Not tested in game: the real takedown of Stealth Overhaul Reworked, moving the weapon to the backpack in the inventory.

## 0.3.0: game run 20261229-145115 (2026-12-29)

Profile `Claude Test` (live link), Quark, save `claude_test`, suite `sc`, disguise faked, script hits.

- Runner verdicts FAIL for `forgiven` and `recorded`: the test did not capture the mod's log lines (fixed in the suite
  afterwards, not rerun). The game log of that run shows the lines: accident forgiven and given back; loss recorded in
  disguise; kept over save and load; "grudges wait 24 game hours"; given back to the offline NPCs after the hours.
- Passed checks: goodwill back (both rules), both messages sent, still lost after load, not given back early.
- NPCs were calm no later than about 6 s after holstering (not measured more exactly).
- Not tested: how the messages look, sleeping through the hours, unseen kills, real shots and a real disguise.
