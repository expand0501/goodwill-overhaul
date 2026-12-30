# Game facts

Read in the source 2026-12-29, unless noted. Older facts: `notes.md`. Engine = `xray-monolith-baseline\src\xrGame`.

- The engine registers one ATTACK per second per attacker, across all victims | `relation_registry_actions.cpp:122` | engine
- KILL takes goodwill from the victim's whole group except him, also when no hit came before (`npc:kill(actor)`) |
  `relation_registry_actions.cpp:215-272` | engine
- Relation = personal goodwill + reputation bonus (up to 500) + rank bonus (up to 800) + faction goodwill + faction relation, so
  -2000 or even -3000 can leave an NPC neutral | `relation_registry_inline.h:69-93`, `game_relations.ltx:93-116` | engine, GAMMA
- The engine's own reputation change is not clamped; `game_statistics` clamps to +-4000 at its next change |
  `InventoryOwner.cpp:493`, `game_statistics.script:295-305` | engine, anomaly-1.5.3
- `actor_on_changed_slot` comes once per change, after the item is hidden; closing a window sends none | `Inventory.cpp:890` | engine
- All squads at one smart terrain share team, squad number and group 1 | `sim_board.script:270-281` | anomaly-1.5.3
- Stealth Overhaul Reworked's takedown kills with `kill(db.actor)` and sends no hit | `stealth_takedown.script:176` | installed
- `gameplay_silent_kills` sends a fake hit with power 0 and weapon id 0 in the player's name when a body is found |
  `gameplay_silent_kills.script:148` | anomaly-1.5.3
- Wearable Devices activates its item `wd_emptyhands` (slot 15) once the hands are empty, so `active_item()` is not nil then |
  `wd_hands_empty.script:134-160` | installed, seen in game 2026-12-30
- Help in a fight (+50 or +100 reputation) is given inside the player's ATTACK, before the penalty, only if the victim hit someone within
  the last 0.2 s | `relation_registry_actions.cpp:127-139`, `game_relations.ltx:245` | engine, anomaly-1.5.3, 2026-12-30
- Ladder, `hide_weapon()` and `activate_slot(0)` send `actor_on_changed_slot` with nil; entering a vehicle does not |
  `Actor_Movement.cpp:160`, `Inventory.cpp:890, 1535`, `Actor.cpp:1499` | engine, 2026-12-30
- `xr_motivator` sends the death callback once, then unhooks it | `xr_motivator.script:396-400` | anomaly-1.5.3, 2026-12-30
- Loading activates the saved slot on the first update | `bind_stalker.script:228` | anomaly-1.5.3, 2026-12-30
- The id of a removed object can be used again soon after | `id_generator.h:89-138` | engine, 2026-12-30
- `force_set_goodwill(v)` stores v minus faction goodwill and relation: with these at -2000, -5000 is stored as -3000 |
  `relation_registry.cpp:161-179` | engine, 2026-12-30
