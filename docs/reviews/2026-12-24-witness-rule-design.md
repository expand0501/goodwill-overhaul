# Design review: witness rule (planned 0.2.0)

Status, 0.2.0: time to silence witnesses dropped by Expand (losses stay at once), so 3, 7 and 10 no longer apply as written.
1, 2, 4, 5, 6 and 8 are fixed in 0.2.0. 9 decided: companions' kills stay as they are.

Second Chance 0.1.0 (`bb1faed`), 2026-12-24. Profile checked: `Claude Test`; GAMMA files compared in `gamma-main` and
`gamma-dev2` (identical). Partial review: the planned witness rule and the 0.1.0 code it builds on. By reading only;
no 0.2.0 code exists and nothing was run in game.

Verdict: the idea holds, the plan as first described does not. Fix 1-5 in the design before writing code.

## Must be fixed in the design

1. **0.1.0 already runs passes during some shootouts (verified).** `second_chance.script`, `accident_of`: an accident
   with a kill (`acc.dead`) never expires and is still returned for every later hit on that group. `npc_on_before_hit`
   then calls `open_check`, a pass over all online stalkers, about once per second of hits on that group, for the rest
   of the map visit. Before a kill the same happens for up to `holster_time`, also after `max_hits` is exceeded.
   Trigger: shoot a neutral, kill one of his group, fight the rest. It contradicts "an ordinary shootout costs none".
   Fix: keep the entry as a marker, but return nil (no pass) once the group died or `max_hits` is exceeded.
   Check: offline test counting passes for hits after a kill; expected 0.
2. **Callback order is undefined (wrong, corrected 2026-12-24: the modded exes use registration order; the fix still
   holds).** `axr_main.make_callback` walks a table with `pairs`. The plan cannot rely
   on running before or after GAMMA's kill penalty. Replacing the global `relation_kill_check` later does nothing,
   because the function value is already registered. Fix: on `actor_on_first_update`, unregister the original once
   and register a wrapper that measures the faction goodwill and reputation around the original call.
   Fallback when the GAMMA script is missing: no faction part.
3. **GAMMA's penalty can't be delayed 15 s (verified).** It reads the victim and killer objects and
   `is_enemy_fighting_actor`; by then the victim can be released and the state changed. Fix: no witness = don't call the
   original; witnesses = call it at once, keep the measured difference, give that back if all witnesses die.
   Consequence: with witnesses the "goodwill loss" message appears even if the loss is returned later.
4. **"Hostile" must not decide the amounts (verified).** After the first hit the victim's whole group is hostile, so its
   other members would be treated as "hostile, 10 goodwill". GAMMA goes by faction relation and whether that NPC was
   fighting the player: the loss can be 140 goodwill and 300 reputation. Fix: always return the measured difference.
5. **Two or three rules can give back the same loss (inference from the code).** Accident, disguise and witness rule
   would each record the same personal goodwill. `amount_to_restore` stops a total above the old value, but a rule can
   still give back what another decided to keep (exposed in disguise, for example). Fix: one record per loss; when the
   witness rule returns it, subtract it from the other records, as `forgive_accident` does for the disguise.

## Should be fixed

6. **Reputation has two more sources (verified).** The engine takes 350 / 500 on the first hit on a neutral / friend
   (`free_*_attack_reputation`), and `game_statistics` 75 / 100 per kill. The second is a separate callback. Fix: read the
   reputation before the hit and at the death for the first; take the second from `actor_statistics`.
7. **Killing witnesses costs calmed squadmates again (verified).** Each engine attack on a hostile group member takes
   100 from every member. Fix: one case per group; its record keeps collecting until the case closes.
8. **Cancelled hits (verified).** Anomaly's silent kills (on in Expand's settings, off in base GAMMA) cancel the hit and
   kill with the weapon as killer. A case opened for that hit would never close. Fix: any death of the victim, whoever
   the killer, closes the case; there is nothing to return then.
9. **Kills by companions (verified).** GAMMA charges the player for them too; the plan didn't mention them. Needs a
   decision; suggestion: leave them as they are.
10. **Save, load, map change (design gap).** Open cases need: ids with sections, remaining time instead of `time_global()`,
    recorded losses. A witness that goes offline counts as having told. Map change closes all cases as told.

## Accepted limits

- `see()` reads the AI's vision memory: an NPC still counts as seeing for a short time after losing sight (verified).
- The 50 m hearing check ignores walls. Use the hit's `weapon_id` for the silencer test, not the item in hand; no
  weapon found (grenade) = loud.
- Other mods judge kills on their own (Contract on Your Head has its own witness rule; Z.H.O.P.A. revenge). Not covered.
- Unknown until tested: how fast calmed NPCs stop fighting (same open item as 0.1.0).

## Cost after the fixes (estimate, not measured)

Hit on a hostile NPC: a few table and relation reads. One pass on the first hit on a non-hostile NPC and one per kill,
on the next frame, shared by kills of the same frame. Disguised hits keep the 0.1.0 pass (at most about one per second).

## Order of work

1, then 2-4 together, 5 and 7, 6, 8, 10; 9 after the decision. Offline tests for each; then the 0.1.0 game test and
timing in the debug log.
