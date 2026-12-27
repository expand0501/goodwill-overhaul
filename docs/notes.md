# Technical notes

Engine: `reference\repos\xray-monolith-baseline\src\xrGame`, read 2026-12-24.

- `relation_registry_actions.cpp`, `Action`: ATTACK changes the personal goodwill of every member of the victim's
  team / squad / group; the engine registers at most one attack per `min_attack_delta_time` (1 s). KILL does the same
  without the victim. Penalty by relation (`game_relations.ltx`, `[action_points]`): neutral / friend -2000, enemy -100;
  an attack on an NPC already fighting an enemy of the player costs 1.
- Order for a hit: `npc_on_before_hit` (`ai_stalker_fire.cpp`), then ATTACK (`entity_alive.cpp`, `Hit`), same call.
- Order for a death: KILL, then the death callback (`entity_alive.cpp`, `Die`). Death arrives as an event after the hit.
  The victim's own goodwill is not changed by KILL, so its relation in the callback is the one the penalty used.
- A hit that kills registers no ATTACK (`g_Alive()` is health > 0, checked after the hit): no first-hit penalty then.
- ATTACK also takes reputation (`free_*_attack_reputation`, neutral -350, friend -500).
- `npc:see(obj)` = visual memory flag (`visible_now`), kept for a short time after losing sight; works for a dead `obj`.
- `axr_main.make_callback` (modded exes) runs handlers in the order they were registered; scripts register in file name
  order. So `grok_killing_friends_reduces_goodwill`, `game_statistics` and `gameplay_silent_kills` run before us. `grok_bo`
  runs after us: 3DSS for GAMMA (`z_3dss_silencer_grok_bo_patch.script`, in GAMMA and in Expand's build) registers it again.
- GAMMA's `grok_bo.script` takes the health of a shot NPC itself, inside `npc_on_before_hit`. If it ran
  before us, `npc:alive()` would be false in our handler after a killing shot; the script works in both orders. The engine sends that callback only for NPCs that were alive when hit.
- `npc_on_death_callback` is sent only when the killer is a stalker or a monster (`xr_motivator.script`).
- A squad gets another group key when it moves to another smart terrain (`sim_board.script`, `setup_squad_and_group`).
  The squad number belongs to the smart terrain and the group is always 1, so a later squad there gets the same key.
- Personal goodwill is clamped to `personal_goodwill_limits` (-3000, 2000), but not by `force_set_goodwill`. A value
  below the limit was therefore forced by a script, e.g. -5000 in `dialogs_agr_u.script`.
- `force_set_goodwill(sum)` stores `sum - faction goodwill - faction relation`; `get_general_goodwill_between` returns
  the same sum, so sum + n adds exactly n to the personal part. Works for offline NPCs.
- The registry entry of an NPC is cleared when its server object is removed (`alife_monster_abstract.cpp`).
- `actor_on_changed_slot(new_slot, new_obj, prev_slot, prev_obj)` (modded exes, `callbacks_gameobject.script`; engine:
  `Inventory.cpp`): sent once the old item is hidden; `new_obj` is nil when the hands are empty. An inventory or dialog
  that hides the weapon may send it too, hence the `Check_UI()` test.
