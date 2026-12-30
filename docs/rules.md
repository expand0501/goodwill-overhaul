# What must always be true

## Disguise losses

| State | Saved in | Leaves it by |
|---|---|---|
| on this map | `ledger.npc`, `ledger.last` | leaving the map (to pending; dropped if exposed with `expose_keeps`, or `disguise` off); the NPC's death |
| pending for a map left | `pending[map]` | `disguise_hours` passed since `last` and the player elsewhere (given back, entry gone); the NPC's death |

- A later visit adds to the pending entry and restarts its count only if something was lost on that visit.
- Exposure drops only the visit on which the cover was blown.
- Goodwill is never raised above its value before the first recorded loss.
- `disguise` off: pending entries are kept and not given back.

## Unseen kills and accidents

- Every unseen kill credited to the player gives the engine's kill loss back to all living mates, also without a hit before
  it. A hostile victim's small loss stays | `forgive_kill`, `forgive_group` | review 0.3.0, finding 1
- While an accident is open, empty hands (or `wd_emptyhands`) with no window open forgive it, whichever came first | `actor_on_changed_slot`, `check_hands` |
  review 0.3.0, finding 2
- Only reputation the engine really took is given back | `settle_wounds`, `statistic_loss` | review 0.3.0, finding 4
- Only the victim's own hits and death decide whether his kill was seen; what a seen attack cost the group stays lost |
  `note_attack`, `forgive_unseen_kill` | review 0.3.0, finding 3
- A hostility value below the engine's floor (-3000) was forced by a script and is never recorded or softened | `close_check`,
  `forgive` | design (gaps: `CLAUDE.md`)
