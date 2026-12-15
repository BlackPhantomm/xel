-- The same menus and forms without the browser page: drawn by the platform's own
-- text panel, worked with the keys. For games where the page can't open (no
-- WebView2, some Linux setups), so nobody is locked out of a server.

-- The game gets no keys while anything here wants them: a menu in text, a form, someone
-- lying on the ground. The platform knows one wish for the whole resource, so they add up.
local holding = {}
function HoldKeys(why: string, on_: boolean)
	holding[why] = on_ or nil
	input.capture(next(holding) ~= nil)
end

TextUI = {}

local open = nil -- {id, title, rows..., done}

local function close()
	if not open then
		return
	end
	open = nil
	HoldKeys("menu", false)
	input.text(false)
	ui.hide("left")
end

local function finish(value)
	local id = open and open.id
	close()
	if id then
		net.emit("xel:ui:result", id, value)
	end
end

function TextUI.isOpen(): boolean
	return open ~= nil
end

local WIDTH, VISIBLE = 46, 14

local function cut(text: any, length: number): string
	text = tostring(text or "")
	local stop = utf8.offset(text, length + 1)
	return stop and text:sub(1, stop - 1) or text
end

-- A list with one row lit, scrolled so it stays in view.
local function draw_list(title: string, subtitle: string?, items, at: number)
	local rows = { { band = "title", spans = { { 1, cut(title, WIDTH - 2) } } } }
	if subtitle then
		table.insert(rows, { band = "head", spans = { { 1, cut(subtitle, WIDTH - 2), "dim" } } })
	end
	local first = math.clamp(at - VISIBLE // 2, 1, math.max(1, #items - VISIBLE + 1))
	for i = first, math.min(#items, first + VISIBLE - 1) do
		local item = items[i]
		local spans = { { 1, cut(item.label, WIDTH - 14), item.disabled and "dim" or "text" } }
		if item.right then
			table.insert(spans, { WIDTH - 12, cut(item.right, 12), "value" })
		end
		table.insert(rows, { band = i == at and "selected" or "plain", spans = spans })
	end
	local about = items[at] and items[at].description
	if about then
		table.insert(rows, { band = "rule", spans = { { 1, cut(about, WIDTH - 2), "dim" } } })
	end
	if not ui.show("left", WIDTH, rows) then
		return false
	end
	return true
end

function TextUI.menu(id: string, def)
	if open then
		finish(false)
	end
	if #def.items == 0 then
		ui.notify(def.title)
		return net.emit("xel:ui:result", id, false)
	end
	local at = math.clamp(tonumber(def.at) or 1, 1, #def.items)
	open = { id = id, kind = "menu", def = def, at = at }
	HoldKeys("menu", true)
	draw_list(def.title, def.subtitle, def.items, at)
end

-- One field after another.
local function draw_field()
	local f = open.def.fields[open.field]
	if not f then
		local rows = {
			{ band = "title", spans = { { 1, cut(open.def.title, WIDTH - 2) } } },
			{ band = "plain", spans = { { 1, cut(open.def.text or "", WIDTH - 2) } } },
			{ band = "rule", spans = { { 1, "Enter: yes    Esc: no", "dim" } } },
		}
		return ui.show("left", WIDTH, rows)
	end
	if f.type == "select" then
		local items = {}
		for i, o in f.options or {} do
			items[i] = { label = o.label }
		end
		return draw_list(open.def.title, f.label, items, open.at)
	end
	local shown = f.type == "check" and (open.text == "yes" and "[x]" or "[ ]") or open.text .. "_"
	ui.show("left", WIDTH, {
		{ band = "title", spans = { { 1, cut(open.def.title, WIDTH - 2) } } },
		{ band = "head", spans = { { 1, cut(f.label, WIDTH - 2) } } },
		{ band = "selected", spans = { { 1, cut(shown, WIDTH - 2), "value" } } },
		{ band = "rule", spans = { { 1, f.type == "check" and "Space: change    Enter: next" or "Enter: next    Esc: cancel", "dim" } } },
	})
end

local function begin_field()
	local f = open.def.fields[open.field]
	open.at = 1
	open.text = f and f.default ~= nil and tostring(f.default) or ""
	if f and f.type == "check" then
		open.text = f.default == true and "yes" or ""
	end
	local typing = f ~= nil and f.type ~= "select" and f.type ~= "check"
	input.text(typing)
	draw_field()
end

function TextUI.dialog(id: string, def)
	if open then
		finish(false)
	end
	def.fields = def.fields or {}
	open = { id = id, kind = "dialog", def = def, field = 1, values = {} }
	HoldKeys("menu", true)
	begin_field()
end

local function next_field()
	local f = open.def.fields[open.field]
	if f then
		local value: any = open.text
		if f.type == "select" then
			local o = (f.options or {})[open.at]
			value = o and o.value
		elseif f.type == "check" then
			value = open.text == "yes"
		elseif f.type == "number" then
			value = tonumber(open.text)
		end
		if f.required and (value == nil or value == "") then
			return
		end
		open.values[f.name] = value
		open.field += 1
	end
	if open.field > #open.def.fields then
		return finish(open.values)
	end
	begin_field()
end

function TextUI.close(id: string?)
	if open and (id == nil or open.id == id) then
		close()
	end
end

-- "Your turn" for things that only show for a moment.
function TextUI.progress(id: string, def)
	ui.notify(def.label, def.ms)
	set_timeout(def.ms, function()
		net.emit("xel:ui:result", id, true)
	end)
end

on("tick", function()
	if not open then
		return
	end
	local list = if open.kind == "menu"
		then open.def.items
		else (open.def.fields[open.field] or {}).type == "select" and open.def.fields[open.field].options or nil
	if list and #list > 0 then
		local move = input.action_pressed("down") and 1 or input.action_pressed("up") and -1 or 0
		if move ~= 0 then
			open.at = (open.at - 1 + move) % #list + 1
			if open.kind == "menu" then
				draw_list(open.def.title, open.def.subtitle, list, open.at)
			else
				draw_field()
			end
		end
	end
	if open.kind == "menu" then
		if input.action_pressed("accept") then
			if not open.def.items[open.at].disabled then
				finish(open.at)
			end
		elseif input.action_pressed("back") then
			finish(false)
		end
		return
	end
	local f = open.def.fields[open.field]
	if f and f.type ~= "select" and f.type ~= "check" then
		local typed = input.typed()
		for _, code in utf8.codes(typed) do
			if code == 13 then
				return next_field()
			elseif code == 27 then
				return finish(false)
			elseif code == 8 then
				local at = utf8.offset(open.text, -1)
				open.text = at and open.text:sub(1, at - 1) or ""
			elseif code >= 32 and #open.text < 200 then
				open.text ..= utf8.char(code)
			end
		end
		if typed ~= "" then
			draw_field()
		end
		return
	end
	if f and f.type == "check" and input.pressed("space") then
		open.text = open.text == "yes" and "" or "yes"
		draw_field()
	elseif input.action_pressed("accept") then
		next_field()
	elseif input.action_pressed("back") then
		finish(false)
	end
end)

on("resource_stopping", close)
