-- telemetry.lua: shows the race state of Initial D: Another Stage (GBA) in mGBA 0.10
-- Copyright (C) 2026 k1214y63
-- SPDX-License-Identifier: GPL-3.0-or-later
--
-- This program is free software: you can redistribute it and/or modify
-- it under the terms of the GNU General Public License as published by
-- the Free Software Foundation, either version 3 of the License, or
-- (at your option) any later version.
--
-- This program is distributed in the hope that it will be useful,
-- but WITHOUT ANY WARRANTY; without even the implied warranty of
-- MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
-- GNU General Public License for more details.
--
-- You should have received a copy of the GNU General Public License
-- along with this program.  If not, see <https://www.gnu.org/licenses/>.
--
-- Usage: in mGBA, open Tools > Scripting and load this file.
--   "Race status": speed, top speed, corner speed limit, commands, gap and more for both cars
--   "Corner log":  one summary per corner (braking, entry speed, limit, result, exit speed, gap)
-- The script only reads memory. It never writes to the ROM or to RAM.
-- Addresses are documented in docs/ram-map.md and docs/data-structures.md.

local PANEL_EVERY = 4        -- redraw "Race status" every N frames

-- ===== Addresses =====
local CTX = 0x03006110       -- battle context (used for the calculations)
local DISP = 0x03006230      -- display copy (follows the on-screen animation)
local BS = { P = 0x03006114, O = 0x0300619C }
local RACER = { P = 0x03004650, O = 0x030046F0 }
local REC_PTR = 0x03005F54   -- course record being processed (a sub-record while one is called)
local REC_STACK = 0x03005F70 -- sub-record call stack ([0] is the course record)
local REC_DEPTH = 0x03005F58 -- call depth (0 = the course itself)
local COURSES = { { 0x08640AE4, 0x086410A4, "Akina" }, { 0x08641154, 0x08641634, "Myogi" },
	{ 0x08641D18, 0x08642278, "Akagi" }, { 0x086416D8, 0x08641C68, "Irohazaka" } }
local GOAL = { [0x07] = true, [0x0F] = true, [0x17] = true, [0x1F] = true }
local COURSE_START = { [0x08640AE4] = true, [0x08641154] = true, [0x08641D18] = true, [0x086416D8] = true }
local RES = { P = 0x03005F4C, O = 0x03005FB8 }
local HINT = 0x030068C0
local CAR = 0x20000          -- one car length
local KMH = 1024             -- 1024 = 1 km/h
local COST = 0x0863F6EC      -- command cost table (24 bytes per command)

-- Names follow docs/glossary.md
local CMD = {
	[0] = "none", "throttle off", "light braking", "early braking", "late braking", "brake later than rival",
	"normal braking (tight)", "normal braking (gentle)", "line-cross attack", "feint motion", "left-foot braking",
	"hug the inside", "in to out", "close the inside line", "cover from the outside", "late turn-in",
	"handbrake drift", "shift-lock drift", "braking drift", "zero-countersteer drift", "inertia drift", "tuck-in",
	"reverse drift", "F-drift",
	"don't use", "gutter run (entry)", "gutter run (exit)", "(overspeed L)", "(overspeed S)", "(overspeed M)",
	"line-cross attack", "(gutter run failed)", "(gutter run retry)",
}
local RESULT = {
	[0] = "success", [1] = "too slow", [2] = "overspeed (small)", [3] = "overspeed (medium)",
	[4] = "overspeed (large)", [-1] = "gutter run success", [-2] = "gutter run failure", [-3] = "gutter run, overspeed (large)",
	[-4] = "blocked, success", [-5] = "blocked, overspeed (small)", [-6] = "blocked, overspeed (medium)",
	[-7] = "blocked, overspeed (large)",
}
local HINTS = { [0] = "right speed", [1] = "well slowed", [2] = "slightly too fast", [3] = "clearly too fast" }
local CHARS = { [0] = "Iketani", [1] = "Iketani", [2] = "Nakazato", [3] = "Nakazato", [4] = "Nakazato",
	[5] = "Mako & Sayuki", [6] = "Shingo", [7] = "Keisuke", [8] = "Keisuke", [9] = "Keisuke", [10] = "Kyoichi",
	[11] = "Kyoichi", [12] = "Ryosuke", [13] = "Takumi", [14] = "Bunta" }
local CARS = { [0] = "AE86", "S13", "BNR32", "EVOIII", "FD3S", "FC3S", "SILEIGHTY", "EG-6" }
local CLASS = { [0] = "type 0 (90/80)", "type 1 (85/75)", "type 2 (80/70)", "type 3 (75/65)" }

