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

## Changes in the unreleased versions 0.1.0 to 0.3.1-test5 (named Second Chance until 0.3.1-test2)

### 0.3.1-test5 (2026-12-30)

- Renamed: Goodwill Overhaul, formerly Second Chance. MCM settings go back to the defaults, and disguise grudges
  still waiting in a save are no longer forgiven.
- Fixed: an unseen kill without a hit, such as the silent takedown of Stealth Overhaul Reworked, made the victim's group
  hostile for good. In disguise it was not remembered either.
- Fixed: an accident was not forgiven when the hands became empty while a window was open, or before the hit (a grenade).
- Changed: only hits on the victim himself and his death decide whether his kill was seen. An attack on a comrade in sight
  costs only itself; what the unseen kill cost still comes back.
- Fixed: the time to holster counts until the hands are empty, also when that happens behind a window.
- Fixed: an accident was forgiven although a member of the group had been killed before it.
- Fixed: an unseen kill could cancel part of an older disguise grudge, which then never ended.
- Fixed: with high standing in a faction, unseen kills could give back more reputation than was lost; with reputation
  gained in the same second, too little.
- Fixed: a loud shot at a hostile NPC was forgotten when he was then finished silently.
- Fixed: an old loud shot or an old hit in disguise no longer decides about a much later kill, and an NPC no longer inherits
  notes about one that is gone.
- Fixed: the message about a forgiven accident could be missing, or appear when nothing was given back.
- Fixed: with Anomaly's "Silent kills" on, an NPC finding a body counted as shot by the player.

### 0.3.0 (2026-12-29)

- Changed: disguise grudges end 24 game hours after your last attack in disguise, once you are on another map (before:
  as soon as you left). New MCM slider, 0 to 72 hours.
- New: optional messages for a forgiven accident and ended disguise grudges (MCM, off by default).
- Changed: the "shots are heard" switch is gone; hearing distance 0 does the same.

### 0.2.3 (2026-12-25)

- Fixed: a second unseen kill in a group also forgave what had made the group hostile since the first one, e.g. being caught
  at the body.
- Fixed: when a victim bled out, comrades near you at that moment "heard" the old shot. The place of the shot counts now, and
  a shot forgiven as an accident is no longer heard.

### 0.2.2 (2026-12-25)

- Fixed: a squad that came to a place where another one had been killed in sight inherited its record: unseen kills counted
  as seen, and accidents were not forgiven.
- Fixed: when a victim bled out unseen after the group had forgiven the accident, the group turned hostile again.
- Fixed: a new NPC with the id of a dead victim could keep a group hostile.

### 0.2.1 (2026-12-24)

- Fixed: an unseen kill of a surrendered, wounded NPC cost 25 reputation.
- Fixed: losses were not given back when the victim's squad had moved to another area between the hit and the kill.
- Fixed: at the lowest reputation an unseen kill raised it.

### 0.2.0 (2026-12-24)

- New: a kill that no comrade of the victim saw or heard costs no goodwill, faction goodwill or reputation. MCM: on/off,
  hearing on/off, hearing distance.
- Fixed: after an accident that could no longer be forgiven (a kill, too many hits) the mod went on reading all NPCs'
  goodwill during the fight, about once per second.

### 0.1.0 (2026-12-24)

- First version: accidental hits are forgiven when the weapon is put away in time; grudges earned in disguise end when
  the player leaves the map; MCM settings for both.
