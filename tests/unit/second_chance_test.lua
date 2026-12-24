-- Plays disguised hits, kills, exposure, saves and map changes against a small model of the engine's goodwill rules.
local T = require("harness")

local function world(o)
	o = o or {}
	local w = { cb = {}, npc = {}, disguised = true, level = "l01", time = 100000, ui = false, timer = nil, reads = 0, faction = o.faction or 0 }
	local relation = { enemy = 2, neutral = 1, friend = 0 }
	local mt = {}
	local actor = { id = function() return 0 end }
	w.db = { actor = actor, storage = {}, OnlineStalkers = {} }
	local function clamp(v) return math.max(-3000, math.min(2000, v)) end
	function w.add(id, group, good)
		local n = { gid = id, g = group, good = good or 0, live = true, sec = "sim_" .. id }
		n.id = function() return id end
		n.name = function() return "npc" .. id end
		n.section = function() return n.sec end
		n.section_name = n.section
		n.team = function() return 1 end
		n.squad = function() return 5 end
		n.group = function() return n.g end
		n.alive = function() return n.live end
		n.goodwill = function() w.reads = w.reads + 1 return n.good end
		n.relation = function() return n.good + w.faction <= -1000 and relation.enemy or relation.neutral end
		n.community = function() return "dolg" end
		n.force_set_goodwill = function(_, v) n.good = v - w.faction end
		w.npc[id] = n
		w.db.storage[id] = { object = n }
		w.db.OnlineStalkers[#w.db.OnlineStalkers + 1] = id
		return n
	end
	local function punish(n, d, skip)
		for _, m in pairs(w.npc) do
			if m.g == n.g and m.live and m ~= skip then m.good = clamp(m.good + d) end
		end
	end
	local gd = { is_actor_disguised = function() return w.disguised end, expose_actor = function() w.disguised = nil end }
	w.gd = gd
	w.cfg = o.cfg or {}
	w.env = T.load_script("second_chance", {
		db = w.db, AC_ID = 0, game_object = relation, gameplay_disguise = gd, printf = function() end,
		time_global = function() return w.time end, Check_UI = function() return w.ui end,
		IsStalker = function() return true end, level = { name = function() return w.level end },
		ui_mcm = { get = function(p) return w.cfg[p:match("/(.+)")] end },
		ini_sys = { r_float_ex = function(_, _, k) return k == "enemy_kill_goodwill" and -100 or -2000 end,
			r_string_ex = function() return "-3000, 2000" end },
		-- counts like the event queue of _g.script, including its double count when an event removes itself
		CreateTimeEvent = function(_, _, _, f)
			w.size = w.size or 0
			if not w.timer then w.timer = f w.size = w.size + 1 end
		end,
		RemoveTimeEvent = function() if w.timer then w.timer = nil w.size = w.size - 1 end end,
		alife = function() return { object = function(_, id) return w.npc[id] end,
			actor = function() return { community = function() return "actor_killer" end } end } end,
		relation_registry = {
			get_general_goodwill_between = function(id) return w.npc[id].good + w.faction end,
			community_goodwill = function() return w.faction end, community_relation = function() return 0 end },
		RegisterScriptCallback = function(n, f) w.cb[n] = f end,
	})
	w.env.on_game_start()
	w.cb.actor_on_first_update()
	function w.hit(id)
		local n = w.npc[id]
		w.cb.npc_on_before_hit(n, { draftsman = actor })
		punish(n, n.relation() == relation.enemy and -100 or -2000)
	end
	function w.kill(id)
		local n = w.npc[id]
		n.live = false
		punish(n, n.relation() == relation.enemy and -100 or -2000, n)
		w.cb.npc_on_death_callback(n, actor)
	end
	function w.holster() w.cb.actor_on_changed_slot(0, nil) end
	function w.wait(ms) w.time = w.time + ms end
	function w.tick()
		if not w.size then return end
		if w.timer and w.timer() == true then w.timer = nil w.size = w.size - 1 end
		if w.size == 0 then w.timer = nil w.size = nil end
	end
	function w.reload()
		local m = {}
		w.cb.save_state(m)
		w.cb.load_state(m)
	end
	function w.travel(to)
		w.reload()
		w.level = to
		w.cb.actor_on_first_update()
	end
	return w
end

T.test("a disguised hit is forgiven for the whole group after leaving", function()
	local w = world()
	w.add(1, 1) w.add(2, 1, 300) w.add(3, 2)
	w.hit(1) w.tick()
	T.eq(w.npc[2].good, -1700)
	w.reload() w.cb.actor_on_first_update()
	T.eq(w.npc[1].good, -2000, "same map after a reload")
	w.travel("l02")
	T.eq(w.npc[1].good, 0) T.eq(w.npc[2].good, 300) T.eq(w.npc[3].good, 0)
	w.travel("l01") w.travel("l02")
	T.eq(w.npc[1].good, 0, "given back only once")
end)

T.test("faction goodwill does not change the amount", function()
	local w = world({ faction = -140 })
	w.add(1, 1, 50) w.hit(1) w.tick() w.travel("l02")
	T.eq(w.npc[1].good, 50)
end)

T.test("one-shot kill inside a check and bleeding out later", function()
	local w = world()
	w.add(1, 1) w.add(2, 1) w.add(3, 1)
	w.hit(1) w.kill(1) w.tick()
	T.eq(w.npc[2].good, -2100)
	w.hit(2) w.tick() w.kill(2)
	T.eq(w.npc[3].good, -2300)
	w.travel("l02")
	T.eq(w.npc[3].good, 0)
	T.eq(w.npc[1].good, -2000, "dead NPCs are left alone")
end)

T.test("undisguised hits are never forgiven, also inside an open check", function()
	local w = world()
	w.add(1, 1) w.add(2, 2)
	w.hit(1) w.disguised = false w.hit(2) w.hit(1) w.tick() w.travel("l02")
	T.eq(w.npc[1].good, -100) T.eq(w.npc[2].good, -2000)
end)

T.test("exposure keeps grudges with the switch on, not with it off", function()
	for _, keeps in ipairs({ true, false }) do
		local w = world({ cfg = { expose_keeps = keeps } })
		w.add(1, 1)
		w.hit(1) w.gd.expose_actor() w.hit(1) w.tick() w.travel("l02")
		T.eq(w.npc[1].good, keeps and -2100 or -100)
	end
end)

T.test("exposure only counts for that visit", function()
	local w = world()
	w.add(1, 1) w.gd.expose_actor() w.travel("l02")
	w.disguised = true
	w.hit(1) w.tick() w.travel("l01")
	T.eq(w.npc[1].good, 0)
end)

T.test("hostility set by scripts stays", function()
	local w = world()
	w.add(1, 1) w.add(2, 1) w.add(3, 2)
	w.hit(1) w.npc[2].good = -5000 w.npc[3].good = -2500 w.tick()
	w.travel("l02")
	T.eq(w.npc[1].good, 0) T.eq(w.npc[2].good, -5000) T.eq(w.npc[3].good, -2500)
end)

T.test("never above the value before the hit", function()
	local w = world()
	w.add(1, 1, 100) w.hit(1) w.tick()
	w.npc[1].good = 0 w.travel("l02") T.eq(w.npc[1].good, 100, "reset by another mod")
	w.hit(1) w.tick() w.npc[1].good = 1000 w.travel("l01") T.eq(w.npc[1].good, 1000, "raised by a quest")
end)

T.test("saving and leaving close an open check", function()
	local w = world()
	w.add(1, 1) w.hit(1) w.travel("l02")
	T.eq(w.npc[1].good, 0) T.eq(w.timer, nil)
end)

T.test("mod off: nothing read, recorded or forgiven", function()
	local w = world({ cfg = { accidents = false, disguise = false } })
	w.add(1, 1) w.hit(1) w.tick() w.travel("l02")
	T.eq(w.reads, 0) T.eq(w.npc[1].good, -2000)
end)

T.test("a burst reads all stalkers once and the hit group once more", function()
	local w = world()
	for i = 1, 10 do w.add(i, i) end
	for _ = 1, 20 do w.hit(1) end
	w.tick()
	T.eq(w.reads, 11)
end)

T.test("an NPC that got another's id is left alone; old saves load", function()
	local w = world()
	w.add(1, 1) w.hit(1) w.tick() w.npc[1].sec = "other" w.travel("l02")
	T.eq(w.npc[1].good, -2000)
	w.cb.load_state({}) w.cb.actor_on_first_update()
end)

local function plain(cfg)
	local w = world({ cfg = cfg })
	w.disguised = false
	w.add(1, 1) w.add(2, 1, 300) w.add(3, 2)
	return w
end

T.test("accident: weapon put away in time", function()
	local w = plain()
	w.hit(1) w.wait(1000) w.hit(1) w.holster()
	T.eq(w.npc[1].good, 0) T.eq(w.npc[2].good, 300) T.eq(w.npc[3].good, 0)
end)

T.test("accident: too late, too many hits, a kill, UI open, switch off", function()
	local w = plain() w.hit(1) w.wait(30001) w.holster() T.eq(w.npc[1].good, -2000, "late")
	w = plain() for _ = 1, 4 do w.hit(1) w.wait(100) end w.holster() T.ok(w.npc[1].good < -2000, "4 hits")
	w = plain() w.hit(1) w.kill(1) w.holster() T.ok(w.npc[2].good < -1000, "kill")
	w = plain() w.hit(1) w.ui = true w.holster() T.eq(w.npc[1].good, -2000, "inventory")
	w.ui = false w.holster() T.eq(w.npc[1].good, 0, "after the inventory")
	w = plain({ accidents = false }) w.hit(1) w.holster() T.eq(w.npc[1].good, -2000, "off") T.eq(w.reads, 0)
end)

T.test("accident: buckshot is one hit", function()
	local w = plain()
	for _ = 1, 8 do w.hit(1) w.wait(1) end
	w.holster()
	T.eq(w.npc[1].good, 0)
end)

T.test("accident: once per group and visit, again on the next visit", function()
	local w = plain()
	w.hit(1) w.holster() w.hit(1) w.holster()
	T.eq(w.npc[1].good, -2000)
	w.hit(3) w.holster() T.eq(w.npc[3].good, 0, "another group")
	w.travel("l02") w.hit(3) w.holster()
	T.eq(w.npc[3].good, 0)
end)

T.test("accident: a hit that made nobody hostile does not use up the chance", function()
	local w = plain()
	w.cb.npc_on_before_hit(w.npc[1], { draftsman = w.db.actor }) w.npc[1].good = -1 w.holster()
	T.eq(w.npc[1].good, 0)
	w.hit(1) w.holster() T.eq(w.npc[1].good, 0)
end)

T.test("accident: hitting an enemy starts none and reads nothing", function()
	local w = plain()
	w.npc[1].good = -2500
	w.hit(1) w.holster()
	T.eq(w.npc[1].good, -2600) T.eq(w.reads, 0)
end)

T.test("accident: survives a save, with its age", function()
	local w = plain() w.hit(1) w.wait(10000) w.reload() w.holster() T.eq(w.npc[1].good, 0)
	w = plain() w.hit(1) w.wait(20000) w.reload() w.wait(11000) w.holster() T.eq(w.npc[1].good, -2000)
end)

T.test("accident in disguise: forgiven once, and not again on leaving", function()
	local w = plain() w.disguised = true
	w.hit(1) w.gd.expose_actor() w.holster()
	T.eq(w.npc[1].good, 0, "exposure does not matter")
	w = plain({ expose_keeps = false }) w.disguised = true
	w.hit(1) w.holster() w.hit(1) w.tick() w.npc[1].good = -3000 w.travel("l02")
	T.eq(w.npc[1].good, -1000, "only the second loss is given back")
end)

T.test("accident without disguise is not forgiven by leaving", function()
	local w = plain() w.hit(1) w.tick() w.travel("l02") w.holster()
	T.eq(w.npc[1].good, -2000)
end)

T.test("hostility a script sets after the loss was recorded stays", function()
	local w = plain() w.disguised = true
	w.hit(1) w.tick() w.npc[1].good = -5000 w.holster()
	T.eq(w.npc[1].good, -5000, "holster") T.eq(w.npc[2].good, 300, "the rest is forgiven")
	w = plain({ accidents = false }) w.disguised = true
	w.hit(1) w.tick() w.npc[1].good = -5000 w.travel("l02")
	T.eq(w.npc[1].good, -5000, "leaving")
end)

T.test("every check gets its timer, not only the first", function()
	local w = plain({ accidents = false }) w.disguised = true
	for i = 1, 3 do
		w.hit(1) w.tick()
		T.eq(w.size, nil, "event queue empty after check " .. i)
	end
	w.hit(1)
	T.eq(w.size, 1, "one event pending")
end)

T.test("bleeding out counts by the disguise worn for the hit", function()
	local w = plain({ accidents = false })
	w.hit(1) w.tick() w.disguised = true w.reload() w.kill(1) w.travel("l02")
	T.eq(w.npc[2].good, -1800, "openly shot: nothing forgiven")
	w = plain({ accidents = false }) w.disguised = true
	w.hit(1) w.tick() w.disguised = false w.reload() w.kill(1) w.travel("l02")
	T.eq(w.npc[2].good, 300, "shot in disguise: forgiven")
end)

return T.run()
