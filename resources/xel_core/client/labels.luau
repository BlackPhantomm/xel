-- XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE.
-- Names over points of the world, drawn by the page in the look of XEL's prompt rather than by the platform's
-- nameplate painter. Another resource gives its list; here each frame puts them where the camera sees them.
-- Without the page it answers false, and the resource draws its own (label.set).

WorldLabels = {}

local LEASE = 3 -- seconds a list stays unless it is given again: a resource that stops leaves nothing behind
local MOST, EACH = 64, 32 -- labels in all, and for one resource
local EVERY = 1 / 30 -- the page hears of positions this often at most
local FAR = 4 -- half-heights from the middle: past it, off any screen (32:9 is 3.6)

local lists = {} -- resource name -> {till, labels = {{x, y, z, text, range}}}
local order = {} -- the labels as the page has them, in that order
local listed = "" -- their texts, as one text: what the page was last given
local placed = "" -- their places, as one text
local sent_at = -1

-- Where `p` is on the screen seen from `cam` ({x, y, z, pitch, heading, fov}, degrees, heading 0 north and 90 west,
-- pitch up positive, fov the height of the picture). In half-heights of the screen from its middle, right and up
-- positive, and the distance ahead; nil when behind the camera.
function WorldLabels.project(cam, p): (number?, number?, number?)
	local h, v = math.rad(cam.heading), math.rad(cam.pitch)
	local sh, ch, sv, cv = math.sin(h), math.cos(h), math.sin(v), math.cos(v)
	local dx, dy, dz = p.x - cam.x, p.y - cam.y, p.z - cam.z
	local ahead = -sh * cv * dx + ch * cv * dy + sv * dz
	if ahead < 0.3 then
		return nil
	end
	local right = ch * dx + sh * dy
	local up = sh * sv * dx - ch * sv * dy + cv * dz
	local scale = 1 / (ahead * math.tan(math.rad(math.clamp(cam.fov or 50, 5, 130)) / 2))
	return right * scale, up * scale, ahead
end

-- How solid a label is at `d` metres: all of it, then fading over the last quarter of its range.
function WorldLabels.alpha(d: number, range: number): number
	if d > range then
		return 0
	end
	return math.clamp((range - d) / (range / 4), 0, 1)
end

local function clean(list)
	local out = {}
	for _, l in list do
		if #out >= EACH then
			break
		end
		local x, y, z = type(l) == "table" and tonumber(l.x), type(l) == "table" and tonumber(l.y), type(l) == "table" and tonumber(l.z)
		local text = type(l) == "table" and type(l.text) == "string" and l.text:gsub("%c", " ") or ""
		if x and y and z and math.abs(x) < 100000 and math.abs(y) < 100000 and math.abs(z) < 100000 and text ~= "" then
			local stop = utf8.offset(text, 65)
			table.insert(out, { x = x, y = y, z = z, text = stop and text:sub(1, stop - 1) or text, range = math.clamp(tonumber(l.range) or 20, 1, 50) })
		end
	end
	return out
end

if type(provide) == "function" then
	-- call("xel_core", "worldLabels", "my_job", {{x, y, z, text, range?}}): true when the page draws them.
	-- Say it again at least every three seconds; false takes them away at once.
	provide("worldLabels", function(name, list)
		if type(name) ~= "string" or name == "" or #name > 64 then
			return false
		end
		lists[name] = type(list) == "table" and next(list) ~= nil and { till = now() + LEASE, labels = clean(list) } or nil
		return Page.works and lists[name] ~= nil and type(camera) == "table" and type(camera.get) == "function"
	end)
end

local function position()
	local self = me()
	local p = self and player(self.id)
	return p and p.pos
end

local function hidden(): boolean
	return not Page.works or not XEL.player or Page.clear() or (type(IsTitleOverlayOpen) == "function" and IsTitleOverlayOpen() == true)
end

on("tick", function()
	local t = now()
	local all, texts = {}, {}
	for name, l in lists do
		if l.till < t then
			lists[name] = nil
		else
			for _, label in l.labels do
				if #all < MOST then
					table.insert(all, label)
				end
			end
		end
	end
	table.sort(all, function(a, b)
		return a.text < b.text or (a.text == b.text and (a.x < b.x or (a.x == b.x and a.y < b.y)))
	end)
	for i, l in all do
		texts[i] = l.text
	end
	local key = table.concat(texts, "\n")
	if key ~= listed then
		listed, order = key, all
		Page.show("worldLabels", { list = texts })
	end
	if #order == 0 then
		placed = ""
		return
	end
	local cam = not hidden() and type(camera) == "table" and type(camera.get) == "function" and camera.get() or nil
	local from = cam and (position() or cam)
	local at = {}
	for i, l in order do
		local x, y, a = 0, 0, 0
		if cam then
			local sx, sy = WorldLabels.project(cam, l)
			if sx and math.abs(sx) < FAR and math.abs(sy) < 1.5 then
				x, y = math.round(sx * 1000) / 1000, math.round(sy * 1000) / 1000
				a = math.round(WorldLabels.alpha(XEL.distance(l, from), l.range) * 20) / 20
			end
		end
		at[i * 3 - 2], at[i * 3 - 1], at[i * 3] = x, y, a
	end
	local now_placed = table.concat(at, ",")
	-- Only what changed, at most thirty times a second; once a second anyway, for a page that just came back.
	if (now_placed ~= placed and t - sent_at >= EVERY) or t - sent_at >= 1 then
		placed, sent_at = now_placed, t
		Page.send({ action = "worldLabelsAt", at = at })
	end
end)
