-- Back: the recipes (and Milling's and Prospecting's herbs and ore) you looked at before, in any
-- profession of yours, newest last. Each press goes one further back. The button sits left of
-- DragonUI's rank bar (its host, VERSION 4); without that there's no button. The history is for
-- this visit: it goes when the window closes, so a window opened fresh has no Back.
--
-- Back to another profession opens it, which only a secure button may do: that one lies over ours
-- and, like the tabs, can't in combat. Back within the open profession works in combat too.

local RPF = RetailProfessions
local M = RPF.Model
local R = RPF.Refine

local MAX = 20
local history, current = {}, nil
-- Where a Back is going: until the window gets there, its selections are it settling (opening a
-- profession lands on its last recipe first), not you moving on.
local going, goingAt
-- The recipe to pick once the profession a Back opened is in.
local pendingSpell
-- Where a jump to another profession is going (a reagent made there, a Training line: Home.lua's
-- Pend). Opening it lands on its last recipe first; only where it lands is a step.
local jumping, jumpingAt

local holder, button, secure

local function itemOf(key)
	return key and tonumber(key:match(":(%d+)$"))
end

-- Where the window is: a recipe of your own, or a herb or ore of Milling or Prospecting.
local function placeOf(r)
	if not r or M.linked or not RPF.IsOpen() then return nil end
	if r.refine then
		local kind = R.Kind(r.refine)
		if not (kind and r.key) then return nil end
		return { refine = r.refine, key = r.key, skill = kind.skill, name = r.name, where = kind.name }
	end
	if r.spell and M.skill then
		return { skill = M.skill, spell = r.spell, name = r.name, where = M.skillName }
	end
	return nil
end

local function same(a, b)
	return a and b and a.skill == b.skill and a.spell == b.spell and a.refine == b.refine and a.key == b.key
		and true or false
end

-- The spell that opens the place's profession, or nil when it's the open one.
local function castFor(e)
	if not M.linked and M.skill == e.skill and RPF.IsOpen() then return nil end
	local p = RPF.Profession(e.skill)
	return p and p.openName
end

local function tooltip(self)
	local e = history[#history]
	if not e then return end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:SetText("Back")
	GameTooltip:AddLine(e.name or "?", 1, 1, 1)
	if e.where and (e.refine or e.skill ~= M.skill) then GameTooltip:AddLine(e.where, 0.7, 0.7, 0.7) end
	if castFor(e) and RPF.InCombat() then GameTooltip:AddLine("Not in combat: it opens another profession.", 1, 0.2, 0.2, true) end
	GameTooltip:Show()
end

-- A tooltip open on the button follows where Back goes next.
local function refreshTooltip()
	for _, owner in ipairs({ button, secure }) do
		if GameTooltip:IsOwned(owner) then
			if history[#history] and holder:IsShown() then tooltip(owner) else GameTooltip:Hide() end
		end
	end
end

local function update()
	if not holder then return end
	local e = history[#history]
	if not (e and not M.linked and RPF.IsOpen()) then
		holder:Hide()
		RPF.BindSpellButton(secure, nil, nil)
		refreshTooltip()
		return
	end
	holder:Show()
	local cast = castFor(e)
	if cast then
		RPF.BindSpellButton(secure, holder, cast, RPF.Window())
	else
		RPF.BindSpellButton(secure, nil, nil)
	end
	button.icon:SetDesaturated(cast and RPF.InCombat() and true or false)
	refreshTooltip()
end

local function push(place)
	if same(history[#history], place) then return end
	table.insert(history, place)
	if #history > MAX then table.remove(history, 1) end
end

local function arrive(e)
	going, goingAt = e, GetTime()
end

-- Back within the open profession: no cast. A place that's gone (unlearned) is skipped.
local function goBack()
	while #history > 0 do
		local e = table.remove(history)
		if castFor(e) then
			-- Only reached in combat, with the secure button stood aside.
			table.insert(history, e)
			UIErrorsFrame:AddMessage(ERR_NOT_IN_COMBAT, 1, 0.1, 0.1, 1)
			break
		end
		arrive(e)
		if e.refine then
			RPF.Pages.Close()
			RPF.Home.SetActive(false)
			R.SetView(e.refine, itemOf(e.key))
			break
		end
		RPF.Pages.Close()
		RPF.Home.SetActive(false)
		if RPF.SelectSpell(e.spell) then break end
		going = nil
	end
	update()
end

-- The secure button's click, before it casts: the profession it opens lands on the place.
local function beforeCast()
	local e = table.remove(history)
	if not e then return end
	arrive(e)
	if e.refine then
		R.Pend(e.refine, itemOf(e.key))
	else
		pendingSpell = e.spell
	end
end

-- DragonUI's host asks for the button (Host.lua's provider.back).
function RPF.BackHolder(parent)
	if not holder then
		holder = CreateFrame("Frame", nil, parent)
		holder:SetSize(23, 23)
		holder:Hide()
		button = RPF.CreateSquareButton(holder, 23)
		button:SetPoint("CENTER", holder, "CENTER", 0, 0)
		button.icon:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
		-- It points right: flipped, it points back.
		button.icon:SetTexCoord(1, 0, 0, 1)
		button.icon:SetSize(12, 14)
		button:SetScript("OnClick", goBack)
		button:SetScript("OnEnter", tooltip)
		button:SetScript("OnLeave", function () GameTooltip:Hide() end)
		secure = RPF.CreateSpellButton("RetailProfessionsBackButton")
		-- Our square lights itself.
		secure.highlight:SetAlpha(0)
		secure.preClick = beforeCast
		secure.onEnter = function (self)
			button:LockHighlight()
			tooltip(self)
		end
		secure.onLeave = function () button:UnlockHighlight() end
	end
	holder:SetParent(parent)
	update()
	return holder
end

RPF.On("SELECTED", function (r)
	local here = placeOf(r)
	if here then
		if going and GetTime() - goingAt < 5 then
			-- There, the place it left isn't kept (that would be a way forward); until then
			-- it's still on its way.
			if same(here, going) then
				going, current = nil, here
			end
			update()
			return
		end
		going = nil
		if jumping and GetTime() - jumpingAt < 5 and here.skill == jumping.skill then
			local spot = (not jumping.spell or here.spell == jumping.spell)
				and (not jumping.code or here.refine == jumping.code and itemOf(here.key) == jumping.item)
			if not spot then
				-- Landed on the way: the step is from where you were to where it's going.
				update()
				return
			end
			jumping = nil
		end
		if current and not same(here, current) then push(current) end
		current = here
	end
	update()
end)

-- A profession a Back opened: its recipe once the list is in.
RPF.On("REBUILT", function ()
	local spell = pendingSpell
	if not spell or M.linked or not going or going.spell ~= spell or M.skill ~= going.skill then return end
	pendingSpell = nil
	if GetTime() - goingAt < 5 then RPF.SelectSpell(spell) end
end)

RPF.On("PENDED", function (action)
	jumping, jumpingAt = action, GetTime()
end)

RPF.On("SECURE_STATE", update)
RPF.On("VIEW", update)

-- Closing the window ends the visit. Not a profession switch: the window is up again by then.
RPF.On("HIDDEN", function ()
	RPF.Debounce("back-clear", 0.3, function ()
		if RPF.IsOpen() then return end
		wipe(history)
		current, going, pendingSpell, jumping = nil, nil, nil, nil
		update()
	end)
end)
