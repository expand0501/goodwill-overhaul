# Changelog

## 0.3.1-test5 (2026-12-30)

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

## 0.3.0 (2026-12-29)

- Changed: disguise grudges end 24 game hours after your last attack in disguise, once you are on another map (before:
  as soon as you left). New MCM slider, 0 to 72 hours.
- New: optional messages for a forgiven accident and ended disguise grudges (MCM, off by default).
- Changed: the "shots are heard" switch is gone; hearing distance 0 does the same.

## 0.2.3 (2026-12-25)

- Fixed: a second unseen kill in a group also forgave what had made the group hostile since the first one, e.g. being caught
  at the body.
- Fixed: when a victim bled out, comrades near you at that moment "heard" the old shot. The place of the shot counts now, and
  a shot forgiven as an accident is no longer heard.

## 0.2.2 (2026-12-25)

- Fixed: a squad that came to a place where another one had been killed in sight inherited its record: unseen kills counted
  as seen, and accidents were not forgiven.
- Fixed: when a victim bled out unseen after the group had forgiven the accident, the group turned hostile again.
- Fixed: a new NPC with the id of a dead victim could keep a group hostile.

## 0.2.1 (2026-12-24)

- Fixed: an unseen kill of a surrendered, wounded NPC cost 25 reputation.
- Fixed: losses were not given back when the victim's squad had moved to another area between the hit and the kill.
- Fixed: at the lowest reputation an unseen kill raised it.

## 0.2.0 (2026-12-24)

- New: a kill that no comrade of the victim saw or heard costs no goodwill, faction goodwill or reputation. MCM: on/off,
  hearing on/off, hearing distance.
- Fixed: after an accident that could no longer be forgiven (a kill, too many hits) the mod went on reading all NPCs'
  goodwill during the fight, about once per second.

## 0.1.0 (2026-12-24)

- First version: accidental hits are forgiven when the weapon is put away in time; grudges earned in disguise end when
  the player leaves the map; MCM settings for both.
