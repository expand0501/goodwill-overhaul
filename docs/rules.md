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
