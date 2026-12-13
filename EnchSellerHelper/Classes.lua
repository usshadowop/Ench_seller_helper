--[[
	Ench Seller Helper  -  class whispers (0.20.0, the owner's call): a whisper of its own for each class, with its own
	enchants, so a Paladin is whispered one thing and a Warlock another.

	* db.classWhispers[CLASS] = { on, message, enchants = { recipeID, ... } } (CLASS: the game's class file name,
	  "PALADIN"). The enchants are in order: {enchant1} is the first. "Use ticked" takes the main window's ticked
	  enchants, in the order ticked.
	* Whispering someone whose class is known (the whisper list, the Name box when they are on the list, the Whisper
	  target macro) sends their class's whisper instead of the ticked list, while that class's is on and has an
	  enchant this character knows. A row's own Whisper (one enchant picked) still sends that enchant. The core takes
	  "class:PALADIN" wherever a recipeID goes (ESH.classOf), so the check and "Whisper again?" work the same.
	* The message: empty means the main window's Whisper line. 1, 2, 3 and All as on the main window's lines; kept as
	  you type.
	* (0.24.0) On the right, every enchant you know with its variable ({bracer1}, Enchants.var): a click puts it in
	  the message where the cursor is, and that enchant's link goes there, whether it is among the class's enchants
	  or not. A class whose own message names an enchant this way needs no enchants of its own.
	* One line per click, as every whisper: the owner's no-spam rule.
	* The class list is the game's (GetNumClasses, GetClassInfo). Forever's client knows all thirteen classes
	  (UICharacterClassConstantsDocumentation.lua, forever branch); which of them can be played there the code does
	  not say, so the list is not trimmed.
	* (0.28.0, the owner's call) The stats each class wants: a line beside the picked class's name says them, by
	  spec where the specs differ, and its enchants (its own and the list on the right) that give one are gold with
	  a light gold band; hover one to see which specs want it. C.WANTS is the table, C.statOf reads an enchant's
	  stat from its name. Sources, all written for WoW Forever (December 2026): Timesaver.gg's "WoW Forever Best
	  Enchants for Every Spec" (the enchant it picks for each slot of all 27 specs), Warcraft Tavern's Forever
	  "Stats & Attributes Guide" (what each stat gives each class), and Icy Veins' Forever stat priority pages
	  (Retribution: spell power and strength; Balance: spell power and intellect). Classes Forever does not have
	  get no line and no highlights.
]]

local ESH = _G.EnchSellerHelper
local C = {}
ESH.Classes = C
local Tip, Button = ESH.tip, ESH.button

-------------------------------------------------------------------------------
-- The data
-------------------------------------------------------------------------------

-- the game's classes, in its order: { { file = "WARRIOR", name = "Warrior" }, ... }
function C.list()
	if C.cached then return C.cached end
	local list = {}
	-- (0.37.1) every class ID up to 13, past GetNumClasses: the owner saw no Druid (class ID 11) in a list cut at it
	local n = math.max((GetNumClasses and GetNumClasses()) or 0, 13)
	local seen = {}
	for i = 1, n do
		local name, file = GetClassInfo(i)
		if type(file) == "string" and file ~= "" and not seen[file] then seen[file] = true; list[#list + 1] = { file = file, name = name or file } end
	end
	if #list > 0 then C.cached = list end
	return list
end

function C.name(file)
	for _, c in ipairs(C.list()) do if c.file == file then return c.name end end
	return (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[file]) or tostring(file)
end

function C.color(file)
	local c = file and ((C_ClassColor and C_ClassColor.GetClassColor and C_ClassColor.GetClassColor(file)) or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[file]))
	if type(c) == "table" and c.r then return c.r, c.g, c.b end
	return 1, 1, 1
end

-- a class's whisper; make: start one (on, no message, no enchants) when it has none
function C.get(file, make)
	local all = ESH.db and ESH.db.classWhispers
	if type(all) ~= "table" or not file then return nil end
	if make and type(all[file]) ~= "table" then all[file] = { on = true, message = "", enchants = {} } end
	local set = all[file]
	if type(set) ~= "table" then return nil end
	if type(set.enchants) ~= "table" then set.enchants = {} end
	return set
end

-- the links of a class's enchants this character knows, in order
function C.links(file)
	local links, set = {}, C.get(file)
	if not set then return links end
	for _, id in ipairs(set.enchants) do
		if ESH.Enchants.get(id) then links[#links + 1] = ESH.Enchants.link(id) end
	end
	return links
end

-- (0.24.0) true when the class's own message names an enchant by its variable ({bracer1})
function C.named(file)
	local set = C.get(file)
	return set ~= nil and type(set.message) == "string" and ESH.hasNamed(set.message)
end

-- the id to whisper someone of this class with ("class:PALADIN"), or nil when their class has no whisper on
function C.whisperFor(file)
	local set = file and C.get(file)
	if set and set.on and (#C.links(file) > 0 or C.named(file)) then return "class:" .. file end
	return nil
end

-- true when any class has its whisper on
function C.any()
	if not (ESH.db and type(ESH.db.classWhispers) == "table") then return false end
	for file in pairs(ESH.db.classWhispers) do if C.whisperFor(file) then return true end end
	return false
end

-- the class's message as typed; empty: the Whisper line
function C.template(file)
	local set = C.get(file)
	local t = set and type(set.message) == "string" and ESH.trim(set.message) or ""
	if t ~= "" then return t end
	return (ESH.lineFor("WHISPER"))
end

-- the class's line as it goes out, or nil and why
function C.messageFor(file)
	if not C.get(file) then return nil, ("there is no whisper for %s"):format(C.name(file)) end
	local links = C.links(file)
	if #links == 0 and not C.named(file) then
		return nil, ("no enchants picked for %s: tick them in the main window, then Use ticked in Classes, or click one in the list on the right of Classes"):format(C.name(file))
	end
	return C.fill(file, C.template(file), links)
end

-- (0.26.0) the recipeIDs of the class's enchants this character knows, in the order of C.links (for {price} ...)
function C.ids(file)
	local ids, set = {}, C.get(file)
	if not set then return ids end
	for _, id in ipairs(set.enchants) do
		if ESH.Enchants.get(id) then ids[#ids + 1] = id end
	end
	return ids
end

-- ESH.fill, with the class's own words when a number has no enchant
function C.fill(file, template, links)
	local out, why, left = ESH.fill(template, links, C.ids(file), ESH.priceAfterFor("WHISPER")) -- (0.47.0: the Whisper row's price tick)
	if out then return out, why, left end
	for d in template:gmatch(ESH.SLOT) do
		local k = tonumber(d)
		if k and not links[k] then
			return nil, ("the message has {enchant%s}, but %s has %d enchant%s: add more with Use ticked, or take {enchant%s} out"):format(
				d, C.name(file), #links, #links == 1 and "" or "s", d)
		end
	end
	return nil, why
end

-------------------------------------------------------------------------------
-- (0.28.0) The stats each class wants
-------------------------------------------------------------------------------

C.STAT_NAMES = {
	STR = "Strength", AGI = "Agility", STA = "Stamina", INT = "Intellect", SPI = "Spirit", STATS = "All stats",
	HEAL = "Healing", SPELL = "Spell power", FIRE = "Fire power", FROST = "Frost power", SHADOW = "Shadow power",
	ARCANE = "Arcane power", NATURE = "Nature power", WEAPON = "Weapon damage", DEF = "Defense", BLOCK = "Block",
	HEALTH = "Health",
}

-- class -> { { spec name (nil: the whole class), { stat, ... most wanted first } }, ... } (sources: the header)
C.WANTS = {
	WARRIOR = { { "Arms/Fury", { "STR", "AGI", "STATS", "WEAPON" } }, { "Protection", { "AGI", "STA", "STATS", "DEF", "BLOCK", "HEALTH", "WEAPON" } } },
	PALADIN = { { "Holy", { "INT", "HEAL", "SPI", "STA" } }, { "Protection", { "STA", "DEF", "SPELL", "HEALTH", "BLOCK" } }, { "Retribution", { "STR", "AGI", "STATS", "SPELL", "WEAPON" } } },
	HUNTER = { { nil, { "AGI", "STATS" } } },
	ROGUE = { { nil, { "AGI", "STATS", "WEAPON" } } },
	PRIEST = { { "Holy/Discipline", { "INT", "HEAL", "SPI" } }, { "Shadow", { "INT", "SPELL", "SHADOW", "SPI" } } },
	SHAMAN = { { "Elemental", { "INT", "SPELL", "NATURE", "STA" } }, { "Enhancement", { "STR", "AGI", "STATS", "WEAPON" } }, { "Restoration", { "INT", "HEAL", "SPI", "STA" } } },
	MAGE = { { nil, { "INT", "SPELL", "FIRE", "FROST", "ARCANE", "STA" } } },
	WARLOCK = { { nil, { "INT", "SPELL", "SHADOW", "STA", "STATS" } } },
	DRUID = { { "Balance", { "INT", "SPELL", "ARCANE", "STA" } }, { "Feral", { "AGI", "STR", "STATS", "STA", "WEAPON" } }, { "Restoration", { "INT", "HEAL", "SPI", "STATS" } } },
}

-- the words in an enchant's name (after "Enchant Bracer - ") that say its stat, first match wins
local STAT_WORDS = {
	{ "stats", "STATS" }, { "strength", "STR" }, { "agility", "AGI" }, { "stamina", "STA" }, { "intellect", "INT" },
	{ "spirit", "SPI" }, { "healing", "HEAL" }, { "spell%s?power", "SPELL" }, { "spellblasting", "SPELL" },
	{ "fire power", "FIRE" }, { "frost power", "FROST" }, { "shadow power", "SHADOW" }, { "arcane power", "ARCANE" },
	{ "natur[ea]l? power", "NATURE" }, { "deflection", "DEF" }, { "block", "BLOCK" }, { "health", "HEALTH" },
	{ "crusader", "WEAPON" }, { "striking", "WEAPON" }, { "impact", "WEAPON" }, { "fiery weapon", "WEAPON" },
	{ "lifestealing", "WEAPON" }, { "icy chill", "WEAPON" }, { "unholy", "WEAPON" }, { "demonslaying", "WEAPON" },
}

-- the stat an enchant gives, read from its name ("STR"), or nil (speed, resistance, a gathering skill ...)
function C.statOf(recipeID)
	local e = recipeID and ESH.Enchants.get(recipeID)
	local name = e and e.name
	if type(name) ~= "string" then return nil end
	local what = (name:match("%-%s*(.+)$") or name):lower()
	for _, w in ipairs(STAT_WORDS) do
		if what:find(w[1]) then return w[2] end
	end
	return nil
end

-- the specs of a class that want a stat: a list of spec names ({ "Holy" }; { true } for the whole class); nil: none
function C.wantedBy(file, stat)
	local want = file and stat and C.WANTS[file]
	if not want then return nil end
	local specs = {}
	for _, s in ipairs(want) do
		for _, st in ipairs(s[2]) do
			if st == stat then specs[#specs + 1] = s[1] or true break end
		end
	end
	return #specs > 0 and specs or nil
end

-- the specs of a class that want this enchant's stat, or nil
function C.wants(file, recipeID) return C.wantedBy(file, C.statOf(recipeID)) end

-- "Wants: Intellect, Spell power ..." / "Holy: ... Protection: ..."; "" for a class with no table
function C.wantsText(file)
	local want = file and C.WANTS[file]
	if not want then return "" end
	local parts = {}
	for _, s in ipairs(want) do
		local names = {}
		for _, st in ipairs(s[2]) do names[#names + 1] = C.STAT_NAMES[st] or st end
		parts[#parts + 1] = ("|cffffd100%s:|r %s"):format(s[1] or "Wants", table.concat(names, ", "))
	end
	return table.concat(parts, "   ")
end

-- the tooltip line for an enchant this class wants, or nil
function C.wantsTip(file, recipeID)
	local specs = C.wants(file, recipeID)
	if not specs then return nil end
	local stat = C.STAT_NAMES[C.statOf(recipeID)] or "its stat"
	if specs[1] == true then return ("%ss want %s."):format(C.name(file), stat) end
	return ("%s %ss want %s."):format(table.concat(specs, " and "), C.name(file), stat)
end

-- (0.37.0) the owner's ask: the classes an enchant is useful for, as the whisper list's three-letter codes in their
-- colours ("|cff..war|r |cff..pal|r"), in the whisper list's class order; "" when no class wants its stat (speed,
-- resistance, ...). Any spec counts (C.wants).
function C.codesFor(recipeID)
	local stat = C.statOf(recipeID)
	if not stat then return "", 0 end
	local parts = {}
	for _, file in ipairs(ESH.Whisper.CLASS_ORDER) do
		if C.wantedBy(file, stat) then
			local r, g, b = C.color(file)
			parts[#parts + 1] = ("|cff%02x%02x%02x%s|r"):format(r * 255, g * 255, b * 255, ESH.Whisper.classCode(file))
		end
	end
	return table.concat(parts, " "), #parts
end
-- the same with two spaces in front, to go after a name; "" when none
function C.codesAfter(recipeID)
	local t = C.codesFor(recipeID)
	return t ~= "" and ("  " .. t) or ""
end

local GOLD = { 1, 0.82, 0 }
-- paints a row's band and its name's color for the picked class
local function Mark(band, text, recipeID, r, g, b)
	local want = C.selected and recipeID and C.wants(C.selected, recipeID)
	band:SetShown(want ~= nil)
	if want then text:SetTextColor(GOLD[1], GOLD[2], GOLD[3]) else text:SetTextColor(r, g, b) end
	return want ~= nil
end

-------------------------------------------------------------------------------
-- The window: the classes on the left, the picked one's whisper on the right
-------------------------------------------------------------------------------

-- MAIN_W: the classes and the picked class's whisper; (0.24.0) VARS_W more on the right: your enchants by variable
local MAIN_W, VARS_W, HEIGHT, LIST_W, ROW_H, ENCHANT_ROWS, VAR_ROWS = 560, 250, 420, 130, 20, 6, 16
local WIDTH = MAIN_W + VARS_W
local RIGHT_X = 12 + LIST_W + 12

local frame = CreateFrame("Frame", "EnchSellerHelperClassFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
frame:SetSize(WIDTH, HEIGHT)
frame:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
frame:SetFrameStrata("DIALOG")
frame:SetToplevel(true)
frame:SetMovable(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")
frame:SetClampedToScreen(true)
frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
frame:Hide()
ESH.backdrop(frame)
if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "EnchSellerHelperClassFrame") end
C.frame = frame
local body = CreateFrame("Frame", "EnchSellerHelperClassFrameBody", frame)
body:SetPoint("TOPLEFT")
body:SetSize(WIDTH, HEIGHT)
local ui = { classes = {}, enchants = {}, vars = {}, varOffset = 0 }
C.ui = ui
-- the part left of the enchant list: the old window, its right-hand things anchored to it
local main = CreateFrame("Frame", nil, body)
main:SetPoint("TOPLEFT")
main:SetSize(MAIN_W, HEIGHT)

do
	local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	title:SetPoint("TOPLEFT", 12, -10)
	title:SetText("Class whispers")
	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 2, 2)
	close:SetScript("OnClick", function() frame:Hide() end)
	ESH.collapsible(frame, body, HEIGHT)

	-- the right side: the picked class's whisper
	local name = body:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	name:SetPoint("TOPLEFT", RIGHT_X, -36)
	ui.name = name
	-- (0.28.0) the stats the picked class wants, beside its name
	local wants = body:CreateFontString("EnchSellerHelperClassWants", "OVERLAY", "GameFontHighlightSmall")
	wants:SetPoint("TOPLEFT", RIGHT_X + 110, -32)
	wants:SetPoint("RIGHT", main, "RIGHT", -14, 0)
	wants:SetHeight(26)
	wants:SetJustifyH("LEFT")
	wants:SetJustifyV("TOP")
	ui.wants = wants

	local on = CreateFrame("CheckButton", "EnchSellerHelperClassOn", body, "UICheckButtonTemplate")
	on:SetSize(22, 22)
	on:SetPoint("TOPLEFT", RIGHT_X - 4, -58)
	on:SetScript("OnClick", function(self)
		local set = C.get(C.selected, true)
		set.on = self:GetChecked() and true or false
		ESH.refresh()
	end)
	local onText = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	onText:SetPoint("LEFT", on, "RIGHT", 2, 0)
	ui.on, ui.onText = on, onText

	local label = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	label:SetPoint("TOPLEFT", RIGHT_X, -92)
	label:SetText("Message:")
	local edit = CreateFrame("EditBox", "EnchSellerHelperClassMessage", body, "InputBoxTemplate")
	edit:SetSize(MAIN_W - RIGHT_X - 60 - 188, 20) -- (0.29.0: 36 less, for Cut; 0.45.0: 44 less, for Price)
	edit:SetPoint("TOPLEFT", RIGHT_X + 58, -87)
	edit:SetAutoFocus(false)
	edit:SetMaxLetters(ESH.MAX_CHAT)
	local hint = edit:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	hint:SetPoint("LEFT", 2, 0)
	hint:SetText("empty: your Whisper line")
	ui.edit, ui.hint = edit, hint
	local function Keep(self)
		if not C.selected then return end
		C.get(C.selected, true).message = ESH.trim(self:GetText())
		ESH.refresh()
	end
	-- (0.24.0) puts text ({bracer1}) in the message where the cursor is, and keeps it
	function C.put(text)
		if not C.selected then return end
		ESH.Window.putText(edit, text)
		Keep(edit)
	end
	local before
	edit:SetScript("OnEditFocusGained", function() local set = C.get(C.selected); before = set and set.message or "" end)
	edit:SetScript("OnTextChanged", function(self, userInput)
		if userInput then Keep(self) end
		hint:SetShown((self:GetText() or "") == "")
		C.paintLine()
	end)
	edit:SetScript("OnEnterPressed", function(self) Keep(self); self:ClearFocus() end)
	edit:SetScript("OnEscapePressed", function(self) self:SetText(before or ""); Keep(self); self:ClearFocus() end)
	Tip(edit, "What this class is whispered. {enchant1}, {enchant2} ... are its enchants below, in order; {enchant} is the ones without a number. {bracer1}, {boots2} ... (the list on the right) is that enchant, whether it is below or not. Empty: your Whisper line from the main window, with these enchants. Kept as you type.")
	local prev = edit
	for n = 1, 3 do
		local b = Button(body, tostring(n), 22, "EnchSellerHelperClassSlot" .. n)
		b:SetPoint("LEFT", prev, "RIGHT", n == 1 and 6 or 2, 0)
		b:SetScript("OnClick", function() if C.selected then ESH.Window.putSlot(edit, n); Keep(edit) end end)
		Tip(b, ("Puts {enchant%d} in the message, where the cursor is: this class's enchant number %d below."):format(n, n))
		prev = b
	end
	local all = Button(body, "All", 30, "EnchSellerHelperClassSlotAll")
	all:SetPoint("LEFT", prev, "RIGHT", 2, 0)
	all:SetScript("OnClick", function()
		local set = C.selected and C.get(C.selected)
		if not set then return end
		ESH.Window.putAll(edit)
		Keep(edit)
	end)
	Tip(all, "Puts {enchant} in the message, where the cursor is: every one of this class's enchants below, with \" / \" between them. For your own words between them, use the 1, 2 and 3 buttons.")
	-- (0.29.0) Cut: puts {cut} in (the enchant's price at the universal cut)
	local cut = Button(body, "Cut", 34, "EnchSellerHelperClassSlotCut")
	cut:SetPoint("LEFT", all, "RIGHT", 2, 0)
	cut:SetScript("OnClick", function() if C.selected then ESH.Window.putText(edit, "{cut}"); Keep(edit) end end)
	Tip(cut, "Puts {cut} in the message, where the cursor is: the enchant's price at your universal cut (Settings), with the cut in brackets. With several enchants, it lists each one's price in order; {cut1}, {cut2} ... for one each.")
	-- (0.45.0) Price: puts {price} in (the scanned mat cost; with the cut when Settings' Price modifier is ticked)
	local price = Button(body, "Price", 42, "EnchSellerHelperClassSlotPrice")
	price:SetPoint("LEFT", cut, "RIGHT", 2, 0)
	price:SetScript("OnClick", function() if C.selected then ESH.Window.putText(edit, "{price}"); Keep(edit) end end)
	Tip(price, "Puts {price} in the message, where the cursor is: the enchant's price from the auction house mat scan; with Price modifier ticked in Settings, with your cut on it. With several enchants, it lists each one's price in order; {price1}, {price2} ... for one each.")

	-- the class's enchants, in order
	local elabel = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	elabel:SetPoint("TOPLEFT", RIGHT_X, -124)
	elabel:SetText("Its enchants, in order:")
	local use = Button(body, "Use ticked", 90, "EnchSellerHelperClassUseTicked")
	use:SetPoint("TOPRIGHT", main, "TOPRIGHT", -14, -118)
	use:SetScript("OnClick", function() C.useTicked() end)
	Tip(use, "Takes the enchants ticked in the main window, in the order you ticked them, as this class's enchants (the ones it had are replaced).")
	local clear = Button(body, "Clear", 60, "EnchSellerHelperClassClear")
	clear:SetPoint("RIGHT", use, "LEFT", -6, 0)
	clear:SetScript("OnClick", function()
		local set = C.selected and C.get(C.selected)
		if set then set.enchants = {} ESH.refresh() end
	end)
	Tip(clear, "Takes every enchant off this class's whisper.")
	for i = 1, ENCHANT_ROWS do
		local row = CreateFrame("Frame", nil, body)
		row:SetSize(MAIN_W - RIGHT_X - 14, ROW_H)
		row:SetPoint("TOPLEFT", RIGHT_X, -146 - (i - 1) * ROW_H)
		local band = row:CreateTexture(nil, "BACKGROUND")
		band:SetAllPoints()
		band:SetColorTexture(1, 0.82, 0, 0.12)
		band:Hide()
		row.band = band
		row:EnableMouse(true)
		Tip(row, function(self) return self.id and C.selected and C.wantsTip(C.selected, self.id) end)
		local num = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		num:SetPoint("LEFT", 0, 0)
		num:SetWidth(16)
		num:SetJustifyH("RIGHT")
		num:SetText(i .. ".")
		local icon = row:CreateTexture(nil, "ARTWORK")
		icon:SetSize(16, 16)
		icon:SetPoint("LEFT", 20, 0)
		-- (0.36.0) the skill-up arrow, as in the main window (ESH.makeSkill)
		local skill = ESH.makeSkill(row)
		skill:SetPoint("LEFT", icon, "RIGHT", 0, 0)
		row.skill = skill
		local text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		text:SetPoint("LEFT", skill, "RIGHT", 2, 0)
		text:SetPoint("RIGHT", row, "RIGHT", -28, 0)
		text:SetJustifyH("LEFT")
		text:SetWordWrap(false)
		local x = Button(row, "x", 22, "EnchSellerHelperClassRemove" .. i)
		x:SetPoint("RIGHT", 0, 0)
		x:SetScript("OnClick", function()
			local set = C.selected and C.get(C.selected)
			if set and set.enchants[i] then table.remove(set.enchants, i) ESH.refresh() end
		end)
		Tip(x, "Take this enchant off the class's whisper.")
		row.icon, row.text, row.x = icon, text, x
		ui.enchants[i] = row
	end
	local more = body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	more:SetPoint("TOPLEFT", RIGHT_X + 20, -146 - ENCHANT_ROWS * ROW_H)
	ui.more = more

	local preview = body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	preview:SetPoint("TOPLEFT", RIGHT_X, -300)
	preview:SetPoint("RIGHT", main, "RIGHT", -14, 0)
	preview:SetJustifyH("LEFT")
	preview:SetJustifyV("TOP")
	preview:SetHeight(56)
	ui.preview = preview

	local info = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	info:SetPoint("BOTTOMLEFT", RIGHT_X, 14)
	info:SetPoint("RIGHT", main, "RIGHT", -14, 0)
	info:SetJustifyH("LEFT")
	info:SetText("Someone of this class is whispered this from the whisper list (bar's Whisper, Name box) and the Whisper target macro, instead of the ticked list. One line per click; the check and \"Whisper again?\" work as always.")
	ui.info = info

	-- (0.24.0) the far right: every enchant you know with its variable; a click puts it in the message
	local vlabel = body:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	vlabel:SetPoint("TOPLEFT", MAIN_W, -36)
	vlabel:SetText("Your enchants")
	local vhint = body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	vhint:SetPoint("TOPLEFT", MAIN_W, -52)
	vhint:SetText("Gold: what this class wants. Click one to put it in.")
	local vars = CreateFrame("Frame", nil, body)
	vars:SetPoint("TOPLEFT", MAIN_W - 4, -66)
	vars:SetSize(VARS_W - 10, VAR_ROWS * ROW_H)
	vars:EnableMouseWheel(true)
	vars:SetScript("OnMouseWheel", function(_, delta)
		ui.varOffset = math.max(0, ui.varOffset - delta * 3)
		C.paintVars()
	end)
	for i = 1, VAR_ROWS do
		local b = CreateFrame("Button", "EnchSellerHelperClassVar" .. i, vars)
		b:SetSize(VARS_W - 14, ROW_H)
		b:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
		b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
		local band = b:CreateTexture(nil, "BACKGROUND")
		band:SetAllPoints()
		band:SetColorTexture(1, 0.82, 0, 0.12)
		band:Hide()
		b.band = band
		local v = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		v:SetPoint("LEFT", 4, 0)
		v:SetWidth(72) -- (0.36.0: 6 less, for the arrow)
		v:SetJustifyH("LEFT")
		v:SetWordWrap(false)
		-- (0.36.0) the skill-up arrow, as in the main window
		local skill = ESH.makeSkill(b)
		skill:SetPoint("LEFT", 76, 0)
		b.skill = skill
		local n = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		n:SetPoint("LEFT", 104, 0)
		n:SetPoint("RIGHT", b, "RIGHT", -2, 0)
		n:SetJustifyH("LEFT")
		n:SetWordWrap(false)
		b:SetScript("OnClick", function(self) C.putVar(self.id) end)
		Tip(b, function(self)
			local e = self.id and ESH.Enchants.get(self.id)
			if not e then return end
			local want = C.selected and C.wantsTip(C.selected, self.id)
			return ("{%s} is %s.%s\n\nClick to put it in %s's message where the cursor is: its link goes there."):format(
				ESH.Enchants.var(self.id), e.name, want and ("\n|cffffd100" .. want .. "|r") or "", C.selected and C.name(C.selected) or "the class")
		end)
		b.var, b.name = v, n
		ui.vars[i] = b
	end
	ui.varsEmpty = body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	ui.varsEmpty:SetPoint("TOPLEFT", MAIN_W, -72)
	ui.varsEmpty:SetText("None yet: open Enchanting once.")
	ui.varsMore = body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	ui.varsMore:SetPoint("TOPLEFT", MAIN_W, -70 - VAR_ROWS * ROW_H)

	-- the left side: one button per class, the game's list
	for i, c in ipairs(C.list()) do
		local b = CreateFrame("Button", "EnchSellerHelperClass" .. c.file, body)
		b:SetSize(LIST_W, ROW_H)
		b:SetPoint("TOPLEFT", 12, -36 - (i - 1) * ROW_H)
		b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
		local sel = b:CreateTexture(nil, "BACKGROUND")
		sel:SetAllPoints()
		sel:SetColorTexture(0.2, 0.5, 1, 0.25)
		sel:Hide()
		local check = b:CreateTexture(nil, "ARTWORK")
		check:SetSize(14, 14)
		check:SetPoint("LEFT", 2, 0)
		check:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
		local text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		text:SetPoint("LEFT", 20, 0)
		text:SetText(c.name)
		text:SetTextColor(C.color(c.file))
		b:SetScript("OnClick", function() C.select(c.file) end)
		Tip(b, function()
			local id = C.whisperFor(c.file)
			return id and ("%s are whispered their own line. Click to change it."):format(c.name) or ("Click to give %s a whisper of their own."):format(c.name)
		end)
		b.file, b.sel, b.check, b.text = c.file, sel, check, text
		ui.classes[#ui.classes + 1] = b
	end
end

-- (0.24.0) the enchants you know, by slot and name (the main window's order; with All recipes, the rest too)
function C.varIDs()
	local ids = {}
	for _, r in ipairs(ESH.Enchants.rows(ESH.db and ESH.db.showAll, "")) do
		if r.id then ids[#ids + 1] = r.id end
	end
	return ids
end

function C.paintVars()
	if not (ESH.db and frame:IsShown()) then return end
	local ids = C.varIDs()
	ui.varOffset = math.max(0, math.min(ui.varOffset, math.max(0, #ids - VAR_ROWS)))
	for i, b in ipairs(ui.vars) do
		local id = ids[ui.varOffset + i]
		b.id = id
		if id then
			local e = ESH.Enchants.get(id)
			b.var:SetText("{" .. tostring(ESH.Enchants.var(id)) .. "}")
			b.name:SetText((tostring(e and e.name or id):gsub("^Enchant ", "")) .. ESH.countText(id) .. C.codesAfter(id))
			ESH.paintSkill(b.skill, id)
			Mark(b.band, b.name, id, 1, 1, 1)
			b:Show()
		else
			b:Hide()
		end
	end
	ui.varsEmpty:SetShown(#ids == 0)
	local below = #ids - ui.varOffset - VAR_ROWS
	ui.varsMore:SetText(below > 0 and ("%d more: scroll the list"):format(below) or "")
end

-- (0.24.0) puts an enchant's variable in the picked class's message
function C.putVar(recipeID)
	local v = recipeID and ESH.Enchants.var(recipeID)
	if v then C.put("{" .. v .. "}") end
end

-- the line under the enchants: what this class is whispered, as typed now
function C.paintLine()
	if not (ESH.db and frame:IsShown() and C.selected) then return end
	local file = C.selected
	local links = C.links(file)
	local typed = ESH.trim(ui.edit:GetText() or "")
	if typed == "" then typed = (ESH.lineFor("WHISPER")) end
	local name = C.name(file)
	if #links == 0 and not ESH.hasNamed(ui.edit:GetText()) then -- (as C.named: the class's own message)
		ui.preview:SetText(("No enchants for %s yet: tick them in the main window, then Use ticked, or click one on the right to put it in the message."):format(name))
		return
	end
	local out, why, left = C.fill(file, typed, links)
	if not out then
		ui.preview:SetText(("|cffff6060%s will not be whispered: %s|r"):format(name, tostring(why)))
		return
	end
	local len = ("%d/%d"):format(#out, ESH.MAX_CHAT)
	if #out > ESH.MAX_CHAT then len = "|cffff6060" .. len .. "|r" end
	local set = C.get(file)
	local off = (set and not set.on) and "  |cffff8800(off: tick the box above to use it)|r" or ""
	local leftOut = (left and left > 0) and ("  |cff888888(leaves out %d)|r"):format(left) or ""
	ui.preview:SetText(("%s are whispered (%s): |cffffffff%s|r%s%s"):format(name, len, out, leftOut, off))
end

function C.refresh()
	if not (ESH.db and frame:IsShown()) then return end
	if not C.selected then
		for _, c in ipairs(C.list()) do if C.whisperFor(c.file) then C.selected = c.file break end end
		C.selected = C.selected or (C.list()[1] and C.list()[1].file)
	end
	for _, b in ipairs(ui.classes) do
		b.sel:SetShown(b.file == C.selected)
		b.check:SetShown(C.whisperFor(b.file) ~= nil)
	end
	local file = C.selected
	if not file then return end
	local set = C.get(file)
	local name = C.name(file)
	ui.name:SetText(name)
	ui.name:SetTextColor(C.color(file))
	ui.wants:SetText(C.wantsText(file))
	ui.on:SetChecked((set == nil) or set.on and true or false)
	ui.onText:SetText(("Whisper %s this instead of the ticked list"):format(name))
	if not ui.edit:HasFocus() then ui.edit:SetText(set and set.message or "") end
	ui.hint:SetShown((ui.edit:GetText() or "") == "")
	local ids = set and set.enchants or {}
	for i, row in ipairs(ui.enchants) do
		local id = ids[i]
		if id then
			local e = ESH.Enchants.get(id)
			row.icon:SetTexture(e and e.icon or "Interface\\Icons\\Trade_Engraving")
			row.text:SetText(e and (e.name .. ESH.countText(id) .. C.codesAfter(id)) or ("|cff888888recipe %d (not known on this character)|r"):format(id))
			ESH.paintSkill(row.skill, e and id)
			row.id = id
			Mark(row.band, row.text, id, 1, 1, 1)
			row:Show()
		else
			row:Hide()
		end
	end
	ui.more:SetText(#ids > ENCHANT_ROWS and ("and %d more"):format(#ids - ENCHANT_ROWS) or (#ids == 0 and "None yet: tick enchants in the main window, then Use ticked (or name them in the message from the right)." or ""))
	C.paintLine()
	C.paintVars()
end
table.insert(ESH.refreshers, C.refresh)

function C.select(file)
	if ui.edit:HasFocus() then ui.edit:ClearFocus() end
	C.selected = file
	C.refresh()
end

-- the ticked enchants become the picked class's, in the order ticked
function C.useTicked()
	if not C.selected then return end
	local ids = ESH.Enchants.tickedIDs()
	if #ids == 0 then
		ESH.print("Tick the enchants for %s in the main window first, in the order you want them, then Use ticked.", C.name(C.selected))
		return
	end
	local set = C.get(C.selected, true)
	set.enchants = {}
	for i, id in ipairs(ids) do set.enchants[i] = id end
	ESH.refresh()
end

function C.open()
	frame:Show()
	ESH.syncCollapsed(frame)
	C.refresh()
end
function C.close() frame:Hide() end
function C.toggle() if frame:IsShown() then frame:Hide() else C.open() end end