-- ===== Reading memory =====
local function s32(v) if v >= 0x80000000 then return v - 0x100000000 end return v end
local function r32(a) return s32(emu:read32(a)) end
local function r8(a) return emu:read8(a) end
local function kmh(v) return v / KMH end

local function car_state(base_bs, racer)
	local c = {}
	c.s1 = r32(base_bs + 4); c.s2 = r32(base_bs + 8); c.s3 = r32(base_bs + 0xC)
	c.tire = r32(base_bs + 0x10); c.brake = r32(base_bs + 0x14); c.spirit = r32(base_bs + 0x18)
	c.ok = r32(base_bs + 0x20)
	c.pos = r32(base_bs + 0x28); c.line = r32(base_bs + 0x2C)
	c.speed = r32(base_bs + 0x40); c.top = r32(base_bs + 0x44)
	c.limit = r32(base_bs + 0x48); c.slow = r32(base_bs + 0x4C); c.fast = r32(base_bs + 0x50)
	c.cmd = r32(base_bs + 0x54); c.thr = r32(base_bs + 0x80)
	c.sel = r32(racer + 0x6C)
	c.tmax = r32(racer + 0x78); c.bmax = r32(racer + 0x80); c.smax = r32(racer + 0x70)
	return c
end

local function snapshot()
	local s = {}
	s.sub = r32(REC_PTR)
	s.depth = r32(REC_DEPTH)
	s.rec = (s.depth == 0) and s.sub or r32(REC_STACK)
	s.course = nil
	for _, c in ipairs(COURSES) do
		if s.rec >= c[1] and s.rec <= c[2] then s.course = c[3] end
	end
	s.op = s.course and r8(s.rec) or -1
	s.P = car_state(BS.P, RACER.P)
	s.O = car_state(BS.O, RACER.O)
	s.resP = r32(RES.P); s.resO = r32(RES.O); s.hint = r32(HINT)
	s.gap = (s.P.pos - s.O.pos) / CAR                 -- positive = you are ahead (in car lengths)
	s.dgap = (r32(DISP + 4 + 0x28) - r32(DISP + 0x8C + 0x28)) / CAR
	s.cmdP = r32(CTX + 0x58); s.cmdO = r32(CTX + 0xE0)
	return s
end

local function in_course(s)
	-- a course record is being processed and both runner structs are set
	return s.course ~= nil and r32(BS.P) == RACER.P and r32(BS.O) == RACER.O
end

-- ===== Output =====
local panel = console:createBuffer("Race status")
local book = console:createBuffer("Corner log")

local function out(line)
	book:print(line .. "\n")
end

local function name_cmd(n) return CMD[n] or ("(" .. n .. ")") end
local PENALTY_CMD = { [2] = 0x1C, [-5] = 0x1C, [3] = 0x1D, [-6] = 0x1D, [4] = 0x1B, [-3] = 0x1B, [-7] = 0x1B, [-2] = 0x1F, [-4] = 0x1F }
local function penalty(res)
	-- speed lost after a failed corner check (km/h), from the cost table
	local pc = PENALTY_CMD[res]
	if not pc then return nil end
	return r32(COST + pc * 24 + 4)
end
local function f1(v) return string.format("%.1f", kmh(v)) end
local function gapstr(g)
	if g > 0.05 then return string.format("you are %.1f cars ahead", g)
	elseif g < -0.05 then return string.format("you are %.1f cars behind", -g) end
	return "side by side"
end
local function rival_name() return CHARS[r32(RACER.O + 4)] or "Rival" end

-- ===== "Race status" =====
local function draw_panel(s)
	panel:clear()
	local function row(label, x)
		local diff = x.speed - x.limit
		panel:print(string.format("%s  speed %6s km/h  top %6s  limit %6s (slow %s / fast %s)  diff %+5.1f\n",
			label, f1(x.speed), f1(x.top), f1(x.limit), f1(x.slow), f1(x.fast), kmh(diff)))
		panel:print(string.format("     selected %-24s active %-24s line %4d  accel at %3d%%\n",
			name_cmd(x.sel), name_cmd(x.cmd), x.line, math.floor(x.thr * 100 / 0x237000 + 0.5)))
		panel:print(string.format("     tire %4d/%4d  brake %4d/%4d  spirit %5d/%5d  ratings S1 %d  S2 %d  S3 %d\n",
			x.tire, x.tmax, x.brake, x.bmax, x.spirit, x.smax, x.s1, x.s2, x.s3))
	end
	panel:print(string.format("Record 0x%08X (%s)  %s\n",
		s.rec, s.op >= 32 and s.op < 127 and string.char(s.op) or string.format("%02X", s.op), os and os.date and os.date("%H:%M:%S") or ""))
	panel:print(string.format("Gap (calculated) %s   Gap (on screen) %s\n", gapstr(s.gap), gapstr(s.dgap)))
	row("You " .. (CARS[r32(RACER.P + 0x10)] or "?"), s.P)
	row(rival_name() .. " " .. (CARS[r32(RACER.O + 0x10)] or "?"), s.O)
	panel:print(string.format("Last check  you: %s / rival: %s   hint after braking: %s\n",
		RESULT[s.resP] or tostring(s.resP), RESULT[s.resO] or tostring(s.resO), HINTS[s.hint] or tostring(s.hint)))
