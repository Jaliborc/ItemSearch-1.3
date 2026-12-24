local Tests = WoWUnit and WoWUnit('ItemSearch-1.3', 'PLAYER_LOGIN', 'GET_ITEM_INFO_RECEIVED')
if not Tests then return end

local C = LibStub('C_Everywhere')
local Unfit = LibStub('Unfit-1.0')
local Search = LibStub('ItemSearch-1.3')
local Replace, Return = WoWUnit.Replace, WoWUnit.Return
local IsTrue, IsFalse = WoWUnit.IsTrue, WoWUnit.IsFalse

function Tests:BasicItem()
	local item = '\124cffa335ee\124Hitem:12590::::::::60:::::\124h[Felstriker]\124h\124r'

	IsTrue(Search:Matches(item, 'felstriker'))
	IsTrue(Search:Matches(item, 'dagger'))
	IsTrue(Search:Matches(item, 'slot:hand'))

	IsTrue(Search:Compile('felstriker')(item))
	IsTrue(Search:Compile('dagger')(item))
	IsTrue(Search:Compile('slot:hand')(item))
end

function Tests:IsUnusable()
	Replace(Unfit.unusable[Enum.ItemClass.Weapon], Enum.ItemWeaponSubclass.Dagger, true)
	IsTrue(Search:IsUnusable(12590)) -- Felstriker
	IsFalse(Search:IsUnusable(725)) -- Gnoll Paw
end

function Tests:IsQuestItem()
	IsTrue(Search:IsQuestItem(725)) -- Gnoll Paw
	IsFalse(Search:IsQuestItem(12590)) -- Felstriker
end

if Search.IsUncollected ~= nop then
	function Tests:IsUncollected()
		Replace(Search, 'Collected', {})
		Return(C.TransmogCollection, 'PlayerHasTransmog', true)
		Return(C.TooltipInfo, 'GetHyperlink', {lines = {{leftText = TRANSMOGRIFY_TOOLTIP_APPEARANCE_UNKNOWN}}})

		IsFalse(Search:IsUncollected(12590)) -- Felstriker
		IsTrue(Search:IsUncollected(12590, 'item:12590:1')) -- Felstriker with link tooltip
	end

	function Tests:TooltipCache()
		local link, calls = 'item:12590:1', 0
		Replace(Search, 'Collected', {})
		Replace(Search, 'Tooltips', setmetatable({}, getmetatable(Search.Tooltips)))
		Replace(C.TooltipInfo, 'GetHyperlink', function()
			calls = calls + 1
			return {lines = {{leftText = 'Felstriker'}, {leftText = TRANSMOGRIFY_TOOLTIP_APPEARANCE_UNKNOWN}}}
		end)

		IsTrue(Search:IsUncollected(12590, link))
		IsTrue(Search:IsUncollected(12590, link))
		IsTrue(Search:Matches(link, 'tt:felstriker'))
		IsTrue(calls == 1)
	end
end

if WOW_PROJECT_ID ~= 18 then
	if C_ArtifactUI then
		function Tests:ArtifactRelic()
			local item = '\124cffa335ee\124Hitem:140040::::::::120:::::\124h[Comet Dust]\124h\124r'

			IsTrue(Search:Matches(item, 'relic'))
			IsTrue(Search:Matches(item, 'artif'))
			IsTrue(Search:Matches(item, 'artifact'))
		end
	end

	if C_AzeriteItem and C_CurrencyInfo.GetAzeriteCurrencyID then
		function Tests:Azerite()
			local shoulder = '\124cffa335ee\124Hitem:161391::::::::120::::2:4822:1477:\124h[Deathshambler\'s Shoulderpads]\124h\124r'
			local heart = '\124cffe5cc80\124Hitem:158075::::::::120:::::\124h[Heart of Azeroth]\124h\124r'

			IsTrue(Search:Matches(shoulder, 'azer'))
			IsTrue(Search:Matches(shoulder, 'azerite'))

			IsTrue(Search:Matches(heart, 'azer'))
			IsTrue(Search:Matches(heart, 'azerite'))
		end
	end

	if C_Garrison then
		function Tests:ChampionEquipment()
			local item = '\124cffff8000\124Hitem:147556::::::::120:::::\124h[Cloak of Concealment]\124h\124r'

			IsTrue(Search:Matches(item, 'champ'))
			IsTrue(Search:Matches(item, 'champion'))
			IsTrue(Search:Matches(item, 'mission'))
		end
	end
end
