--[[
	Ench Seller Helper  -  (0.51.0) auto mode: the line picks its own enchants.

	The owner's ask: one tick, and every whisper or message fills itself in, with no ticking:

	* Only enchants you have the materials for right now (Enchants.count > 0: the Enchanting window's own number
	  while it is open, else your bags and the materials kept from the last read).
	* Best skill-up first: orange, then yellow, then green (the arrow the main window shows, Enchants.skillUp), more
	  skill points first within a colour, then the ones that give none; then by name.
	  (0.67.0) The owner's ask: orange and yellow are one group, the cheapest first (Pricing.cost, the raw mat cost;
	  an enchant with no price for a material comes after the priced ones), so the cheap skill-ups are offered first;
	  on the same cost (or none known) orange before yellow, more points first, then by name. Green and none as before.
	* A whisper to someone whose class is known: only the enchants that class wants (Classes.wants, the stats in
	  Classes.WANTS: Intellect for a mage or a priest, Agility for a rogue ...). Say, Yell and Trade (and a whisper to
	  someone of unknown class): every enchant, by the two rules above.
	* (0.80.0) The owner's ask: of two versions of one enchant (same slot, same effect: Enchants.family) that both pass
	  all of the above and the cost limit, only one goes in, and the room goes to something else. (0.81.0, the owner:
	  "skill-ups should always take priority") The one with the better skill-up (orange, yellow, green, none, then more
	  points); on the same skill-up the better version (Enchants.rank). A better one that is left out (no materials, too dear) does not hide the lesser.
	* As many as fit: each enchant in turn goes in when the whole line still fits in chat's 255 characters, else it
	  is skipped and the next is tried.
	* Two ticks of its own: Price (each enchant's price right after it, Pricing.priceAfter: {price}'s figure, so
	  Settings' Price modifier counts) and Cut (each enchant's price at the universal cut, and the cut once after
	  the list: "(25% under AH mat cost)"). An enchant with no price for a material goes in without one.

	The words around the enchants are the line of the button sent (ESH.lineFor), {enchant} being where they go, as
	with the ticked list. With auto mode on, the ticked list is not used: the list bar's Say, Yell, Trade and
	Whisper, the macros and the whisper list send the auto line ("auto", or "auto:MAGE" for a whisper to a mage,
	wherever a recipeID goes; ESH.autoOf). An enchant's own row buttons still send that enchant. Auto mode wins over
	class whispers. Nothing here sends by itself: the send is still the click (ESH.send).

	(0.92.0) All of the above is Auto 1. Auto 2 (making money) and Auto 3 (extra mats): AutoModes.lua.

	(0.87.0) The controls sit on the Auto line's own row, under Whisper (A.buildUI); before, at the left of the list bar.
]]

local ESH = _G.EnchSellerHelper
local A = {}
ESH.Auto = A

ESH.AUTO = "auto" -- stands for the auto line wherever a recipeID goes; "auto:MAGE" for a whisper to a mage

-- true and the class (or nil) when id is the auto line
function ESH.autoOf(id)
	if id == ESH.AUTO then return true, nil end
	local class = type(id) == "string" and id:match("^auto:(.+)$")
	if class then return true, class end
	return false
end