end

-- ===== Summary per corner =====
local corner = nil        -- corner being processed
local corner_no = 0
local straight = nil      -- straight being processed
local last = nil
local racing = false
local finished = false    -- after the goal, do not start again until the course processing ends
local away = 0            -- frames spent away from the course records

local function is_corner(op) return op == 0x39 or op == 0x3A end
local function is_judge(op) return op >= 0x43 and op <= 0x46 end
local function is_straight(op) return op >= 0x29 and op <= 0x2C end

local function car_summary(label, c, side)
	local pre = c.pre[side]
	local b = c.brk and c.brk[side]
	local j = c.jdg and c.jdg[side]
	local e = c.exit and c.exit[side]
	local parts = {}
	parts[#parts + 1] = string.format("%s: before %s", label, f1(pre.speed))
	if b then
		parts[#parts + 1] = string.format("-> \"%s\" %+.1f -> entry %s", name_cmd(c.bcmd[side]), kmh(b.speed - pre.speed), f1(b.speed))
	end
	if j then
		local entry = b and b.speed or pre.speed
		parts[#parts + 1] = string.format("/ limit %s (slow %s - fast %s) diff %+.1f", f1(j.limit), f1(j.slow), f1(j.fast),
			kmh(entry - j.limit))
		parts[#parts + 1] = string.format("/ \"%s\" -> %s", name_cmd(c.ccmd[side]), RESULT[c.res[side]] or tostring(c.res[side]))
		local pen = penalty(c.res[side])
		if pen then parts[#parts + 1] = string.format("(slowdown %d)", pen) end
		if e then parts[#parts + 1] = string.format("/ accel at %d%%", math.floor(e.thr * 100 / 0x237000 + 0.5)) end
	end
	if e then parts[#parts + 1] = string.format("/ exit %s", f1(e.speed)) end
	return table.concat(parts, " ")
end

local function finish_corner()
	if not corner then return end
	local c = corner
	local g1 = c.gap1 and string.format("%+.2f", c.gap1) or "?"
	local g2 = c.gap2 and string.format("%+.2f", c.gap2) or "?"
	out(string.format("== Corner %d (%s, %s%s)  gap: before %+.2f -> after braking %s -> after corner %s (cars, + = you ahead)",
		c.no, c.dir, CLASS[c.class] or "?", c.mizo and ", gutter" or "", c.gap0, g1, g2))
	out("  " .. car_summary("You", c, "P"))
	out("  " .. car_summary("Rival", c, "O"))
	if c.hint then out("  hint after braking: " .. (HINTS[c.hint] or tostring(c.hint))) end
	corner = nil
end

local function finish_straight(s)
	if not straight then return end
	local t = straight
	out(string.format("-- Straight (length %s, top %s km/h)  you %s -> %s / rival %s -> %s / gap %+.2f -> %+.2f",
		table.concat(t.len, "+"), table.concat(t.top, "->"), f1(t.pre.P.speed), f1(s.P.speed), f1(t.pre.O.speed), f1(s.O.speed), t.gap0, s.gap))
	straight = nil
end

local function on_change(s, prev)
	local op = s.op
	if s.rec ~= prev.rec then
		-- the course record changed: close the previous part
		-- (consecutive straights are merged; a straight's result can show up at the start of the next record, so use the current values)
		if straight and not is_straight(op) then finish_straight(s) end
		if corner and corner.jdg and not is_judge(op) then
			corner.exit = { P = prev.P, O = prev.O }
			corner.gap2 = prev.gap
			finish_corner()
		end
		if is_corner(op) then
			finish_corner()
			corner_no = corner_no + 1
			corner = { no = corner_no, dir = op == 0x39 and "left" or "right", class = r8(s.rec + 0xF), mizo = false,
				pre = { P = s.P, O = s.O }, gap0 = s.gap, bcmd = {}, ccmd = {}, res = {} }
		elseif is_judge(op) and corner then
			corner.mizo = r8(s.rec + 1) == 1
		elseif is_straight(op) then
			straight = straight or { len = {}, top = {}, pre = { P = s.P, O = s.O }, gap0 = s.gap }
			straight.len[#straight.len + 1] = tostring(r8(s.rec + 0xC))
			straight.top[#straight.top + 1] = tostring(r8(s.rec + 0xD))
		elseif op == 0x68 then
			out(string.format("-- Between corners (+%d km/h, cap %d km/h)", r8(s.rec + 0xC), r8(s.rec + 0xD)))
		end
		return
	end
	if not corner then return end
	if is_corner(op) then
		if not corner.brk and (s.P.speed ~= prev.P.speed or s.O.speed ~= prev.O.speed or s.P.pos ~= prev.P.pos or s.O.pos ~= prev.O.pos) then
			corner.brk = { P = s.P, O = s.O }
			corner.bcmd = { P = s.cmdP, O = s.cmdO }
			corner.gap1 = s.gap
		elseif corner.brk and s.hint ~= prev.hint then
			corner.hint = s.hint
		end
	elseif is_judge(op) then
		if not corner.jdg and (s.resP ~= prev.resP or s.resO ~= prev.resO or s.P.limit ~= prev.P.limit or
			s.O.limit ~= prev.O.limit or s.P.speed ~= prev.P.speed or s.O.speed ~= prev.O.speed or s.P.pos ~= prev.P.pos) then
			corner.jdg = { P = s.P, O = s.O }
		end
		if corner.jdg then
			-- use the last values seen for the command and result (the check and the exit can happen on different frames)
			corner.ccmd = { P = s.cmdP, O = s.cmdO }
			corner.res = { P = s.resP, O = s.resO }
			corner.exit = { P = s.P, O = s.O }
			corner.gap2 = s.gap
		end
	end
end

local function changed(a, b)
	if a.rec ~= b.rec or a.resP ~= b.resP or a.resO ~= b.resO or a.hint ~= b.hint then return true end
	for _, k in ipairs({ "P", "O" }) do
		local x, y = a[k], b[k]
		if x.speed ~= y.speed or x.pos ~= y.pos or x.limit ~= y.limit or x.cmd ~= y.cmd or x.sel ~= y.sel or
			x.top ~= y.top or x.tire ~= y.tire or x.brake ~= y.brake or x.spirit ~= y.spirit or x.thr ~= y.thr then
			return true
		end
	end
	return false
end

local function end_race(reason)
	if straight and last then finish_straight(last) end
	if corner and last then
		corner.exit = corner.exit or { P = last.P, O = last.O }
		corner.gap2 = corner.gap2 or last.gap
		finish_corner()
	end
	if last then out(string.format("===== Race end (%s)  final gap: %s =====", reason, gapstr(last.gap))) end
	racing = false
end

local frame_count = 0
callbacks:add("frame", function()
	local ok, err = pcall(function()
		local s = snapshot()
		local here = in_course(s)
		if not here then finished = false end
		-- back at the first record of a course = a new race (racing the same course again, or a reloaded state)
		if here and COURSE_START[s.rec] and last and last.rec ~= s.rec then
			if racing then end_race("restarted") end
			finished = false
		end
		if here and not racing and not finished and not GOAL[s.op] then
			racing = true
			corner_no, corner, straight, away = 0, nil, nil, 0
			book:clear()
			out(string.format("===== Race start: %s  you %s / %s %s =====", s.course,
				CARS[r32(RACER.P + 0x10)] or "?", rival_name(), CARS[r32(RACER.O + 0x10)] or "?"))
			for _, k in ipairs({ "P", "O" }) do
				local rc = RACER[k]
				local light, handling = r32(rc + 0x5C), r32(rc + 0x64)
				out(string.format("  %s: %.0f ps, lightness %d, handling %d (sum %d), brake %d, tire %d, traction %d, spirit %d",
					k == "P" and "You" or "Rival", r32(rc + 0x50) / 5.776, light, handling, light + handling, r32(rc + 0x80), r32(rc + 0x78),
					r32(rc + 0x60), r32(rc + 0x70)))
			end
			last = s
		end
		if not racing then return end
		if here then away = 0 else away = away + 1 end
		if here and last and changed(s, last) then on_change(s, last) end
		if here then last = s end
		frame_count = frame_count + 1
		if frame_count % PANEL_EVERY == 0 then draw_panel(here and s or last) end
		if here and GOAL[s.op] then
			end_race("goal")
			finished = true
		elseif away > 600 then
			end_race("left the course")
		end
	end)
	if not ok then console:error("telemetry: " .. tostring(err)) end
end)

console:log("telemetry.lua loaded. The panels update when a race begins.")
