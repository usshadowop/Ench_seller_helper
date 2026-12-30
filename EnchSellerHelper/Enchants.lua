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
	* (0.16.0) The skill-up arrow and how many you can make, as the game's own recipe list shows them (the forever
	  branch's Blizzard_ProfessionsTemplates/Blizzard_ProfessionsRecipeList.lua, which Forever's Enchanting window
	  uses): an arrow when the recipe info's canSkillUp, by its relativeDifficulty (E.SKILL_UP), with numSkillUps beside
	  an orange arrow when it is over 1; and "[n]" after the name, C_TradeSkillUI.GetCraftableCount, when n is over 0.
	  Both need the Enchanting window, so a read keeps each recipe's skillUp ({ d = difficulty, n = skill points };
	  false: none) and its reagents (C_TradeSkillUI.GetRecipeSchematic: the required Basic slots, { items, need }).
	  E.count gives the game's own number while Enchanting is open, and otherwise counts from the kept reagents and
	  what is in your bags (C_Item.GetItemCount), so it follows your bags with the window closed.
	* (0.66.0) A rod counts as a material: the game gives the rod a recipe needs as a Totem requirement
	  (C_TradeSkillUI.GetRecipeRequirements), not a reagent. A read keeps their names (enchants[id].tools);
	  E.missingTool names the one you lack (the game's own "met" while Enchanting is open, else your bags by name), and
	  E.count is 0 without it. So auto mode skips it, the [n] goes, and the no-materials box names the rod.
	* An enchant is a recipe the game flags isEnchantingRecipe, or one named "Enchant <slot> - <effect>"; its slot
	  heads its group in the window. Rods, wands and oils are recipes but not enchants: they show only with
	  "All recipes" ticked.
	* (0.24.0) Each recipe has a variable of its own, its slot and a number: {bracer1}, {boots2}, {2hweapon1}
	  (no slot in the name: {other1}). Given once, A to Z within the slot, and kept (enchants[id].var); one learned
	  later gets the next number of its slot. Any line or class whisper can name an enchant by it (ESH.fill).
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

-- The arrows, by Enum.TradeskillRelativeDifficulty (0 Optimal, 1 Medium, 2 Easy; 3 Trivial has none), with the
-- game's atlases and colours (Blizzard_ProfessionsRecipeList.lua: DIFFICULT_, FAIR_ and EASY_DIFFICULTY_COLOR).
E.SKILL_UP = {
	[0] = { atlas = "Professions-Icon-Skill-High", color = "DIFFICULT_DIFFICULTY_COLOR", rgb = { 1, 0.5, 0.25 }, what = "Orange: a skill-up every time you make it" },
	[1] = { atlas = "Professions-Icon-Skill-Medium", color = "FAIR_DIFFICULTY_COLOR", rgb = { 1, 1, 0 }, what = "Yellow: a skill-up most times you make it" },
	[2] = { atlas = "Professions-Icon-Skill-Low", color = "EASY_DIFFICULTY_COLOR", rgb = { 0.25, 0.75, 0.25 }, what = "Green: a skill-up now and then" },
}
-- the game's tooltip line for each, when the client has it (the same globals its recipe list formats with numSkillUps)
E.SKILL_UP[0].game, E.SKILL_UP[1].game, E.SKILL_UP[2].game = "PROFESSIONS_SKILL_UP_OPTIMAL", "PROFESSIONS_SKILL_UP_MEDIUM", "PROFESSIONS_SKILL_UP_EASY"

-- r, g, b of a difficulty, the game's own colour where it has one
function E.skillColor(d)
	local look = E.SKILL_UP[d]
	if not look then return 0.5, 0.5, 0.5 end
	local c = _G[look.color]
	if type(c) == "table" and c.GetRGB then return c:GetRGB() end
	return look.rgb[1], look.rgb[2], look.rgb[3]
end

-- the required Basic reagents of a recipe: { { items = { itemID, ... }, need = n }, ... }, nil when the game gives none
local function Reagents(T, id)
	if not T.GetRecipeSchematic then return nil end
	local ok, s = pcall(T.GetRecipeSchematic, id, false)
	if not ok or type(s) ~= "table" or type(s.reagentSlotSchematics) ~= "table" then return nil end
	local basic = Enum and Enum.CraftingReagentType and Enum.CraftingReagentType.Basic or 1
	local list = {}
	for _, slot in ipairs(s.reagentSlotSchematics) do
		local need = tonumber(slot.quantityRequired) or 0
		if slot.required ~= false and (slot.reagentType == nil or slot.reagentType == basic) and need > 0 then
			local items = {}
			for _, r in ipairs(slot.reagents or {}) do
				if type(r) == "table" and r.itemID then items[#items + 1] = r.itemID end
			end
			if #items > 0 then list[#list + 1] = { items = items, need = need } end
		end
	end
	return #list > 0 and list or nil
end

-- (0.66.0) the tools a recipe needs, as names: the rods ("Runed Copper Rod"), which the game gives as a Totem
-- requirement, not as a reagent [doc: TradeSkillUIDocumentation / TradeSkillUITypesDocumentation, forever branch:
-- GetRecipeRequirements(recipeID) -> { { name, met, type } }, Enum.RecipeRequirementType SpellFocus 0, Totem 1,
-- Area 2]. A list (empty: none), and with live true whether each is met: { { name, met } }. nil: not given.
local TOTEM = Enum and Enum.RecipeRequirementType and Enum.RecipeRequirementType.Totem or 1
local function Tools(T, id, live)
	if not (T and T.GetRecipeRequirements) then return nil end
	local ok, reqs = pcall(T.GetRecipeRequirements, id)
	if not ok or type(reqs) ~= "table" then return nil end
	local list = {}
	for _, r in ipairs(reqs) do
		if type(r) == "table" and r.type == TOTEM and type(r.name) == "string" and r.name ~= "" then
			list[#list + 1] = live and { name = r.name, met = r.met } or r.name
		end
	end
	return list
end

-- (0.66.0) whether an item of that name is in your bags (backpack and the bags on your bar), by each slot's link
local function HaveNamed(name)
	local B = C_Container
	if not (B and B.GetContainerNumSlots and B.GetContainerItemInfo) then return nil end
	local last = NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4
	for bag = 0, last do
		for slot = 1, tonumber(B.GetContainerNumSlots(bag)) or 0 do
			local info = B.GetContainerItemInfo(bag, slot)
			if type(info) == "table" then
				local n = type(info.hyperlink) == "string" and info.hyperlink:match("|h%[(.-)%]|h")
				if not n and info.itemID then n = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(info.itemID) end
				if n == name then return true end
			end
		end
	end
	return false
end

-- (0.66.0) a read keeps the names. When the game says a rod is there but none of that name is in your bags,
-- something else stands in for it (a better rod, it may be: not known for Forever), so with Enchanting closed that
-- rod is not checked again (ESH.char.toolStandIn[name]) rather than wrongly said to be missing.
local function ToolsRead(T, id)
	local live = Tools(T, id, true)
	if not live then return nil end
	local names = {}
	for _, t in ipairs(live) do
		names[#names + 1] = t.name
		if ESH.char and t.met and HaveNamed(t.name) == false then
			ESH.char.toolStandIn = ESH.char.toolStandIn or {}
			ESH.char.toolStandIn[t.name] = true
		end
	end
	return names
end

-- the skill-up a read found: { d, n }, false for none
local function SkillUp(info)
	local d = tonumber(info.relativeDifficulty)
	if info.canSkillUp and d and E.SKILL_UP[d] then return { d = d, n = tonumber(info.numSkillUps) or 0 } end
	return false
end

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
				skillUp = SkillUp(info),
				reagents = Reagents(T, id) or (old and old.reagents),
				tools = ToolsRead(T, id) or (old and old.tools), -- (0.66.0) the rod it needs
				var = old and old.var, -- (0.24.0) kept: lines name the enchant by it
			}
		end
	end
	ESH.char.skill, ESH.char.maxSkill, ESH.char.readAt = prof.skillLevel, prof.maxSkillLevel, time()
	E.assignVars()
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
		if ESH.paused and not ESH.PAUSE_OK[event] then return end -- (0.61.0, S13: Pause.lua)
		if event == "TRADE_SKILL_CLOSE" then
			due, E.shown = nil, false
			E.pending, E.openedByCast = nil, false -- (0.22.0) a Cast waiting for it: dropped
			ESH.refresh() -- the counts go back to your bags
		else
			due = GetTime() + 0.5
			if event == "TRADE_SKILL_SHOW" then E.shown = true end
			if E.pending and E.tryPending then E.tryPending() end -- (0.22.0) a Cast that opened it
		end
	end)
	f:SetScript("OnUpdate", function()
		if ESH.paused then return end -- (0.61.0, S13: Pause.lua)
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
-- (0.21.0) Casting an enchant from the window, the owner's call
-------------------------------------------------------------------------------

-- C_TradeSkillUI.CraftRecipe(recipeID, 1) is what the game's own Create button calls when no item is picked
-- (Blizzard_ProfessionsCrafting.lua, forever branch, CreateInternal). For an enchant the cursor then waits for the
-- item: a click on it in your bags, or on the customer's item in the trade window's "Will not be traded" slot (a
-- click there while a spell waits is ClickTargetTradeButton, TradeFrame.xml), puts the enchant on it. It is not a
-- restricted call (TradeSkillUIDocumentation: no HasRestrictions).
--
-- (0.22.0) The owner found the game casts it only with the Enchanting window open. So Cast with it closed opens it
-- (C_TradeSkillUI.OpenTradeSkill, as Open Enchanting does), keeps the recipe (E.pending) and casts it as soon as
-- the window is open and its list is built (TRADE_SKILL_SHOW / _LIST_UPDATE, not IsDataSourceChanging: the
-- profession frame waits for the same, Blizzard_ProfessionsFrame.lua). That cast comes from an event, not the click;
-- if the game wants the click for it, nothing starts, and the addon asks for one more click on Cast. A window that
-- Cast opened is closed again (C_TradeSkillUI.CloseTradeSkill: the profession frame hides on TRADE_SKILL_CLOSE) once
-- the enchant is cast, or the cursor was cancelled. A window you opened yourself is left open.
E.CAST_CHECK = 0.5 -- seconds after the cast is asked for: is the game waiting for the item, or casting?
E.CAST_WAIT = 5    -- seconds Cast waits for the Enchanting window it opened
E.CAST_WATCH = 90  -- the longest it waits for the enchant to go on before it stops watching (and leaves the window)
E.CAST_GAP = 1.5   -- after a click on the item, the seconds the cast may take to show before "cancelled" is judged

local function Targeting() return SpellIsTargeting and SpellIsTargeting() and true or false end
local function Casting() return UnitCastingInfo and UnitCastingInfo("player") and true or false end

-- asks the game to cast it now (the window is open); auto: it was opened by Cast and this is not the click
local function Craft(id, name, auto)
	local ok, err = pcall(C_TradeSkillUI.CraftRecipe, id, 1)
	if not ok then
		ESH.print("%s was not cast: %s", name, tostring(err))
		return false
	end
	E.casting = { id = id, name = name, at = GetTime(), auto = auto, started = Targeting() or Casting() }
	E.castCheck:Show()
	return true
end

-- closes the Enchanting window when Cast opened it
local function CloseIfOurs()
	if not E.openedByCast then return end
	E.openedByCast = false
	if E.windowOpen() and C_TradeSkillUI.CloseTradeSkill then C_TradeSkillUI.CloseTradeSkill() end
end

do
	local check = CreateFrame("Frame")
	check:Hide()
	check:SetScript("OnUpdate", function(self)
		if ESH.paused then return end -- (0.61.0, S13: Pause.lua)
		local now = GetTime()
		if E.pending then E.tryPending() end -- (the events may have come and gone while the list was rebuilt)
		local p = E.pending
		if p and now - p.at > E.CAST_WAIT then
			E.pending, E.openedByCast = nil, false
			ESH.print("Enchanting did not open, so %s was not cast. Open it from your spellbook, then Cast again.", p.name)
		end
		local c = E.casting
		if c and not c.started and (Targeting() or Casting()) then c.started = true end
		if c and not c.checked and now - c.at >= E.CAST_CHECK then
			c.checked = true
			if not (c.started or Targeting() or Casting()) then
				E.casting = nil
				if c.auto then
					ESH.print("Enchanting is open now: click Cast again for %s (the game wanted a click of its own for it).", c.name)
				else
					ESH.print("%s did not start (the game says why in red, if it did: materials, say).", c.name)
				end
				c = nil
			end
		end
		if c and (c.checked or c.started) then
			-- done: the cast ended, or the cursor was let go without a click on an item
			local quiet = not Targeting() and not Casting() and (not c.sentAt or now - c.sentAt > E.CAST_GAP)
			if c.done or quiet then
				E.casting = nil
				CloseIfOurs()
			elseif now - c.at > E.CAST_WATCH then
				E.casting = nil
			end
		end
		if not (E.pending or E.casting) then self:Hide() end
	end)
	local function Mine(unit, spellID)
		local c = E.casting
		return c and unit == "player" and spellID == c.id and c or nil
	end
	-- sent: the item was clicked; start: the cast bar; the rest: the cast is over, one way or another
	ESH.on("UNIT_SPELLCAST_SENT", function(unit, _, _, spellID)
		local c = Mine(unit, spellID)
		if c then c.started, c.sentAt = true, GetTime() end
	end)
	ESH.on("UNIT_SPELLCAST_START", function(unit, _, spellID)
		local c = Mine(unit, spellID)
		if c then c.started = true end
	end)
	for _, ev in ipairs({ "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_FAILED_QUIET", "UNIT_SPELLCAST_INTERRUPTED" }) do
		ESH.on(ev, function(unit, _, spellID)
			local c = Mine(unit, spellID)
			if c then c.started, c.done = true, true end
		end)
	end
	E.castCheck = check
end

-- (0.22.0) the Cast waiting for the window it opened: cast it once the window is open and its list built
function E.tryPending()
	local p = E.pending
	if not p or not E.windowOpen() then return end
	local T = C_TradeSkillUI
	if T.IsDataSourceChanging and T.IsDataSourceChanging() then return end
	if T.IsTradeSkillReady and not T.IsTradeSkillReady() then return end
	E.pending = nil
	Craft(p.id, p.name, true)
end

-- Casts a recipe (from a click), opening Enchanting first when it is closed. Returns true when it is on its way.
function E.cast(id)
	local e = E.get(id)
	local name = (e and e.name) or ("recipe " .. tostring(id))
	local T = C_TradeSkillUI
	if not (T and T.CraftRecipe) then
		ESH.print("This game gives addons no way to cast a recipe: cast %s from your Enchanting window.", name)
		return false
	end
	if InCombatLockdown and InCombatLockdown() then
		ESH.print("Not in combat: cast %s when the fight is over.", name)
		return false
	end
	if E.windowOpen() then return Craft(id, name, false) end
	local ok, opened = false, nil
	if T.OpenTradeSkill then ok, opened = pcall(T.OpenTradeSkill, E.ENCHANTING) end
	if not ok or opened == false then
		ESH.print("Enchanting could not be opened from here: open it from your spellbook, then Cast %s again.", name)
		return false
	end
	E.pending = { id = id, name = name, at = GetTime() }
	E.openedByCast = true
	E.castCheck:Show()
	E.tryPending() -- (when the game opens it at once)
	return true
end

-------------------------------------------------------------------------------
-- (0.16.0) Skill-ups and how many you can make
-------------------------------------------------------------------------------

-- your own Enchanting window is open now (the game's numbers can be asked for)
function E.windowOpen()
	local T = C_TradeSkillUI
	if not (E.shown and T and T.GetBaseProfessionInfo) then return false end
	if (T.IsTradeSkillLinked and T.IsTradeSkillLinked()) or (T.IsTradeSkillGuild and T.IsTradeSkillGuild()) or (T.IsNPCCrafting and T.IsNPCCrafting()) then
		return false
	end
	return IsEnchanting(T.GetBaseProfessionInfo())
end

-- The skill-up arrow of a recipe: difficulty (0, 1 or 2) and skill points, or nil (none, or not read yet).
function E.skillUp(recipeID)
	local e = E.get(recipeID)
	local s = e and e.skillUp
	if type(s) == "table" and E.SKILL_UP[s.d] then return s.d, s.n or 0 end
	return nil
end

local function Have(itemID)
	local n = (C_Item and C_Item.GetItemCount and C_Item.GetItemCount(itemID)) or (GetItemCount and GetItemCount(itemID)) or 0
	return tonumber(n) or 0
end
E.have = Have -- (0.92.0) how many of an item are in your bags

-- (0.66.0) The rod a recipe needs that you do not have, as its name; nil when none is missing or not known. With
-- Enchanting open the game says (GetRecipeRequirements' met); closed, your bags by the kept names (E.read).
function E.missingTool(recipeID)
	local T = C_TradeSkillUI
	if E.windowOpen() then
		local live = Tools(T, recipeID, true)
		if live then
			for _, t in ipairs(live) do if t.met == false then return t.name end end
			return nil
		end
	end
	local e = E.get(recipeID)
	local stand = ESH.char and ESH.char.toolStandIn or {}
	for _, name in ipairs(e and type(e.tools) == "table" and e.tools or {}) do
		if not stand[name] and HaveNamed(name) == false then return name end
	end
	return nil
end

-- How many you can make: the Enchanting window's own number while it is open ("window"), else from the kept
-- reagents and your bags ("bags"). nil when not known (no reagents kept yet: open Enchanting once).
-- (0.66.0) A rod counts as a material: without the rod it needs, 0.
local Count
function E.count(recipeID)
	local n, from = Count(recipeID)
	if n and n > 0 and E.missingTool(recipeID) then return 0, from end
	return n, from
end

-- the count from materials alone (before 0.66.0, E.count)
function Count(recipeID)
	local T = C_TradeSkillUI
	if T and T.GetCraftableCount and E.windowOpen() then
		local ok, n = pcall(T.GetCraftableCount, recipeID)
		if ok and tonumber(n) then return tonumber(n), "window" end
	end
	local e = E.get(recipeID)
	if not (e and type(e.reagents) == "table" and #e.reagents > 0) then return nil end
	local can
	for _, slot in ipairs(e.reagents) do
		local have = 0
		for _, item in ipairs(slot.items or {}) do have = have + Have(item) end
		local k = math.floor(have / math.max(1, tonumber(slot.need) or 1))
		can = can and math.min(can, k) or k
	end
	return can or 0, "bags"
end

-- (0.66.0) The names of the rods a recipe needs, as the last read kept them ({} when none or not known)
function E.tools(recipeID)
	local e = E.get(recipeID)
	return e and type(e.tools) == "table" and e.tools or {}
end

-- The kept reagents with names: { { name, need, have }, ... } (for the tooltip)
function E.materials(recipeID)
	local e = E.get(recipeID)
	local out = {}
	for _, slot in ipairs(e and type(e.reagents) == "table" and e.reagents or {}) do
		local id = slot.items and slot.items[1]
		local name = id and ((C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)) or (GetItemInfo and GetItemInfo(id)))
		local have = 0
		for _, item in ipairs(slot.items or {}) do have = have + Have(item) end
		out[#out + 1] = { name = name or ("item " .. tostring(id)), need = slot.need, have = have }
	end
	return out
end

-------------------------------------------------------------------------------
-- The list as the window shows it
-------------------------------------------------------------------------------

-- (0.73.0, the owner's ask) Lowest to highest: an enchant's place by the rank word in its name. The order of the
-- words is their plain meaning, with "Inferior" under "Minor" (the owner's list: Inferior Stamina's mats cost the
-- least); no rank word sits between Lesser and Greater. advanced, mighty and excellent are guesses: not seen in game.
E.RANK = { inferior = 1, minor = 2, lesser = 3, greater = 5, advanced = 6, superior = 7, major = 8, mighty = 9, excellent = 10 }
E.RANK_PLAIN = 4
function E.rank(name)
	local best
	for w in tostring(name or ""):lower():gmatch("%a+") do
		local r = E.RANK[w]
		if r and (not best or r > best) then best = r end
	end
	return best or E.RANK_PLAIN
end

-- (0.80.0) What an enchant is without its rank: "boots - agility" for Minor and for Lesser Agility on boots. Two
-- enchants with the same one are versions of each other (E.rank says which is the better). "Minor Deflect" is the
-- game's own name for the lesser version of "Lesser Deflection".
function E.family(name)
	local slot, what = tostring(name or ""):match("^Enchant (.-) %- (.+)$")
	if not slot then return tostring(name or ""):lower() end
	local words = {}
	for w in what:lower():gmatch("%S+") do
		if not E.RANK[w] then words[#words + 1] = (w == "deflect") and "deflection" or w end
	end
	return slot:lower() .. " - " .. table.concat(words, " ")
end

-- Rows in order: { header = "Boots" } then { id = recipeID, e = enchant } for each enchant under it. Groups
-- are sorted by slot (A to Z, "Other" last), enchants by rank (E.rank, lowest first; 0.73.0), then by name. all: rods, wands and oils too. find: only names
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
		table.sort(groups[g], function(a, b)
			local ra, rb = E.rank(a.e.name), E.rank(b.e.name)
			if ra ~= rb then return ra < rb end
			local na, nb = tostring(a.e.name), tostring(b.e.name)
			if na ~= nb then return na < nb end
			return a.id < b.id
		end)
		rows[#rows + 1] = { header = g }
		for _, r in ipairs(groups[g]) do rows[#rows + 1] = r; count = count + 1 end
	end
	return rows, count
end

-------------------------------------------------------------------------------
-- (0.24.0) A variable for each enchant: {bracer1}, {boots2} ...
-------------------------------------------------------------------------------

-- the slot part of a variable: "Bracer" -> "bracer", "2H Weapon" -> "2hweapon"; no slot (rods, oils): "other"
function E.varPrefix(e)
	local p = tostring(e.slot or "Other"):lower():gsub("[^%w]", "")
	if p == "" or p:find("^enchant") then p = "other" end -- never {enchant...}: those are the ticked list's places
	return p
end

-- gives every recipe without a variable the next free number of its slot, A to Z by name
function E.assignVars()
	local all = ESH.char and ESH.char.enchants
	if type(all) ~= "table" then return end
	local top, todo = {}, {}
	for id, e in pairs(all) do
		if type(e) == "table" then
			local p, n = nil, nil
			if type(e.var) == "string" then p, n = e.var:match("^(.-)(%d+)$") end
			n = tonumber(n)
			if p and n then
				if n > (top[p] or 0) then top[p] = n end
			else
				todo[#todo + 1] = { id = id, e = e }
			end
		end
	end
	if #todo == 0 then return end
	table.sort(todo, function(a, b)
		local pa, pb = E.varPrefix(a.e), E.varPrefix(b.e)
		if pa ~= pb then return pa < pb end
		local na, nb = tostring(a.e.name), tostring(b.e.name)
		if na ~= nb then return na < nb end
		return a.id < b.id
	end)
	for _, r in ipairs(todo) do
		local p = E.varPrefix(r.e)
		top[p] = (top[p] or 0) + 1
		r.e.var = p .. top[p]
	end
end

-- an enchant's variable without the braces ("bracer1"), or nil when it is not on your list
function E.var(recipeID)
	local e = E.get(recipeID)
	if type(e) ~= "table" then return nil end
	if type(e.var) ~= "string" then E.assignVars() end
	return e.var
end

-- the recipe a variable stands for ("bracer1" or "{Bracer1}", any case), or nil
function E.byVar(name)
	name = tostring(name or ""):lower():gsub("[{}%s]", "")
	if name == "" then return nil end
	E.assignVars()
	for id, e in pairs(ESH.char and ESH.char.enchants or {}) do
		if type(e) == "table" and e.var == name then return id end
	end
	return nil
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
