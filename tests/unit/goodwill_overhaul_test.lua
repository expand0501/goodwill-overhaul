-- Plays disguised hits, kills, exposure, saves and map changes against a small model of the engine's goodwill rules.
local T = require("harness")

local function world(o)
	o = o or {}
	local w = { rep = 0, tax = 0, objects = {}, cb = {}, npc = {}, disguised = true, level = "l01", time = 100000, held = true, ui = false, timer = nil, reads = 0, faction = o.faction or 0 }
	local relation = { enemy = 2, neutral = 1, friend = 0 }
	local mt = {}
	local function at(x) return { x = x, distance_to_sqr = function(_, p) return (x - p.x) ^ 2 end } end
	local actor = { id = function() return 0 end, character_community = function() return "stalker" end, character_reputation = function() return w.floor and -4000 or w.rep end, position = function() return at(w.x or 0) end,
		active_item = function() return w.held and { section = function() return w.held == true and "wpn_pm" or w.held end } or nil end }
	w.db = { actor = actor, storage = {}, OnlineStalkers = {} }
	local function clamp(v) return math.max(-3000, math.min(2000, v)) end
	function w.add(id, group, good)
		local n = { gid = id, g = group, good = good or 0, live = true, sec = "sim_" .. id, bleeding = 0 }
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
		n.comm = "dolg"
		n.community = function() return n.comm end
		n.character_community = n.community
		n.x = 500
		n.position = function() return at(n.x) end
		n.has_info = function() return n.companion or false end
		n.see = function(_, o) w.looks = (w.looks or 0) + 1 return n.sees == (o == actor and "actor" or o.id()) end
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
	if w.cfg.disguise_hours == nil then w.cfg.disguise_hours = 0 end
	w.hours, w.tips = 0, {}
	local function ctime(s) return { s = s, diffSec = function(a, b) return a.s - b.s end } end
	w.env = T.load_script("goodwill_overhaul", {
		game = { get_game_time = function() return ctime(w.hours * 3600) end },
		utils_data = { CTime_to_table = function(t) return { s = t.s } end, CTime_from_table = function(t) return ctime(t.s) end },
		news_manager = { send_tip = function(_, id) w.tips[#w.tips + 1] = id end },
		db = w.db, AC_ID = 0, game_object = relation, gameplay_disguise = gd, printf = function() end,
		time_global = function() return w.time end, Check_UI = function() return w.ui end,
		IsStalker = function() return true end, level = { name = function() return w.level end, object_by_id = function(id) return w.objects[id] end },
		hit = { wound = 1, strike = 2 }, IsWeapon = function(o) return o.gun end, IsMelee = function(o) return o.knife end,
		character_community = function(n) return n.character_community() end, has_alife_info = function() return w.arena end,
		game_relations = { is_factions_friends = function() return false end, is_factions_enemies = function() return w.enemies or false end },
		game_statistics = { actor_statistics = { killed_stalkers_n = { rept = -75 }, killed_prisoners = { rept = -25 } }, increment_reputation = function(v) w.rep = w.rep + v end },
		grok_killing_friends_reduces_goodwill = { relation_kill_check = function() w.tax = w.tax + 1 end },
		load_var = function(n, k, d) local v = n[k] if v == nil then return d end return v end,
		UnregisterScriptCallback = function(_, f) w.removed = f end,
		ui_mcm = { get = function(p) local k = p:match("/(.+)") if k == "unseen" then return w.cfg.unseen or false end return w.cfg[k] end },
		ini_sys = { r_float_ex = function(_, _, k) if k:find("attack_reputation") then return -350 end return k == "enemy_kill_goodwill" and -100 or -2000 end,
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
	w.objects[7] = { gun = true, weapon_is_silencer = function() return true end }
	w.objects[8] = { gun = true, weapon_is_silencer = function() return false end }
	function w.hit(id, weapon, fatal)
		local n = w.npc[id]
		n.bleeding = 1
		w.cb.npc_on_before_hit(n, { draftsman = actor, type = 0, power = 50, weapon_id = weapon or 7 })
		if fatal then return end -- the engine registers no attack for a hit that kills
		if w.limit then -- one attack per second, whoever is hit
			if w.attacked and w.time - w.attacked < 1000 then return end
			w.attacked = w.time
		end
		if n.relation() ~= relation.enemy then w.rep = w.rep - 350 end
		punish(n, n.relation() == relation.enemy and -100 or -2000)
	end
	-- GAMMA's grok_bo runs before our callback and sets the health of a killed NPC to 0
	function w.shoot_dead(id, weapon)
		w.npc[id].live = false
		w.cb.npc_on_before_hit(w.npc[id], { draftsman = actor, type = 0, power = 50, weapon_id = weapon or 7 }, 15, { ret_value = true })
		w.kill(id)
	end
	function w.kill(id)
		local n = w.npc[id]
		n.live = false
		punish(n, n.relation() == relation.enemy and -100 or -2000, n)
		if not w.enemies then w.rep = w.rep - 75 end
		w.cb.npc_on_death_callback(n, actor)
	end
	function w.holster() w.held = false w.cb.actor_on_changed_slot(0, nil) end
	function w.frames(ms) for _ = 1, ms / 50 do w.wait(50) w.cb.actor_on_update() end end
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
	w.cb.npc_on_before_hit(w.npc[1], { draftsman = w.db.actor, power = 50 }) w.npc[1].good = -1 w.holster()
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

local function stealth(cfg)
	cfg = cfg or {}
	if cfg.unseen == nil then cfg.unseen = true end
	local w = world({ cfg = cfg })
	w.disguised = false
	w.add(1, 1) w.add(2, 1, 300) w.add(3, 2)
	return w
end

T.test("unseen: one-shot kill costs nothing", function()
	local w = stealth() w.hit(1, 7, true) w.kill(1) w.tick()
	T.eq(w.npc[2].good, 300) T.eq(w.rep, 0) T.eq(w.tax, 0)
end)

T.test("unseen: several hits, a save in between, still nothing", function()
	local w = stealth() w.hit(1) w.wait(1500) w.tick() w.reload() w.hit(1) w.kill(1) w.tick()
	T.eq(w.npc[2].good, 300) T.eq(w.rep, 0) T.eq(w.tax, 0)
end)

T.test("seen at the kill: all losses stay, also after killing the witness", function()
	for _, what in ipairs({ "actor", 1 }) do
		local w = stealth() w.npc[2].sees = what
		w.hit(1) w.kill(1)
		T.eq(w.npc[2].good, -1800) T.eq(w.rep, -425) T.eq(w.tax, 1)
		w.hit(2) w.kill(2)
		T.eq(w.tax, 1, "nobody saw the second kill") T.eq(w.rep, -425)
	end
end)

T.test("seen at the first hit only: the kill still counts", function()
	local w = stealth() w.npc[2].sees = "actor" w.hit(1) w.npc[2].sees = nil w.wait(5000) w.tick() w.hit(1) w.kill(1)
	T.eq(w.tax, 1) T.ok(w.npc[2].good < -1000)
end)

T.test("witness: same faction in another group yes; companion, other faction, dead no", function()
	local w = stealth() w.npc[3].sees = "actor" w.hit(1, 7, true) w.kill(1) T.eq(w.tax, 1, "same faction")
	w = stealth() w.npc[3].sees = "actor" w.npc[3].companion = true w.hit(1, 7, true) w.kill(1) T.eq(w.tax, 0, "companion")
	w = stealth() w.npc[3].sees = "actor" w.npc[3].comm = "freedom" w.hit(1, 7, true) w.kill(1) T.eq(w.tax, 0, "other faction")
	w = stealth() w.npc[3].sees = "actor" w.npc[3].live = false w.hit(1, 7, true) w.kill(1) T.eq(w.tax, 0, "dead")
end)

T.test("hearing: loud and near only, grenades are loud, melee is not, switch", function()
	local function run(weapon, x, cfg)
		local w = stealth(cfg) w.npc[3].x = x w.hit(1, weapon, true) w.kill(1) return w.tax
	end
	T.eq(run(8, 50), 1, "loud near") T.eq(run(8, 51), 0, "loud far") T.eq(run(7, 5), 0, "silenced")
	T.eq(run(99, 10), 1, "grenade") T.eq(run(8, 10, { hear_dist = 0 }), 0, "off") T.eq(run(8, 90, { hear_dist = 100 }), 1, "distance")
	local w = stealth() w.npc[3].x = 5
	w.cb.npc_on_before_hit(w.npc[1], { draftsman = w.db.actor, type = 1, weapon_id = 8 }) w.kill(1)
	T.eq(w.tax, 0, "stab")
end)

T.test("unseen: hostile NPCs cost nothing either, and hits on them scan nothing", function()
	local w = stealth() w.enemies = true
	for i = 1, 3 do w.npc[i].good = -2500 end
	for _ = 1, 30 do w.hit(1) w.wait(200) w.tick() end
	T.eq(w.reads, 0) T.eq(w.looks, nil)
	w.kill(1) T.eq(w.tax, 0)
	w.npc[3].sees = "actor" w.hit(2) w.kill(2) T.eq(w.tax, 1)
end)

T.test("a wounded survivor keeps the group hostile until it dies", function()
	local w = stealth() w.add(4, 1)
	w.hit(1) w.hit(2) w.kill(2)
	T.eq(w.tax, 0) T.ok(w.npc[4].good < -1000, "the first victim lives")
	w.kill(1) T.eq(w.npc[4].good, 0) T.eq(w.rep, 0)
end)

T.test("a wounded survivor killed by someone else also frees the group", function()
	local w = stealth() w.add(4, 1)
	w.hit(1) w.hit(2) w.kill(2) w.npc[1].live = false
	w.cb.npc_on_death_callback(w.npc[1], w.npc[3])
	T.eq(w.npc[4].good, 0)
end)

T.test("a friend that stays friendly after a hit: everything returns", function()
	local w = stealth() w.faction = 3000 w.npc[1].good = 2000 w.npc[2].good = 1800
	w.hit(1) T.eq(w.npc[1].good, 0) w.wait(1500) w.tick() w.reload()
	w.hit(1) w.wait(1500) w.tick() w.hit(1, 7, true) w.kill(1)
	T.eq(w.npc[2].good, 1800) T.eq(w.rep, 0)
end)

T.test("accident forgiven, then an unseen kill: the reputation returns too, unless the hit was seen", function()
	local w = stealth() w.hit(1) w.holster() T.eq(w.npc[1].good, 0)
	w.wait(5000) w.tick() w.hit(1, 7, true) w.kill(1)
	T.eq(w.rep, 0) T.eq(w.npc[2].good, 300)
	w = stealth() w.npc[2].sees = "actor" w.hit(1) w.holster() w.npc[2].sees = nil
	w.wait(5000) w.tick() w.hit(1, 7, true) w.kill(1)
	T.eq(w.rep, -350) T.eq(w.tax, 0) T.eq(w.npc[2].good, 300)
	w = stealth() w.add(4, 1) w.hit(1) w.holster() w.wait(5000) w.tick() w.hit(2, 7, true) w.kill(2)
	T.eq(w.npc[4].good, 0, "a forgiven wound does not hold the group back")
end)

T.test("unseen in disguise: not given back twice; quest hostility stays", function()
	local w = stealth() w.disguised = true w.add(4, 1)
	w.hit(1) w.wait(1100) w.tick() w.npc[4].good = -5000 w.hit(1) w.kill(1) w.tick()
	T.eq(w.npc[2].good, 300) T.ok(w.npc[4].good <= -3000)
	w.npc[2].good = -500 w.travel("l02") T.eq(w.npc[2].good, -500)
end)

T.test("switch off, arena, killer not the player: GAMMA's penalty runs once", function()
	local w = stealth({ unseen = false }) w.hit(1) w.kill(1) T.eq(w.tax, 1) T.eq(w.rep, -425)
	w = stealth() w.arena = true w.hit(1, 7, true) w.kill(1) T.eq(w.tax, 1)
	w = stealth() w.cb.npc_on_death_callback(w.npc[1], w.npc[3]) T.eq(w.tax, 1) T.ok(w.removed)
end)

T.test("a fight after a kill, or after too many hits, needs no checks", function()
	local w = plain() w.hit(1) w.kill(1) w.wait(1100) w.tick()
	local reads = w.reads
	for _ = 1, 20 do w.hit(2) w.wait(1100) w.tick() end
	T.eq(w.reads, reads, "after a kill")
	w = plain({ holster_time = 120 }) for _ = 1, 4 do w.hit(1) w.wait(1100) w.tick() end
	reads = w.reads
	for _ = 1, 20 do w.hit(1) w.wait(1100) w.tick() end
	T.eq(w.reads, reads, "after too many hits")
end)

T.test("a save made with 0.1.0 loads", function()
	local w = stealth() w.hit(1)
	local m = {} w.cb.save_state(m) m.goodwill_overhaul.cases = nil w.cb.load_state(m)
	w.hit(1) w.kill(1) T.eq(w.tax, 0)
end)

T.test("a shot that kills at once: heard, unseen, in disguise", function()
	local w = stealth() w.npc[3].x = 10 w.shoot_dead(1, 8) T.eq(w.tax, 1, "loud, comrade near")
	w = stealth() w.shoot_dead(1) T.eq(w.tax, 0) T.eq(w.rep, 0) T.eq(w.npc[2].good, 300, "unseen")
	w = stealth() w.npc[3].x = 10 w.hit(1, 7) w.wait(1500) w.tick() w.shoot_dead(1, 8) T.eq(w.tax, 1, "silenced hit, loud kill")
	w = plain() w.disguised = true w.shoot_dead(1) w.tick() T.eq(w.npc[2].good, -1700)
	w.travel("l02") T.eq(w.npc[2].good, 300, "disguise")
end)

T.test("a hit another script cancelled starts nothing", function()
	local w = stealth()
	w.cb.npc_on_before_hit(w.npc[1], { draftsman = w.db.actor, type = 0, weapon_id = 8 }, 15, { ret_value = false })
	T.eq(w.reads, 0) T.eq(w.looks, nil)
end)

T.test("unseen: the group got a new number between hit and kill", function()
	local w = stealth() w.hit(1) w.wait(5000) w.tick() w.npc[1].g = 9 w.npc[2].g = 9 w.hit(1) w.kill(1)
	T.eq(w.rep, 0) T.eq(w.npc[2].good, 300)
	w = plain() w.hit(1) w.wait(1100) w.tick() w.npc[1].g = 9 w.npc[2].g = 9 w.kill(1) w.holster()
	T.ok(w.npc[2].good < -1000, "no accident with a kill")
	w = stealth() w.hit(1) w.holster() w.wait(5000) w.tick() w.npc[1].g = 9 w.npc[2].g = 9 w.shoot_dead(1)
	T.eq(w.rep, 0, "forgiven accident, then the move")
	w = stealth() w.faction = 3000 w.npc[1].good = 2000 w.npc[2].good = 1800 w.npc[2].sees = "actor"
	w.hit(1) w.wait(31000) w.tick() w.npc[2].sees = nil w.npc[1].g = 9 w.npc[2].g = 9
	w.hit(1) w.holster() w.wait(5000) w.tick() w.shoot_dead(1)
	T.eq(w.tax, 0, "seen, moved, then forgiven as an accident")
end)

T.test("unseen: a surrendered wounded victim; the lowest reputation", function()
	local w = stealth() w.npc[1].victim_surrender = true w.npc[1].wounded_state = "wounded_heavy"
	w.rep = -25 w.shoot_dead(1) T.eq(w.rep, 0, "surrendered")
	w = stealth() w.npc[1].victim_surrender = true w.npc[1].wounded_state = "nil"
	w.shoot_dead(1) T.eq(w.rep, 0, "surrendered, not wounded any more")
	w = stealth() w.floor = true w.shoot_dead(1) T.eq(w.rep, -75, "nothing gained at the lowest reputation")
end)

T.test("unseen: a new squad at a place where another was killed in sight", function()
	local function new_squad()
		local w = stealth()
		w.npc[2].sees = "actor" w.shoot_dead(1) w.shoot_dead(2) w.tick() w.wait(600000)
		w.add(10, 1) w.add(11, 1) w.rep = 0 w.tax = 0
		return w
	end
	local w = new_squad() w.shoot_dead(10) w.tick()
	T.eq(w.tax, 0, "one shot") T.eq(w.rep, 0) T.eq(w.npc[11].good, 0)
	w = new_squad() w.hit(10) w.kill(10) w.tick()
	T.eq(w.tax, 0, "hit, then kill") T.eq(w.rep, 0) T.eq(w.npc[11].good, 0)
	w = new_squad() w.reload() w.hit(10) w.holster() T.eq(w.npc[11].good, 0, "accident")
	w = stealth() w.npc[2].sees = "actor" w.hit(1) w.wait(1500) w.tick() w.kill(1) w.shoot_dead(2) w.tick() w.wait(600000)
	w.npc[1].live = true w.npc[1].sec = "sim_other" w.npc[1].good = 0 w.hit(1) w.holster() T.eq(w.npc[1].good, 0, "accident, reused id")
end)

T.test("unseen: the record stays while one of the old group lives, there or elsewhere", function()
	local function old_member()
		local w = stealth() w.add(4, 1)
		w.npc[2].sees = "actor" w.shoot_dead(1) w.shoot_dead(2) w.tick() w.wait(600000)
		w.npc[4].good = 0 w.add(10, 1) w.rep = 0 w.tax = 0
		return w
	end
	local w = old_member() w.shoot_dead(10) T.eq(w.tax, 0, "his kill was unseen") T.eq(w.npc[4].good, 0, "and costs the old member nothing")
	w = old_member() w.hit(10) w.holster() T.eq(w.npc[4].good, -2000, "still there: no accident")
	w = old_member() w.db.storage[4] = nil
	w.npc[4].team, w.npc[4].squad, w.npc[4].group = 1, 5, 1
	w.hit(10) w.holster() T.eq(w.npc[10].good, -2000, "still there, offline: no accident")
	w = old_member() w.npc[4].g = 9 w.shoot_dead(10) T.eq(w.tax, 0, "moved away: the new squad is new")
	w.reload() w.shoot_dead(4) T.eq(w.tax, 0, "moved away: his kill was unseen")
end)

T.test("accident forgiven, then the victim bleeds out unseen", function()
	local w = stealth() w.hit(1) w.wait(5000) w.tick() w.holster() w.wait(20000) w.reload() w.kill(1) w.tick()
	T.eq(w.rep, 0) T.eq(w.tax, 0) T.eq(w.npc[2].good, 300)
	w = stealth() w.hit(1) w.wait(5000) w.tick() w.holster()
	w.npc[2].good = -1000 w.hit(1) w.kill(1) w.tick()
	T.eq(w.npc[2].good, -1000, "hostility a script set after forgiving is not lifted")
	w = stealth() w.hit(1) w.wait(5000) w.tick() w.holster() w.npc[2].good = 100 w.wait(5000) w.hit(1) w.kill(1) w.tick()
	T.eq(w.npc[2].good, 100, "a later attack starts from the values it has then")
end)

T.test("unseen: a wounded victim's id was reused by another NPC", function()
	local w = stealth() w.add(4, 1) w.hit(1) w.wait(1500) w.tick() w.hit(4)
	w.npc[4].sec = "sim_other" w.kill(1)
	T.eq(w.npc[2].good, 300)
end)

T.test("unseen: after a settled kill a later one starts from the present goodwill", function()
	local function killed_once()
		local w = stealth() w.add(4, 1) w.shoot_dead(1) w.tick() w.wait(60000)
		T.eq(w.npc[2].good, 300)
		return w
	end
	local w = killed_once() w.npc[2].good = -1000 w.npc[4].good = -1000 w.reload() w.shoot_dead(4) w.tick()
	T.eq(w.npc[2].good, -1100, "made hostile by a script in between")
	w = killed_once() w.npc[2].good = 800 w.hit(4) w.kill(4) w.tick()
	T.eq(w.npc[2].good, 800, "goodwill gained in between")
	w = stealth() w.add(4, 1) w.shoot_dead(1) w.hit(4) w.kill(4) w.tick()
	T.eq(w.npc[2].good, 300, "two kills in a row")
end)

T.test("hearing: counts from the shot, not from the death", function()
	local function hurt(weapon, x)
		local w = stealth() w.npc[2].x = x w.hit(1, weapon) w.wait(1500) w.tick()
		return w
	end
	local w = hurt(8, 500) w.x = 480 w.wait(20000) w.kill(1)
	T.eq(w.tax, 0, "the player came near after the shot")
	w = hurt(7, 40) w.objects[7] = nil w.wait(20000) w.kill(1)
	T.eq(w.tax, 0, "silenced weapon gone")
	w = hurt(8, 40) w.x = 5000 w.wait(20000) w.kill(1)
	T.eq(w.tax, 1, "heard, the player left")
	w = hurt(8, 40) w.holster() w.wait(20000) w.kill(1) w.tick()
	T.eq(w.tax, 0, "forgiven") T.eq(w.rep, -350, "the hit was heard, the death was not") T.eq(w.npc[2].good, 300)
	w = hurt(8, 40) w.holster() w.hit(1, 8) w.kill(1)
	T.eq(w.tax, 1, "forgiven, then shot again")
end)

T.test("disguise waits for the hours, wherever the player is", function()
	local w = world({ cfg = { disguise_hours = 24 } })
	w.add(1, 1) w.hit(1) w.tick()
	w.hours = 30 w.cb.actor_on_update()
	T.eq(w.npc[1].good, -2000, "still on that map")
	w.hours = 0 w.travel("l02")
	T.eq(w.npc[1].good, -2000, "too early")
	w.hours = 23 w.wait(6000) w.cb.actor_on_update()
	T.eq(w.npc[1].good, -2000, "one hour short")
	w.hours = 24 w.reload() w.cb.actor_on_update()
	T.eq(w.npc[1].good, 0) T.eq(#w.tips, 0, "messages off")
end)

T.test("disguise: a second visit restarts the count and adds up; the dead are dropped", function()
	local w = world({ cfg = { disguise_hours = 24 } })
	w.add(1, 1, 300) w.add(2, 1) w.hit(1) w.tick() w.travel("l02")
	w.hours = 10 w.travel("l01") w.hit(1) w.tick()
	w.hours = 30 w.travel("l02")
	T.eq(w.npc[1].good, -1800, "20 h after the second attack")
	w.disguised = false w.kill(2) w.npc[2].live = true
	local before = w.npc[2].good
	w.hours = 34 w.wait(6000) w.cb.actor_on_update()
	T.eq(w.npc[1].good, 200, "the kill without disguise stays") T.eq(w.npc[2].good, before, "dead one forgotten")
end)

T.test("messages: accident and disguise, only with the switch on", function()
	for _, on in ipairs({ true, false }) do
		local w = world({ cfg = { messages = on } })
		w.disguised = false w.add(1, 1) w.hit(1) w.holster()
		w.disguised = true w.add(2, 2) w.hit(2) w.tick() w.travel("l02")
		T.eq(table.concat(w.tips, ","), on and "st_goodwill_overhaul_accident,st_goodwill_overhaul_disguise" or "")
	end
end)

T.test("unseen: a kill without a hit gives the group its goodwill back", function()
	local w = stealth() w.kill(1) T.eq(w.npc[2].good, 300) T.eq(w.rep, 0) T.eq(w.tax, 0)
	w = stealth() w.add(4, 1) w.kill(1) w.npc[2].good = -900 w.kill(4)
	T.eq(w.npc[2].good, -900, "only what this kill cost")
	w = stealth() w.npc[2].sees = "actor" w.kill(1) T.eq(w.npc[2].good, -1700, "seen") T.eq(w.tax, 1)
	w = stealth() w.hit(3) w.kill(1) w.tick() T.eq(w.npc[2].good, 300, "while a check for another group is open")
	w = stealth() w.add(4, 1) w.shoot_dead(4) w.tick() w.wait(5000) w.npc[2].good = 100 w.kill(1)
	T.eq(w.npc[2].good, 100, "after a settled kill: the present goodwill counts")
	w = stealth() w.enemies = true for i = 1, 2 do w.npc[i].good = -1500 end w.kill(1)
	T.eq(w.npc[2].good, -1600, "a hostile victim: the small loss stays")
end)

T.test("unseen: a comrade who came after the first hit does not pay for the kill", function()
	local w = stealth() w.faction = 1500 w.hit(1) w.wait(1500) w.tick() w.add(4, 1) w.kill(1)
	T.eq(w.npc[4].good, 0) T.eq(w.npc[2].good, 300)
end)

T.test("disguise: a kill without a hit counts by the disguise worn for it", function()
	local w = world({ cfg = { unseen = false } }) w.add(1, 1) w.add(2, 1) w.kill(1)
	T.eq(w.npc[2].good, -2000) w.travel("l02") T.eq(w.npc[2].good, 0, "disguised")
	w = world({ cfg = { unseen = false } }) w.add(1, 1) w.add(2, 1) w.disguised = false w.kill(1)
	w.travel("l02") T.eq(w.npc[2].good, -2000, "not disguised")
	w = world({ cfg = { unseen = false, accidents = false } }) w.add(1, 1) w.add(2, 1) w.disguised = false w.hit(1)
	w.disguised = true w.kill(1) w.travel("l02") T.ok(w.npc[2].good < -1000, "hit before the disguise was put on")
end)

T.test("accident: hands that were emptied behind a window, or before the hit", function()
	local w = plain() w.hit(1) w.ui = true w.holster() w.frames(3000) T.eq(w.npc[1].good, -2000, "window open")
	w.ui = false w.frames(500) T.eq(w.npc[1].good, -2000, "a dialog could still give the weapon back")
	w.frames(1500) T.eq(w.npc[1].good, 0, "window closed, hands empty")
	w = plain() w.hit(1) w.ui = true w.holster() w.frames(500) w.ui = false w.frames(500) w.held = true w.frames(3000)
	T.eq(w.npc[1].good, -2000, "the weapon came back")
	w = plain() w.hit(1) w.ui = true w.holster() w.frames(500) w.ui = false w.held = "wd_emptyhands" w.frames(1500)
	T.eq(w.npc[1].good, 0, "the bare hands of Wearable Devices")
	w = plain() w.holster() w.hit(1) w.frames(2000) T.eq(w.npc[1].good, 0, "grenade")
	w = plain() w.holster() w.hit(1) w.kill(1) w.frames(2000) T.ok(w.npc[2].good < -1000, "a kill")
	w = plain() w.hit(1) w.frames(5000) T.eq(w.npc[1].good, -2000, "weapon in hand")
	w = plain() w.hit(1) w.wait(31000) w.held = false w.frames(3000) T.eq(w.npc[1].good, -2000, "late")
	w = plain({ accidents = false }) w.held = false w.hit(1) w.frames(3000) T.eq(w.npc[1].good, -2000, "off")
end)

T.test("unseen: only this victim's own hits and death decide, not a comrade's", function()
	for _, gap in ipairs({ 500, 600000 }) do
		local w = stealth() w.faction = 1500 w.limit = true w.add(4, 1)
		w.npc[4].sees = "actor" w.hit(1) w.npc[4].sees = nil w.wait(gap) w.tick()
		T.eq(w.npc[2].good, -1700) w.rep = 0
		w.hit(4) w.wait(1500) w.tick() w.kill(4)
		T.eq(w.tax, 0) T.eq(w.rep, 0) T.eq(w.npc[2].good, -1700, "what was seen stays, no more")
		w.kill(1) T.eq(w.tax, 1, "the one hit in sight")
	end
end)

T.test("witness: every new victim is looked at, also within the same second", function()
	local w = stealth() w.faction = 1500 w.add(4, 1) w.add(5, 1) w.hit(1) w.wait(500)
	w.npc[5].sees = "actor" w.hit(4) w.npc[5].sees = nil w.wait(1500) w.tick() w.kill(4) T.eq(w.tax, 1)
end)

T.test("reputation: only what the engine took comes back", function()
	for _, start in ipairs({ -3000, -1500, 0 }) do
		local w = stealth() w.faction = 2500 w.limit = true w.npc[1].good = start
		for _ = 1, 8 do w.hit(1, 8) end w.wait(1500) w.tick() w.kill(1)
		T.eq(w.rep, 0, "pellets from " .. start)
		w = stealth() w.faction = 2500 w.npc[1].good = start w.hit(1, 7, true) w.kill(1) T.eq(w.rep, 0, "one shot from " .. start)
	end
	local w = stealth() w.faction = 2500 w.limit = true w.add(4, 1) w.hit(1) w.wait(100) w.hit(4) w.wait(1500) w.tick()
	w.kill(1) w.kill(4) T.eq(w.rep, 0, "two members in one second")
	w = stealth({ accidents = false }) w.faction = 2500 w.add(4, 1) w.hit(1) w.wait(800) w.hit(4) w.wait(200) w.tick()
	w.limit = true w.wait(200) w.hit(4) w.wait(1500) w.tick() w.rep = w.rep + 1000 w.kill(4) T.eq(w.rep, 650, "a hit after the check closed: only npc 1's stays lost")
	w = stealth() w.hit(1) w.wait(1500) w.tick() w.rep = w.rep + 200 w.kill(1) T.eq(w.rep, 200, "earned in between")
end)

T.test("hearing: a silent finish does not undo a loud shot at a hostile NPC", function()
	local w = stealth() w.npc[1].good = -1500 w.npc[2].x = 40 w.hit(1, 8) w.wait(3000) w.hit(1, 7, true) w.kill(1) T.eq(w.tax, 1)
end)

T.test("the fake hit of Anomaly's silent kills is not the player's", function()
	local w = plain({ unseen = true })
	w.cb.npc_on_before_hit(w.npc[1], { draftsman = w.db.actor, type = 0, power = 0, weapon_id = 0 })
	w.npc[1].good = -2000 w.holster() T.eq(w.npc[1].good, -2000)
end)

T.test("messages: only when something was given back, whoever it was", function()
	for i = 1, 6 do
		local w = plain({ messages = true }) w.faction = 1500 for n = 4, 8 do w.add(n, 1) end
		w.hit(1) w.wait(1500) w.tick() w.npc[i == 3 and 7 or i].good = 300 w.holster() T.eq(#w.tips, 1, "one is back already")
	end
	local w = plain({ messages = true }) w.hit(1) w.wait(1500) w.tick() w.npc[1].good, w.npc[2].good = -5000, -5000 w.holster()
	T.eq(#w.tips, 0, "quest hostility")
end)

-- Friendly or not, the losses of each victim are judged for themselves.
local function two_victims(faction)
	local w = stealth({ accidents = false }) w.faction = faction or 0 w.add(4, 1) w.add(5, 1)
	w.next = function() w.wait(1500) w.tick() w.cb.actor_on_update() end
	return w
end

T.test("strict: a seen attack on a comrade costs only itself", function()
	local w = two_victims() w.hit(1) w.next() w.npc[3].sees = "actor" w.hit(4) w.next() w.npc[3].sees = nil w.kill(1)
	T.eq(w.npc[5].good, -100, "hostile group, comrade hit in sight") T.eq(w.tax, 0)
	w.kill(4) T.eq(w.tax, 1, "his own hit was seen")
	w = two_victims() w.hit(1) w.next() w.npc[3].sees = "actor" w.kill(4) w.npc[3].sees = nil w.next() w.kill(1)
	T.eq(w.npc[5].good, -100, "comrade killed in sight") T.eq(w.tax, 1)
	w = two_victims() w.hit(1) w.next() w.hit(4) w.next() w.kill(1) T.eq(w.npc[5].good, -2200, "waits for the other victim")
	w.npc[3].sees = "actor" w.kill(4) T.eq(w.npc[5].good, -200, "his hit and death stay lost, not the first victim's")
	w = two_victims(2500) w.hit(1) w.next() w.npc[3].sees = "actor" w.hit(4) w.next() w.npc[3].sees = nil w.hit(2) w.next()
	w.kill(1) w.kill(2) T.eq(w.npc[5].good, -1000, "friendly group: the seen hit cost 1000")
	w = two_victims() w.npc[3].sees = "actor" w.hit(1) w.next() w.kill(1) T.eq(w.npc[5].good, -2100, "all seen: all stays")
	w = two_victims(2500) w.npc[3].sees = "actor" w.hit(1) w.next() w.npc[3].sees = nil w.npc[5].good = 500 w.kill(4)
	T.eq(w.npc[5].good, 500, "only a seen wound left: the kill gives back what it cost")
	w = two_victims(3500) w.npc[5].good = 2000 w.hit(1) w.next() w.hit(4) w.next() w.kill(4) w.next()
	w.npc[3].sees = "actor" w.hit(1) w.next() w.kill(1) T.eq(w.npc[5].good, -2000, "his first hit and his death stay lost, the comrade's 2000 come back")
	w = two_victims(4500) w.npc[5].good = 2000 w.hit(1) w.next() w.kill(4) w.next() T.eq(w.npc[5].good, -2000)
	w.npc[3].sees = "actor" w.hit(1) w.next() w.npc[3].sees = nil w.npc[1].live = false
	w.cb.npc_on_death_callback(w.npc[1], w.npc[3]) T.eq(w.npc[5].good, -1000, "the unseen kill comes back")
	w = two_victims() w.hit(1) w.next() w.reload() w.npc[3].sees = "actor" w.hit(4) w.reload() w.npc[3].sees = nil w.kill(1)
	T.eq(w.npc[5].good, -100, "saves in between")
end)

T.test("strict: what others do to the goodwill meanwhile is not the attack's cost", function()
	local w = two_victims() w.hit(1) w.next() w.npc[3].sees = "actor" w.hit(4) w.cb.actor_on_update() w.npc[3].sees = nil
	w.npc[5].good = w.npc[5].good - 300 w.next() w.kill(1) T.eq(w.npc[5].good, -100)
end)

T.test("disguise: an unseen kill in the same second does not eat an older grudge", function()
	local w = stealth({ accidents = false }) w.disguised = true w.faction = 2500 w.add(4, 1) w.add(5, 1) w.npc[2].good = 0
	w.npc[3].sees = "actor" w.hit(4) w.wait(1500) w.tick() w.npc[3].sees = nil
	w.wait(5000) w.hit(1, 7, true) w.kill(1) w.wait(1500) w.tick() T.eq(w.npc[5].good, -2000)
	w.travel("l02") T.eq(w.npc[5].good, 0)
end)

T.test("accident: the time counts until the hands became empty", function()
	local w = plain() w.hit(1) w.wait(29000) w.held = false w.frames(2500) T.eq(w.npc[1].good, 0, "empty at 29 s")
	w = plain() w.hit(1) w.wait(28000) w.ui = true w.holster() w.frames(3000) w.ui = false w.frames(1500)
	T.eq(w.npc[1].good, 0, "put away at 28 s behind a window")
	w = plain() w.hit(1) w.wait(20000) w.ui = true w.held = false w.frames(15000) w.ui = false w.held = true w.frames(1000) w.held = false w.frames(2000)
	T.eq(w.npc[1].good, -2000, "the window gave the weapon back, put away too late")
end)

T.test("reputation: a gain in the same second does not hide the penalty", function()
	for _, gain in ipairs({ 10, 100 }) do
		local w = stealth() w.hit(1) w.rep = w.rep + gain w.wait(1500) w.tick() w.kill(1) T.eq(w.rep, gain)
	end
	local w = stealth() w.hit(1, 7, true) w.kill(1) T.eq(w.rep, 0, "a hit that killed cost nothing itself")
end)

T.test("accident: none after a kill in the group, whenever it was", function()
	local w = plain() w.add(4, 1) w.kill(1) w.npc[2].good, w.npc[4].good = 0, 0 w.hit(2) w.holster() T.eq(w.npc[4].good, -2000, "killed before")
	w = plain() w.add(4, 1) w.faction = 3000 w.hit(1) w.holster() w.kill(1) w.faction = 0 w.npc[2].good, w.npc[4].good = 0, 0
	w.hit(2) w.holster() T.eq(w.npc[4].good, -2000, "forgiven, then he bled out")
	w = plain() w.kill(1) w.kill(2) w.add(4, 1) w.hit(4) w.holster() T.eq(w.npc[4].good, 0, "a new squad there")
	w = plain() w.kill(1) w.npc[2].g = 9 w.add(4, 1) w.add(5, 1) w.add(6, 1) w.kill(4) w.npc[5].good, w.npc[6].good = 0, 0 w.hit(5) w.holster()
	T.eq(w.npc[6].good, -2000, "a kill in the squad that took the place of another")
	w = plain() w.add(4, 1) w.cb.npc_on_death_callback(w.npc[1], w.npc[3]) w.hit(2) w.holster() T.eq(w.npc[4].good, 0, "killed by another")
end)

T.test("disguise: an old hit does not decide about a later kill without one", function()
	for _, first in ipairs({ true, false }) do
		local w = world({ cfg = { unseen = false, accidents = false } }) w.add(1, 1, 2000) w.add(2, 1, 2000) w.faction = 3000
		w.disguised = first w.hit(1) w.wait(1500) w.tick() w.wait(60000) w.npc[1].bleeding = 0 w.disguised = not first
		w.kill(1) w.tick() T.eq(w.npc[2].good, -2000) w.travel("l02")
		T.eq(w.npc[2].good, 0, "only what was done in disguise, hit disguised: " .. tostring(first))
	end
	local w = world({ cfg = { unseen = false, accidents = false } }) w.add(1, 1) w.add(2, 1) w.hit(1) w.wait(60000) w.tick() w.disguised = false w.kill(1)
	w.travel("l02") T.eq(w.npc[2].good, 0, "bled out")
end)

T.test("hearing: an old shot is forgotten", function()
	local w = stealth() w.faction = 3000 w.hit(1, 8) w.wait(61000) w.tick() w.npc[3].x = 10 w.kill(1) T.eq(w.tax, 0)
end)

T.test("an NPC with the id of a gone one inherits nothing", function()
	local function reborn(w) w.npc[1].sec = "sim_other" w.npc[1].live = true w.npc[1].bleeding = 0 for i = 1, 2 do w.npc[i].good = 0 end end
	local w = stealth() w.hit(1, 8) w.wait(1500) w.tick() reborn(w) w.npc[3].x = 10 w.kill(1) T.eq(w.tax, 0, "shot")
	w = stealth() w.npc[3].sees = "actor" w.hit(1) w.wait(1500) w.tick() w.npc[3].sees = nil reborn(w) w.kill(1) T.eq(w.tax, 0, "seen")
	w = plain() w.hit(1) w.holster() reborn(w) w.wait(1500) w.hit(1) w.holster() T.eq(w.npc[1].good, 0, "accident")
	w = plain() w.hit(1) w.holster() w.wait(1500) w.hit(1) w.holster() T.eq(w.npc[1].good, -2000, "the same NPC: once")
end)

T.test("a save of 0.3.1-test1 loads", function()
	local w = two_victims() w.hit(1) w.next() local m = {} w.cb.save_state(m) local led = m.goodwill_overhaul
	for _, case in pairs(led.cases) do case.seen = true end led.masked_hit = { [1] = false, [4] = true } led.forgave = { [4] = true }
	w.cb.load_state(m) w.cb.actor_on_update() w.hit(4) w.kill(4) w.kill(1) T.eq(w.npc[5].good, -2300, "what was seen before stays lost")
end)

return T.run()
