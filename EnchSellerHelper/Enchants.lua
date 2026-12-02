--[[
	Ench Seller Helper  -  your enchants: read from the Enchanting window, kept per character.

	* The game hands an addon a profession's recipes only while its window is open. On Forever that is
	  C_TradeSkillUI, as Item Sniper's Craft.lua reads it (in game since its 1.87.0; Enchanting read this way in game
	  with 0.4.0, "10 recipe(s) known"): GetBaseProfessionInfo,
	  GetAllRecipeIDs (or GetFilteredRecipeIDs), GetRecipeInfo with "learned". So Enchanting is read a moment after
	  its window opens or changes (TRADE_SKILL_SHOW, TRADE_SKILL_LIST_UPDATE, TRADE_SKILL_DATA_SOURCE_CHANGED) and
	  kept in EnchSellerHelperCharDB.enchants[recipeID] = { name, link, icon, slot, enchant }. Only your own
	  Enchanting (not a linked or guild profession, not an NPC's). A read adds and updates; it never drops a
	  recipe, because the window's filters can hide some.
	* Enchanting is the profession whose professionID (or parent's) is 333, or whose name has "enchant" in it.
	* The link (0.5.0, the owner's choice): the enchant's spell link, C_Spell.GetSpellLink(recipeID), the blue
	  "[Enchant Chest - Inferior Stamina]" the owner's own whisper macro sends [game]. It needs no profession window,
	  so it is asked for fresh each time (E.link) and kept. Before 0.5.0 the addon sent C_TradeSkillUI.GetRecipeLink,
	  the yellow "[Enchanting: Enchant Chest - Inferior Stamina]" that Blizzard's profession window puts in chat
	  [source: Blizzard_ProfessionsFrame.lua]; it went out fine in /say [game, 0.4.0]. That is the fallback now, then
	  the recipe info's hyperlink. A link kept by an older build gives way to the spell link the next time the enchant
	  is sent or shown.
	* The ticked list (0.6.0): EnchSellerHelperCharDB.ticked = { recipeID, ... } in the order they were ticked; the
	  window's list bar sends them together in one line (ESH.LIST, see the core).
	* An enchant is a recipe the game flags isEnchantingRecipe, or one named "Enchant <slot> - <effect>"; its slot
	  heads its group in the window. Rods, wands and oils are recipes but not enchants: they show only with
	  "All recipes" ticked.
]]

local ESH = _G.EnchSellerHelper
local E = {}
ESH.Enchants = E
E.ENCHANTING = 333 -- the Enchanting skill line

local function IsEnchanting(prof)
	if type(prof) ~= "table" then return false end
	if prof.professionID == E.ENCHANTING or prof.parentProfessionID == E.ENCHANTING then return true end
	local names = tostring(prof.professionName or "") .. " " .. tostring(prof.parentProfessionName or "")
	return names:lower():find("enchant", 1, true) ~= nil
end
E.isEnchanting = IsEnchanting

-- "Enchant Boots - Minor Speed" -> "Boots"; anything else -> nil
function E.slotOf(name)
	return type(name) == "string" and name:match("^Enchant (.-) %- ") or nil
end

local function IsLink(s) return type(s) == "string" and s:find("|H", 1, true) ~= nil end

-- the enchant's spell link (blue), or nil when the game has none for it
local function SpellLink(recipeID)
	if C_Spell and C_Spell.GetSpellLink then
		local ok, link = pcall(C_Spell.GetSpellLink, recipeID)
		if ok and IsLink(link) then return link end
	end
	return nil
end
E.spellLink = SpellLink

-- the game's link for a recipe: the spell link, else the recipe link (yellow), else the recipe info's hyperlink
local function GameLink(recipeID, info)
	local link = SpellLink(recipeID)
	if link then return link end
	local T = C_TradeSkillUI
	if T and T.GetRecipeLink then
		local ok, recipeLink = pcall(T.GetRecipeLink, recipeID)
		if ok and IsLink(recipeLink) then return recipeLink end
	end
	if info and IsLink(info.hyperlink) then return info.hyperlink end
	return nil
end

function E.get(recipeID) return ESH.char and ESH.char.enchants[recipeID] end

-- The link an enchant goes out with: its spell link, fresh from the game (and kept); else the link kept with it;
-- else any link the game gives; else its name in brackets.
function E.link(recipeID)
	local e = E.get(recipeID)
	local link = SpellLink(recipeID)
	if link then
		if e then e.link = link end
		return link
	end
	if e and IsLink(e.link) then return e.link end
	link = GameLink(recipeID)
	if link and e then e.link = link end
	return link or ("[" .. tostring(e and e.name or recipeID) .. "]")
end

-------------------------------------------------------------------------------
-- The ticked list (0.6.0): enchants sent together in one line, in the order they were ticked
-------------------------------------------------------------------------------

local function Ticked() return ESH.char and ESH.char.ticked or {} end

function E.isTicked(recipeID)
	for _, id in ipairs(Ticked()) do if id == recipeID then return true end end
	return false
end

-- Ticks (on) or unticks an enchant. One ticked now goes at the end of the line.
function E.tick(recipeID, on)
	if not (ESH.char and E.get(recipeID)) then return end
	local t = ESH.char.ticked
	for i = #t, 1, -1 do if t[i] == recipeID then table.remove(t, i) end end
	if on then t[#t + 1] = recipeID end
	ESH.refresh()
end

-- The ticked enchants still on this character's list, in the order they were ticked.
function E.tickedIDs()
	local ids = {}
	for _, id in ipairs(Ticked()) do if E.get(id) then ids[#ids + 1] = id end end
	return ids
end

function E.untickAll()
	if ESH.char then ESH.char.ticked = {} end
	ESH.refresh()
end

-------------------------------------------------------------------------------
-- Reading the open Enchanting window
-------------------------------------------------------------------------------

-- Returns how many recipes are kept and how many of them are new; nil and the reason when nothing could be read.
function E.read()
	local T = C_TradeSkillUI
	if not (ESH.char and T and T.GetBaseProfessionInfo and T.GetRecipeInfo) then return nil, "this client has no C_TradeSkillUI" end
	if (T.IsTradeSkillLinked and T.IsTradeSkillLinked()) or (T.IsTradeSkillGuild and T.IsTradeSkillGuild()) or (T.IsNPCCrafting and T.IsNPCCrafting()) then
		return nil, "that is not your own Enchanting"
	end
	if T.IsTradeSkillReady and not T.IsTradeSkillReady() then return nil, "the window is still loading" end
	local prof = T.GetBaseProfessionInfo()
	if not IsEnchanting(prof) then return nil, "the open window is not Enchanting" end
	local ids = T.GetAllRecipeIDs and T.GetAllRecipeIDs() or nil
	if type(ids) ~= "table" or #ids == 0 then ids = T.GetFilteredRecipeIDs and T.GetFilteredRecipeIDs() or {} end
	local kept = ESH.char.enchants
	local new = 0
	for _, id in ipairs(ids) do
		local info = T.GetRecipeInfo(id)
		if type(info) == "table" and info.learned and not info.isDummyRecipe and type(info.name) == "string" then
			local slot = E.slotOf(info.name)
			local old = kept[id]
			if not old then new = new + 1 end
			kept[id] = {
				name = info.name,
				link = GameLink(id, info) or (old and old.link),
				icon = info.icon or (old and old.icon),
				slot = slot,
				enchant = (info.isEnchantingRecipe or slot ~= nil) and true or false,
			}
		end
	end
	ESH.char.skill, ESH.char.maxSkill, ESH.char.readAt = prof.skillLevel, prof.maxSkillLevel, time()
	local n = 0
	for _ in pairs(kept) do n = n + 1 end
	ESH.refresh()
	return n, new
end

do -- read a moment after the window opens or changes (its list arrives in pieces)
	local due, last = nil, -10
	local f = CreateFrame("Frame")
	for _, e in ipairs({ "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_DATA_SOURCE_CHANGED", "TRADE_SKILL_CLOSE" }) do f:RegisterEvent(e) end
	f:SetScript("OnEvent", function(_, event)
		if event == "TRADE_SKILL_CLOSE" then due = nil else due = GetTime() + 0.5 end
	end)
	f:SetScript("OnUpdate", function()
		if not due or GetTime() < due or GetTime() - last < 2 or not ESH.loaded then return end
		due, last = nil, GetTime()
		local n, new = E.read()
		if n and new > 0 then
			ESH.print("Enchanting read: %d recipe(s) known, %d new. /esh opens the list.", n, new)
		end
	end)
	E.events = f
end

-------------------------------------------------------------------------------
-- The list as the window shows it
-------------------------------------------------------------------------------

-- Rows in order: { header = "Boots" } then { id = recipeID, e = enchant } for each enchant under it. Groups
-- are sorted by slot (A to Z, "Other" last), enchants by name. all: rods, wands and oils too. find: only names
-- that contain this text (any case).
function E.rows(all, find)
	find = ESH.trim(find):lower()
	local groups, order = {}, {}
	for id, e in pairs(ESH.char and ESH.char.enchants or {}) do
		if (all or e.enchant) and (find == "" or tostring(e.name):lower():find(find, 1, true)) then
			local g = e.slot or "Other"
			if not groups[g] then groups[g] = {}; order[#order + 1] = g end
			table.insert(groups[g], { id = id, e = e })
		end
	end
	table.sort(order, function(a, b)
		if a == "Other" or b == "Other" then return b == "Other" and a ~= "Other" end
		return a < b
	end)
	local rows, count = {}, 0
	for _, g in ipairs(order) do
		table.sort(groups[g], function(a, b) return tostring(a.e.name) < tostring(b.e.name) end)
		rows[#rows + 1] = { header = g }
		for _, r in ipairs(groups[g]) do rows[#rows + 1] = r; count = count + 1 end
	end
	return rows, count
end

-- Opens the Enchanting window, where the client has a call for it.
function E.open()
	local T = C_TradeSkillUI
	if T and T.OpenTradeSkill then
		local ok = pcall(T.OpenTradeSkill, E.ENCHANTING)
		if ok then return true end
	end
	ESH.print("Open Enchanting from your spellbook: the enchants are read as soon as its window opens.")
	return false
end
