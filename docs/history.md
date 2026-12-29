# History

## 0.3.0: game run 20261229-145115 (2026-12-29)

Profile `Claude Test` (live link), Quark, save `claude_test`, suite `sc`, disguise faked, script hits.

- Runner verdicts FAIL for `forgiven` and `recorded`: the test did not capture the mod's log lines (fixed in the suite
  afterwards, not rerun). The game log of that run shows the lines: accident forgiven and given back; loss recorded in
  disguise; kept over save and load; "grudges wait 24 game hours"; given back to the offline NPCs after the hours.
- Passed checks: goodwill back (both rules), both messages sent, still lost after load, not given back early.
- NPCs were calm no later than about 6 s after holstering (not measured more exactly).
- Not tested: how the messages look, sleeping through the hours, unseen kills, real shots and a real disguise.
