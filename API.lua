--[[
Copyright 2013-2026 João Cardoso
ItemSearch is distributed under the terms of the GNU General Public License (Version 3).
As a special exception, the copyright holders of this library give you permission to embed it
with independent modules to produce an addon, regardless of the license terms of these
independent modules, and to copy and distribute the resulting software under terms of your
choice, provided that you also meet, for each embedded independent module, the terms and
conditions of the license of that module. Permission is not granted to modify this library.

This library is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
GNU General Public License for more details.

This file is part of ItemSearch.
--]]

local Lib = LibStub:NewLibrary('ItemSearch-1.3', 18)
if Lib then
	Lib.Unusable, Lib.Collected, Lib.Bangs = {}, {}, {}
	Lib.Frame = Lib.Frame or CreateFrame('Frame')
	Lib.Filters = nil
else
	return
end

local C = LibStub('C_Everywhere')
local Unfit = LibStub('Unfit-1.0')
local Parser = LibStub('CustomSearch-1.0')
local L = {
    PLAYER_CLASS = LOCALIZED_CLASS_NAMES_MALE[UnitClassBase('player')],
    CLASS_REQUIREMENT = ITEM_CLASSES_ALLOWED:format('(.*)'),
    IN_SET = EQUIPMENT_SETS:format('(.*)'),
}


--[[ General API ]]--

function Lib:Compile(search)
	local compiled = Parser:Compile(search, self.Filters)
	return function(item)
		return compiled(Lib:Objectify(item))
	end
end

function Lib:Matches(item, search)
    return Parser(Lib:Objectify(item), search, self.Filters)
end

function Lib:IsUnusable(id)
    if Unfit:IsItemUnusable(id) then
        return true
	elseif Lib.Unusable[id] == nil and C.Item.IsEquippableItem(id) then
		Lib.Unusable[id] = (function()
			local data = Lib.Tooltips[id]
			local lines = data and data.lines
			if not lines then
				return
			end
			for i = #lines-1, 5, -1 do
				local leftText = lines[i] and lines[i].leftText
				local class = leftText and leftText:match(L.CLASS_REQUIREMENT)
				if class then
					return not class:find(L.PLAYER_CLASS, 1, true)
				end
			end
		end)() or false
    end
	return Lib.Unusable[id]
end

function Lib:IsQuestItem(id)
	local _,_,_,_,_,_,_,_,_,_,_,class,_,bind = C.Item.GetItemInfo(id)

	if (class == Enum.ItemClass.Questitem or bind == LE_ITEM_BIND_ON_ACQUIRE) and Lib.Bangs[id] == nil then
		Lib.Bangs[id] = (function()
			local data = Lib.Tooltips[id]
			local lines = data and data.lines
			if lines then
				for i = 2, min(4, #lines) do
					local leftText = lines[i] and lines[i].leftText
					if leftText and leftText:find(ITEM_STARTS_QUEST, 1, true) then
						return true
					end
				end
			end
		end)() or false
	end

	if Lib.Bangs[id] then
		return true, true
	else
		return class == Enum.ItemClass.Questitem or bind == LE_ITEM_BIND_QUEST
	end
end

function Lib:Objectify(item)
	if type(item) == 'table' then
		local link = C.Item.DoesItemExist(item) and C.Item.GetItemLink(item)
    	return link and {location = item, link = link}
	end
	return item and {link = item}
end


--[[ Sets and Collections ]]--

if WOW_PROJECT_ID == WOW_PROJECT_MAINLINE or WOW_PROJECT_ID == 18 then
	Lib.Frame:RegisterEvent('TRANSMOG_COLLECTION_UPDATED')

	function Lib:IsUncollected(id, link)
		local key = link or id
		if id and not Lib.Collected[key] and C.Item.IsDressableItemByID(id) then
			local data = link and Lib.Tooltips[link] or not C.TransmogCollection.PlayerHasTransmog(id) and Lib.Tooltips[id]
			if data and #data.lines > 0 then
				local missing = data.lines[#data.lines].leftText == TRANSMOGRIFY_TOOLTIP_APPEARANCE_UNKNOWN
				Lib.Collected[key] = not missing
				return missing
			end
		end
	end
else
	Lib.IsUncollected = nop
end

if C.AddOns.IsAddOnLoaded('ItemRack') then
	function Lib:BelongsToSet(id, search)
		if C.Item.IsEquippableItem(id) then
			for name, set in pairs(ItemRackUser.Sets) do
				if name:sub(1,1) ~= '' and (not search or Parser:FindOne(search, name)) then
					for _, item in pairs(set.equip) do
						if ItemRack.SameID(id, item) then
							return true
						end
					end
				end
			end
		end
	end

elseif WOW_PROJECT_ID ~= WOW_PROJECT_CLASSIC then
	function Lib:BelongsToSet(id, search)
		if C.Item.IsEquippableItem(id) then
			for i, setID in pairs(C.EquipmentSet.GetEquipmentSetIDs()) do
				local name = C.EquipmentSet.GetEquipmentSetInfo(setID)
				if not search or Parser:FindOne(search, name) then
					local items = C.EquipmentSet.GetItemIDs(setID)
					for _, item in pairs(items) do
						if id == item then
							return true
						end
					end
				end
			end
		end
	end

else
	Lib.BelongsToSet = nop
end


--[[ Tooltip Cache ]]--

if not Lib.Tooltips then
	C_Timer.NewTicker(60, function()
		wipe(Lib.Tooltips)
		wipe(Lib.Instances)
	end)
end

Lib.Instances = {}
Lib.Tooltips = setmetatable({}, {
	__index = function(t, key)
		local data = (type(key) == 'number' and C.TooltipInfo.GetItemByID or C.TooltipInfo.GetHyperlink)(key)
		if data and data.lines and (#data.lines > 1 or data.battlePetName) then
			if data.dataInstanceID then
				Lib.Instances[data.dataInstanceID] = key
			end
			t[key] = data
		end
		return data
	end})

Lib.Frame:RegisterEvent('TOOLTIP_DATA_UPDATE')
Lib.Frame:SetScript('OnEvent', function(_, event, instance)
	local key = Lib.Instances[instance]
	if key then
		Lib.Instances[instance] = nil
		Lib.Tooltips[key] = nil
	end
end)