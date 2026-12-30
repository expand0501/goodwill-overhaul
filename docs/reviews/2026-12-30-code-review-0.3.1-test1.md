# Code review: Second Chance 0.3.1-test1

Second Chance 0.3.1-test1 (`04d19ec`), 2026-12-30. Installed build: MO2 profile `Claude Test`; base GAMMA: `gamma-dev2`;
plain Anomaly 1.5.3; engine: `xray-monolith-baseline`. Second full review: both scripts, MCM page, texts, readmes. One finder run
without the earlier findings, one disprover run, its probes rerun afterwards. Nothing was run in game. No mod file was changed.

Status, 0.3.1-test2: 1 to 8 fixed; finding 1 strict, ladders and item use left as they are with a readme line (Expand, 2026-12-30).
Known limits: 9, 10.

**Verdict: fix, then check.** No High. One Medium that depends on a decision, 9 Low; all need an unusual course of events.
The fixes of 0.3.1 did what they should. "Reproduced" = in the offline goodwill model or the fake game. Line numbers:
`second_chance.script`.

## Findings

### 1. Medium, needs a decision: a seen attack on a comrade still spoils another victim's unseen kill (reproduced)

- **Trigger:** A is hit unseen and lives; comrade B is then hit or killed in sight; A dies unseen.
- **Consequence:** A's kill costs no reputation or faction goodwill, but the group keeps the 2000 goodwill A's attack cost: it ends
  at -2200, and without B's hit at 0. The same happens to a give-back that waits for a wounded member.
- **Cause:** `seen` is kept for the whole group (404-407, 600, 640, 650).
- **Rule:** "Only the victim's own hits and death decide about his kill" (2026-12-29). The code follows its comment "the losses so
  far stay" instead.
- **Fix, if the strict rule stands:** at a seen attack lower each noted value by what that attack cost, instead of the flag for
  the group (`note_attack`). Side effect: a camp that saw B being shot can turn neutral again when A dies, because B's hit cost
  a hostile group only 100.

### Low

| # | Where | What happens | Fix |
|---|---|---|---|
| 2 | 632-654, 696 | Group still neutral in spite of an older disguise grudge; another member is hit and killed unseen within 1 s: part of the older grudge never ends (-1000 instead of 0) | `close_check()` before the give-back, after `note_disguised_kill` (tried in a probe: 0); 696 by reading |
| 3 | 733-749 | Hands already empty at the hit, or emptied behind a window: they must be empty about 1 s before the time limit ends, and time in the window counts | judge the limit by the moment the hands became empty |
| 4 | 199 | Reputation rises by 10 to 100 within the second after the hit (a hostile dies, help in a fight): the 350 lost for the hit does not come back | accept a drop of at least half the penalty; settle also before a companion's kill is charged |
| 5 | 680-682, 556 | A member killed before the accident starts (takedown without a hit; a hostile group calmed since; a forgiven victim who bleeds out): the next accident is forgiven although one of the group is dead | note the killed member for the group at the kill |
| 6 | 661 | Hit in disguise, later a takedown without a hit and without the disguise: the kill counts as disguised; also the other way round | keep section and time with the note |
| 7 | 313 | A loud shot at an NPC is remembered without a time limit: a quiet kill of him an hour later counts as heard near the old place | forget it after about a minute |
| 8 | 282, 313, 335, 661 | An NPC that gets the id of a gone one inherits his notes. 282 is the earlier finding 9 | one helper that compares id and section |
| 9 | 465 | A disguised kill whose reputation loss itself tips the victim to hostile is recorded as 100 instead of 2000 | known limit |
| 10 | 845 | Accidents switched off and on after a kill, or a higher hit limit set after going over it: forgiven, in the second case partly | known limit |

All reproduced, except line 696 in finding 2.

## Decisions for Expand

1. Finding 1: does a seen attack on a comrade leave the unseen victim's cost free (strict), or does everything lost so far stay
   (as now, the readme says so then)? Recommended: strict, it is the rule already chosen.
2. Climbing a ladder and using an item with an animation also empty the hands, so they forgive an accident; entering a vehicle does
   after about 1 s. Allowed by the present rule. Recommended: leave it and say so in the readme.

## Refuted or already known

- Refuted: a kill reported twice (no sender found; not every installed mod searched), a hit cancelled by another mod, loading
  a save as a way to be forgiven, `unseen` switched off and on.
- Stealth Overhaul Reworked: no loss is returned twice and no return is undone, in both callback orders, takedown and late
  holstering included (fake game).
- Known from 0.3.0, not repeated: dynamic faction relations (16), a comrade who goes offline within the second (11).
- Known gap, a little wider: hostility of -5000 set by a script can look ordinary when faction goodwill and relation together are
  -2000 or lower.

## Order of work

2, 3, 4, 5, then the helper for 6 to 8, each with a failing offline test first; 1 after the decision.

## Coverage gaps

- In game: nothing in this review. Most other installed hit and death handlers were only seen in the index.
- Checks run: offline tests 62/62; mod-check 0 errors, 0 warnings; English and Russian text ids match; texts read in both languages.
