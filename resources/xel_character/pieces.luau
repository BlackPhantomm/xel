-- What a look is, for both sides. A look is kept as {part = hash}: face is the head, the other parts
-- are those of looks.luau. Nothing in it is trusted before Pieces.checked has read it.

Pieces = {}

-- The tabs of the screen, and what each has. `none`: it can be left out.
Pieces.tabs = {
	{ id = "face", icon = "face", focus = "face", parts = { "face" } },
	{ id = "skin", icon = "skin", focus = "face", parts = { "skin" } },
	{ id = "hair", icon = "hair", focus = "face", parts = { "hair", "haircolor", "brows", "browscolor" } },
	{ id = "beard", icon = "beard", focus = "face", parts = { "beard", "beardcolor" } },
	{ id = "makeup", icon = "makeup", focus = "face", parts = { "lips", "liner", "shadow", "blush" }, only = "f" },
	{ id = "body", icon = "body", focus = "body", parts = { "weight", "muscle", "arms", "hips", "thighs" } },
	{ id = "tattoos", icon = "tattoo", focus = "body", short = true, parts = { "tattooneck", "tattooleft", "tattooright", "tattoochest", "tattooback", "tattoolegl", "tattoolegr" } },
	{ id = "outfit", icon = "outfit", focus = "body", parts = { "top", "legs", "shoes" } },
}
Pieces.kind = { skin = "tones", haircolor = "tones", browscolor = "tones", beardcolor = "tones", weight = "steps", muscle = "steps", arms = "steps", hips = "steps", thighs = "steps" }
local OPTIONAL = { hair = true, beard = true, lips = true, liner = true, shadow = true, blush = true }
local NEEDED = { "haircolor", "brows", "browscolor", "top", "legs", "shoes" }

function Pieces.optional(part: string): boolean
	return OPTIONAL[part] == true or part:sub(1, 6) == "tattoo"
end

local function hash_of(option): string
	return type(option) == "table" and option[1] or option
end
Pieces.hash = hash_of

-- sex -> part -> hash -> true, and sex -> head -> its line.
local known, heads = {}, {}
for sex, one in Looks do
	known[sex], heads[sex] = {}, {}
	for _, f in one.faces do
		heads[sex][f[1]] = f
	end
	for part, list in one.parts do
		known[sex][part] = {}
		for _, option in list do
			known[sex][part][hash_of(option)] = true
		end
	end
end

-- Whether one piece takes the place of another by itself: those of one kind do, but a shirt goes over
-- a t-shirt. `kinds` in looks.luau says where in a part each kind ends.
function Pieces.alike(sex: string, part: string, a: string?, b: string?): boolean
	local kinds = Looks[sex].kinds[part]
	local function kind(hash)
		local at = 0
		for i, option in Looks[sex].parts[part] do
			if hash_of(option) == hash then
				at = i
			end
		end
		for k, till in kinds or {} do
			if at <= till then
				return k
			end
		end
		return 0
	end
	return a ~= nil and b ~= nil and kind(a) == kind(b)
end

function Pieces.model(sex: string): string
	return Looks[sex].model
end

local function middle(list)
	return list and hash_of(list[math.ceil(#list / 2)])
end

-- Someone to begin with, dressed.
function Pieces.first(sex: string)
	local one = Looks[sex]
	local look = { face = one.faces[1][1], skin = one.faces[1][7], hair = hash_of(one.parts.hair[1]) }
	for _, part in NEEDED do
		look[part] = one.parts[part] and hash_of(one.parts[part][1])
	end
	if one.parts.beardcolor then
		look.beardcolor = hash_of(one.parts.beardcolor[1])
	end
	for _, part in { "weight", "muscle", "arms", "hips", "thighs" } do
		look[part] = middle(one.parts[part])
	end
	return look
end

-- The look with only what there is, and nothing that has to be there missing: whatever comes
-- in, a whole and dressed person comes out.
function Pieces.checked(sex: string, look, drop)
	local out = Pieces.first(sex)
	if type(look) ~= "table" then
		return out
	end
	local ok = function(hash)
		return type(hash) == "string" and not (drop and drop[hash])
	end
	if ok(look.face) and heads[sex][look.face] then
		out.face = look.face
		out.skin = heads[sex][look.face][7]
	end
	for part, list in known[sex] do
		if ok(look[part]) and list[look[part]] then
			out[part] = look[part]
		elseif Pieces.optional(part) then
			out[part] = nil
		end
	end
	return out
end

-- Every piece the game has to make them from.
function Pieces.list(sex: string, look): { string }
	local one, f = Looks[sex], heads[sex][look.face]
	local out, have = {}, {}
	local add = function(hash)
		if hash and not have[hash] then
			have[hash] = true
			table.insert(out, hash)
		end
	end
	for i = 1, 6 do
		add(f[i])
	end
	for _, hash in one.under do
		add(hash)
	end
	for _, hash in one.lashes do
		add(hash)
	end
	for part, hash in look do
		if part ~= "face" and not (part == "beardcolor" and not look.beard) then
			add(hash)
		end
	end
	return out
end