function A.on() return (ESH.db and ESH.db.autoOn) and true or false end
function A.priceOn() return (ESH.db and ESH.db.autoPrice) and true or false end
function A.cutOn() return (ESH.db and ESH.db.autoCut) and true or false end
-- (0.88.0, the owner's yes) Skill ticked: only enchants that give a skill-up (orange, yellow or green) are offered
function A.skillOnly() return (ESH.db and ESH.db.autoSkillOnly) and true or false end
function A.set(key, on)
	ESH.db[key] = on and true or false
	-- (0.55.0) Loc and Cut put their word in the Auto line (or take it out)
	if key == "locOn" then ESH.autoLineWord("loc", on) elseif key == "autoCut" then ESH.autoLineWord("cutnote", on) end
	ESH.refresh()
end

-- (0.76.0, the owner's ask) the cost limit: auto mode leaves out an enchant whose materials for one cast cost more
-- than this (db.autoMaxCost, copper; nil: no limit). An enchant with no price for a material stays in: its cost is
-- not known.
function A.maxCost()
	local n = ESH.db and tonumber(ESH.db.autoMaxCost)
	return (n and n > 0) and n or nil
end
function A.setMaxCost(copper)
	copper = tonumber(copper)
	local was = A.maxCost()
	ESH.db.autoMaxCost = (copper and copper > 0) and math.floor(copper) or nil
	local now = A.maxCost()
	if was ~= now and ESH.Pricing then
		ESH.log("setting", "Auto mode's cost limit: %s (was %s)", now and ESH.Pricing.money(now) or "none", was and ESH.Pricing.money(was) or "none")
	end
	ESH.refresh()
end

-- the id a whisper to someone of this class goes out with
function A.idFor(class)
	return class and (ESH.AUTO .. ":" .. class) or ESH.AUTO
end

-- true when a class has a table of wanted stats (an unknown class is not filtered)
local function Filters(class)
	return class ~= nil and ESH.Classes ~= nil and ESH.Classes.WANTS[class] ~= nil
end

-- The enchants that may go in, best first: enchants (not rods or oils) you have the materials for, that the class
-- wants when one is given. Second value: why there are none.
function A.candidates(class)
	local pick = A.PICK[A.mode()] -- (0.92.0) Auto 2 and 3: AutoModes.lua. Below is Auto 1
	if pick then return pick(class) end
	local E = ESH.Enchants
	local list, have, info = {}, 0, {}
	local limit, over = A.maxCost(), 0
	local skillOnly, flat = A.skillOnly(), 0
	for id, e in pairs(ESH.char and ESH.char.enchants or {}) do
		if e.enchant then
			local n = E.count(id)
			if n and n > 0 then
				have = have + 1
				local d, pts = E.skillUp(id)
				local rank = d or 3
				if skillOnly and not d then
					flat = flat + 1 -- (0.88.0) no skill-up (or the arrows are not read yet): left out
				else
				local cost
				if (rank <= 1 or limit) and ESH.Pricing then cost = ESH.Pricing.cost(id) end
				if limit and cost and cost > limit then
					over = over + 1 -- (0.76.0) dearer than the cost limit: left out
				elseif not Filters(class) or ESH.Classes.wants(class, id) then
					if rank > 1 then cost = nil end -- (the order below prices only orange and yellow)
					info[id] = { rank = rank, group = rank <= 1 and 0 or rank, cost = cost, pts = pts or 0, name = tostring(e.name or "") }
					list[#list + 1] = id
				end
				end
			end
		end
	end
	-- (0.80.0) only one version of each enchant: (0.81.0) the better skill-up, else the better version
	local function Beats(x, y)
		if x.rank ~= y.rank then return x.rank < y.rank end
		if x.pts ~= y.pts then return x.pts > y.pts end
		return x.version > y.version
	end
	local best = {}
	for _, id in ipairs(list) do
		local x = info[id]
		x.family, x.version = E.family(x.name), E.rank(x.name)
		if not best[x.family] or Beats(x, best[x.family]) then best[x.family] = x end
	end
	for i = #list, 1, -1 do
		local x = info[list[i]]
		if Beats(best[x.family], x) then table.remove(list, i) end
	end
	table.sort(list, function(a, b)
		local x, y = info[a], info[b]
		if x.group ~= y.group then return x.group < y.group end
		-- (0.67.0) orange and yellow: priced before unpriced, the cheapest first
		if (x.cost ~= nil) ~= (y.cost ~= nil) then return x.cost ~= nil end
		if x.cost and x.cost ~= y.cost then return x.cost < y.cost end
		if x.rank ~= y.rank then return x.rank < y.rank end
		if x.pts ~= y.pts then return x.pts > y.pts end
		if x.name ~= y.name then return x.name < y.name end
		return a < b
	end)
	if #list > 0 then return list end
	if have == 0 then
		return list, "auto mode found no enchant you have the materials for (the count beside each enchant)"
	end
	if flat >= have then
		return list, "auto mode found no enchant that gives a skill-up among those you have the materials for (the Skill tick beside Max; open Enchanting once so the arrows are read)"
	end
	if over + flat >= have then
		return list, ("auto mode found no enchant at or under your cost limit of %s (the Max box beside Loc)"):format(ESH.Pricing.money(limit))
	end
	return list, ("auto mode found no enchant a %s wants that you have the materials for"):format(ESH.Classes.name(class) or class)
end

-- the figure after an enchant: its price at the cut with Cut ticked, else {price}'s with Price ticked; nil: none
-- (0.86.0) priceAfter: the "$" tick of the button's own line, which counts while auto mode fills that line
local function Figure(id, priceAfter)
	if not ESH.Pricing or not (A.priceOn() or A.cutOn() or priceAfter) then return nil end
	local words = ESH.Pricing.words(id)
	if not words then return nil end
	return A.cutOn() and words.cutMoney or words.price
end

-- the template filled with these enchants, or nil and why
local function Fill(template, ids, figures)
	local links = {}
	for i, id in ipairs(ids) do
		local link = ESH.Enchants.link(id)
		if figures[id] then link = link .. " " .. figures[id] end
		links[i] = link
	end
	local note = (A.cutOn() and ESH.Pricing) and (" (" .. ESH.Pricing.cutNote() .. ")") or ""
	-- (0.55.0) {cutnote} in the line: the cut goes there (nothing with Cut off), not after the list
	local NOTE = "{[Cc][Uu][Tt][Nn][Oo][Tt][Ee]}"
	if template:find(NOTE) then
		local here = note ~= "" and ESH.trim(note) or ""
		template = template:gsub(here == "" and (" ?" .. NOTE) or NOTE, function() return here end)
		note = ""
	end
	if template:find("{[Ee][Nn][Cc][Hh][Aa][Nn][Tt]%d+}") then
		-- {enchant1}, {enchant2} ... in the line: each in its place, the cut at the end
		local out, why = ESH.fill(template, links, ids)
		if not out then return nil, why end
		return out .. note
	end
	-- the usual: every one of them where {enchant} is (else in front), the cut right after the last
	return ESH.fill(template, { table.concat(links, ESH.LINK_SEP) .. note }, ids)
end

-- The auto line on a template: msg, nil, ids; or nil and why.
function A.build(template, class, priceAfter)
	local list, why = A.candidates(class)
	if #list == 0 then return nil, why end
	template = ESH.trim(template)
	local figures = {}
	for _, id in ipairs(list) do figures[id] = Figure(id, priceAfter) end
	local chosen, best, lastWhy = {}, nil, nil
	local room = ESH.MAX_CHAT - #ESH.locPrefix() -- (0.54.0) the Loc tick's "UC-" goes in front afterwards
	for _, id in ipairs(list) do
		local try = { unpack(chosen) }
		try[#try + 1] = id
		local msg, w = Fill(template, try, figures)
		if msg and #msg <= room then
			chosen, best = try, msg
		elseif not msg then
			lastWhy = w
		end
	end
	if not best then
		return nil, lastWhy or ("the line is too long for even one enchant in %d characters: shorten it"):format(room)
	end
	return best, nil, chosen
end

-- The auto line a button (kind) sends, for a class (a whisper) or none.
function A.messageFor(kind, class)
	-- (0.55.0) the Auto line, when it has anything in it, for every button; else the button's own (0.51.0)
	-- (0.86.0) the Auto row's tick off (db.autoOwnLines): the button's own line whatever the Auto line holds, and
	-- that line's "$" tick puts the prices in as Price does
	local own, key = ESH.lineFor(kind)
	local msg, why, ids = A.build(ESH.autoLineUsed() or own, class, A.ownPrice(key))
	return msg, why, ids
end

-- true when auto mode fills the buttons' own lines by the owner's choice (the Auto row's tick is off)
function A.ownLines() return (ESH.db and ESH.db.autoOwnLines) and true or false end
-- the "$" tick of a line row ("ALL", "SAY" ...) counts for auto mode only then (a blank Auto line keeps 0.51.0's way)
function A.ownPrice(key)
	return A.ownLines() and ESH.priceAfterOn(key)
end

-- "your auto line", "your auto line for a Mage"
function A.label(class)
	if class and ESH.Classes then return ("your auto line for a %s"):format(ESH.Classes.name(class) or class) end
	return "your auto line"
end

-------------------------------------------------------------------------------
-- The controls, on the Auto line's row of the main window (0.87.0; before, the list bar)
-------------------------------------------------------------------------------

function A.buildUI()
	local Win = ESH.Window
	local body, ui = Win.body, Win.ui
	local ROW_Y = -33 - 5 * 22 -- the Auto line's row (Window.lua: the sixth line)
	local function Tick(name, x, text, tip, key)
		local b = CreateFrame("CheckButton", name, body, "UICheckButtonTemplate")
		b:SetSize(20, 20)
		b:SetPoint("TOPLEFT", x, ROW_Y) -- (0.87.0, the owner's yes: on the Auto line's own row; was the list bar, -212)
		b:SetScript("OnClick", function(self) A.set(key, self:GetChecked()) end)
		local label = body:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		label:SetPoint("LEFT", b, "RIGHT", 0, 0)
		label:SetText(text)
		ESH.tip(b, tip)
		-- (0.56.2, the owner: hovering "Loc" showed nothing) the word beside the tick is part of it: its tooltip and
		-- a click on the word work too (the game's own option ticks do the same)
		if b.SetHitRectInsets then
			local w = (label.GetStringWidth and label:GetStringWidth()) or 0
			b:SetHitRectInsets(0, -((w > 0 and w or #text * 6) + 4), 0, 0)
		end
		b.label = label
		return b
	end
	local auto = Tick("EnchSellerHelperAutoCheck", 8, "Auto:",
		"Auto mode: the bar's Say, Yell, Trade and Whisper (and the macros and the whisper list) pick the enchants themselves, nothing need be ticked:\n\n" ..
		"|cffffffff1.|r only enchants you have the materials for now,\n|cffffffff2.|r skill-ups first: orange and yellow, the cheapest first; then green, then none,\n" ..
		"|cffffffff3.|r a whisper to someone whose class is known: only the enchants their class wants,\n|cffffffff4.|r only one version of an enchant: the better skill-up, else the better one (Boots - Lesser Agility over Boots - Minor Agility).\n\n" ..
		"As many go in as fit in 255 characters. The words around them are the button's line, {enchant} being where they go. Auto mode wins over class whispers.\n\nThis is Auto 1. The number beside it opens the menu with Auto 2 (making money) and Auto 3 (extra mats).", "autoOn")
	-- (0.92.0) the mode in use; a click opens the menu (AutoModes.lua)
	local mode = ESH.button(body, "1", 22, "EnchSellerHelperAutoModeButton")
	mode:SetPoint("TOPLEFT", 60, ROW_Y)
	mode:SetScript("OnClick", function() A.toggleMenu() end)
	ESH.tip(mode, function() return A.MODES[A.mode()].name .. "\n" .. A.MODES[A.mode()].text .. "\n\nClick to pick the mode, and the mats Auto 3 uses up (/esh auto)." end)
	local price = Tick("EnchSellerHelperAutoPrice", 430, "Price", function()
		return ("Auto mode puts each enchant's price right after it: \"[Boots - Minor Agility] 22s / ...\". It is {price}'s figure, so Settings' Price modifier decides whether your cut is on it (now %s). An enchant with no price for a material goes in without one."):format(A.cutOn() and "Cut is ticked, so the price at the cut goes in" or ((ESH.Pricing and ESH.Pricing.modifierOn()) and "on" or "off"))
	end, "autoPrice")
	local cut = Tick("EnchSellerHelperAutoCut", 486, "Cut", function()
		return ("Auto mode puts each enchant's price at your universal cut (Settings) right after it, and the cut once after the list: \"... 16s (%s)\". With Cut ticked, Price's figure is the one at the cut."):format(ESH.Pricing and ESH.Pricing.cutNote() or "25% under AH mat cost")
	end, "autoCut")
	-- (0.54.0) Loc: not auto mode's, but it sits with these ticks (ESH.locPrefix, EnchSellerHelper.lua)
	local loc = Tick("EnchSellerHelperLocCheck", 536, "Loc", function()
		local code = ESH.locCode()
		return ("Loc: every line you send (Say, Yell, Trade, whispers, auto, class whispers, the price line) starts with the city you are in, so buyers know where to come:\n\n" ..
			"|cffffffffUC-|r Undercity, |cffffffffTB-|r Thunder Bluff, |cffffffffOrg-|r Orgrimmar.\n\nAnywhere else nothing is put in front.\n\n" ..
			"|cffffd100{loc}|r in a line (the Auto line's Loc button puts it in) puts the code there instead of in front.\n\nWhere you are now: %s"):format(
			code and ("|cff40ff40" .. code .. "-|r") or "|cff888888not in one of those cities|r")
	end, "locOn")
	-- (0.76.0) the cost limit
	local maxLabel = body:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	maxLabel:SetPoint("TOPLEFT", 582, ROW_Y - 4)
	maxLabel:SetText("Max")
	local max = CreateFrame("EditBox", "EnchSellerHelperAutoMax", body, "InputBoxTemplate")
	max:SetSize(52, 18)
	max:SetPoint("TOPLEFT", 614, ROW_Y - 1)
	max:SetAutoFocus(false)
	local function Keep(self)
		local text = ESH.trim(self:GetText())
		if text == "" then A.setMaxCost(nil)
		else
			local copper = ESH.Pricing and ESH.Pricing.parseMoney(text)
			if copper then A.setMaxCost(copper) else ESH.refresh() end
		end
	end
	max:SetScript("OnEnterPressed", function(self) Keep(self); self:ClearFocus() end)
	max:SetScript("OnEditFocusLost", function(self) Keep(self) end)
	max:SetScript("OnEscapePressed", function(self) self:SetText(A.maxCost() and ESH.Pricing.money(A.maxCost()) or ""); self:ClearFocus() end)
	ESH.tip(max, "Auto mode's cost limit: an enchant whose materials for one cast cost more than this is left out of the auto line. Type it as 30s (or 1g 20s, or 3000) and press Enter. Empty: no limit. It is the raw auction house mat cost, before your cut. An enchant with no price for one of its materials stays in.")
	-- (0.88.0) Skill: only the enchants that give a skill-up
	local skill = Tick("EnchSellerHelperAutoSkill", 672, "Skill",
		"Auto 1 only. Ticked: auto mode offers only enchants that give a skill-up (the orange, yellow or green arrow beside the name), still only those you have the materials for. One with no arrow is left out even when there is room.\n\nUnticked: skill-ups first, then the others fill the room that is left.\n\nThe arrows are read when the Enchanting window is open.", "autoSkillOnly")
	ui.auto = { on = auto, mode = mode, price = price, cut = cut, loc = loc, max = max, maxLabel = maxLabel, skill = skill }
end

function A.paint()
	local ui = ESH.Window and ESH.Window.ui
	if not (ui and ui.auto and ESH.db) then return end
	ui.auto.on:SetChecked(A.on())
	ui.auto.mode:SetText(tostring(A.mode()))
	ui.auto.price:SetChecked(A.priceOn())
	ui.auto.cut:SetChecked(A.cutOn())
	ui.auto.loc:SetChecked(ESH.locOn())
	local alpha = A.on() and 1 or 0.5
	ui.auto.skill:SetChecked(A.skillOnly())
	for _, k in ipairs({ "price", "cut", "skill" }) do
		local a = (k == "skill" and A.mode() ~= 1) and 0.5 or alpha -- (0.92.0) Skill is Auto 1's
		ui.auto[k]:SetAlpha(a)
		ui.auto[k].label:SetAlpha(a)
	end
	if not ui.auto.max:HasFocus() then
		local want = A.maxCost() and ESH.Pricing.money(A.maxCost()) or ""
		if ui.auto.max:GetText() ~= want then ui.auto.max:SetText(want) end
	end
	ui.auto.max:SetAlpha(alpha)
	ui.auto.maxLabel:SetAlpha(alpha)
end

A.buildUI()
