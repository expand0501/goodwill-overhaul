# Code review: Second Chance 0.3.0

Second Chance 0.3.0 (`8703d39`), 2026-12-29. Installed build: MO2 profile `Claude Test`; base GAMMA: `gamma-main`,
`gamma-dev2`; engine: `xray-monolith-baseline`. Full review: both scripts, MCM page, texts, readmes. One finder run, one
disprover run, probes rerun afterwards. Nothing was run in game. No mod file was changed.

Status, 0.3.1: 1 to 8 fixed; finding 3 as recommended (Expand, 2026-12-29); 11 fixed for comrades who come online later.
Known limits: 9, 10, 11 (offline comrades), 12 to 16. The readme wording is corrected.
Findings 1 and 2 were also played in game (2026-12-30, `docs/history.md`).

**Verdict: fix, then check.** One High, three Medium. "Reproduced" = in the offline goodwill model or the fake game.
Line numbers: `second_chance.script`.

## Findings

### 1. High (with Stealth Overhaul Reworked): an unseen takedown turns the whole group hostile (reproduced; source)

- **Trigger:** a kill credited to the player that sends no hit. Stealth Overhaul Reworked's silent takedown (on by default)
  calls `best:kill(db.actor)` (`stealth_takedown.script:176`). No such kill in normal play was found in base GAMMA or
  plain Anomaly, only a dialog function.
- **Consequence:** the engine takes 2000 goodwill from every mate of a neutral victim. `forgive_unseen_kill` (589-610) has no
  case for him, so faction goodwill and reputation are spared, but the group stays hostile for good (mate at -2000 after
  120 s). In disguise the loss is not recorded either (617).
- **Fix:** for an unseen kill without a case, give each living mate the engine's kill loss back, by the victim's relation at
  death. For the disguise rule, use the current disguise when no hit was noted for the victim.
- **Same rule broken:** a mate who comes online after the first hit keeps the kill loss (finding 11); neutral mates of a
  victim who alone was hostile (finding 12).

### 2. Medium: the weapon is away, but the accident is not forgiven (reproduced; source)

- **Trigger:** holster and open the inventory before the animation ends, or unequip the weapon inside the inventory.
- **Cause:** the engine reports empty hands once (`Inventory.cpp:890`). The handler drops that event while a window is open
  (660), and closing the window sends no other.
- **Consequence:** the group stays hostile unless the player draws and holsters again within the time limit.
- **Same cause:** a grenade or late bullet that hits after the weapon is already away.
- **Fix:** when no window is open and the hands have stayed empty about 1 s, run the same forgiving code from
  `actor_on_update`. The wait is needed because dialogs give the weapon back after closing.

### 3. Medium, needs a decision: a kill costs everything because an earlier hit on a comrade was seen (reproduced)

- **Trigger:** a hit on one member is seen, but the group stays or becomes friendly again (high standing, or the truce of
  Stealth Overhaul Reworked). Later on the same visit another member is killed with no witness.
- **Consequence:** GAMMA's full penalty. If the group is still hostile, the same kill costs nothing.
- **Cause:** 401, `wound.seen = wound.seen or case.seen`.
- **Fix:** let only this victim's own hits and death decide about his kill. The unit test "the record stays while one of the
  old group lives" expects the present behaviour.

### 4. Medium, rare: unseen kills can pay out reputation that was never lost (reproduced)

- **Trigger:** the victim's personal goodwill is at or reaches -3000 while he is still not hostile (very high standing with
  that faction), and he is hit by buckshot or a burst.
- **Consequence:** each pellet counts as a penalty, the engine took one: 350 lost, 2800 given back for 8 pellets.
- **Cause:** `settle_wound` (354-360) guesses the loss from goodwill.
- **Fix:** note the reputation at the hit and count the loss only if it really dropped; settle when the 1 s check closes.
  This also covers two smaller miscounts of 350: two members hit within one second, and goodwill gained between hit and death.

### Low

| # | Where | What happens | Shown | Fix |
|---|---|---|---|---|
| 5 | 365 | Loud shot at a hostile NPC, then a silent finish: the loud shot is forgotten, a comrade in earshot is no witness | reproduced | don't overwrite a noted loud shot |
| 6 | 381, 585 | Second member hit within 1 s of the first (or of a forgiven kill): no witness check for that hit; the check at the kill still runs | reproduced | also check at the first hit on each victim |
| 7 | 539 | Accident message can be missing, or shown when nothing was given back | reproduced | look at all members |
| 8 | 409 | Anomaly's "Silent kills" on (off by default): its fake hit counts as the player's, so holstering forgives whoever found the body | reproduced | ignore hits with power 0 and no weapon |
| 9 | 261, 536 | A new NPC with a reused id can't have an accident forgiven; a member who came later lets the group be forgiven twice | reproduced | store the section; refuse if any member was forgiven |
| 10 | 242 | Squad gets a new group key within the 30 s: hits are miscounted, or a foreign group joins the accident | reproduced | find accidents by member first |
| 11 | 189, 221 | A mate who goes offline or comes online within that second keeps his loss | reproduced | read offline members too; finding 1 covers the rest |
| 12 | 371 | Only the victim was hostile: his neutral mates keep the losses (-400 after 3 hits and the kill) | reproduced | start a case when a mate is not hostile |
| 13 | 606 | Near the lowest reputation an unseen kill can give up to a few hundred too much | reproduced | give nothing for a hit that ended at the floor |
| 14 | 218 | Hit in disguise, truce by another mod, later an open attack, then travel: the open attack is forgiven too | reproduced | lower the entry when goodwill came back |
| 15 | 607 | An unseen kill can show "reputation decreased" and at once "increased" | reproduced | accept; readme line |
| 16 | 589 | "Dynamic faction relations" on (off by default): changed faction relations are not undone | source | readme line |

### Readme wording

- "when you fire without a silencer": only shots that hit someone count (decision).
- "24 game hours after your last attack": only attacks that cost goodwill restart the count (decision).

## Stealth Overhaul Reworked

Its `stealth_blame.script` also gives goodwill back on holstering. No double return in either callback order, and hostility it
forces inside an open check is neither recorded nor softened. Real clashes: findings 1, 3 and 14, and the known gap about
a bleeding victim (a mate accuses the player, then the victim dies unseen: the group is calm again). By reading: its
messages can say "will not forgive you" after we have forgiven.

## Decisions for Expand

1. Finding 3: should an unseen kill be free although an earlier hit on a comrade was seen? Recommended: yes.

## Order of work

1, 2, 4 and 3 (after the decision), each with a failing offline test first. 5, 7 and 8 are one or two lines each and can go
along. The other Low ones become known limits.

## Coverage gaps

- In game: nothing. Still open: whether NPCs stop fighting after the goodwill returns in all cases; how the 3D PDA reports
  empty hands when it closes (matters for finding 2).
- Most other installed hit and death handlers were only seen in the index. Newest engine and Quark sources not read.
- Checks run: offline tests 52/52; mod-check 0 errors, 0 warnings; English and Russian text ids match.
