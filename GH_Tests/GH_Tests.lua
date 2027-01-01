-- Tests run against the real WoW API, at login and when the equipment changes.
-- Needs the WoWUnit addon. This folder is never published.

local IsTrue, AreEqual = WoWUnit.IsTrue, WoWUnit.AreEqual
local Tests = WoWUnit("GearHelper", "PLAYER_LOGIN", "PLAYER_EQUIPMENT_CHANGED")

--- Items currently equipped, as GearHelper sees them
local function EquippedItems()
    local items = {}
    for slot = INVSLOT_FIRST_EQUIPPED, INVSLOT_LAST_EQUIPPED do
        local link = GetInventoryItemLink("player", slot)
        if link then
            local item = GHItem:Create(link)
            if not item.isEmpty then
                items[slot] = item
            end
        end
    end
    return items
end

function Tests:TheApiFunctionsWeUseStillExist()
    IsTrue(C_Item and C_Item.GetItemInfo and C_Item.GetItemInfoInstant)
    IsTrue(C_Container and C_Container.UseContainerItem)
    IsTrue(C_TooltipInfo and C_TooltipInfo.GetHyperlink)
    IsTrue(TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall)
    IsTrue(C_ChatInfo and C_ChatInfo.SendAddonMessage)
    IsTrue(ContainerFrameUtil_EnumerateContainerFrames)
end

function Tests:TheVersionPrefixIsRegistered()
    IsTrue(C_ChatInfo.IsAddonMessagePrefixRegistered(GearHelperVars.prefixAddon))
end

function Tests:TheVersionIsMajorMinorFix()
    IsTrue(string.match(GearHelperVars.version, "^%d+%.%d+%.%d+$"))
end

function Tests:MyClassHasItsEquippableTypes()
    local _, class = UnitClass("player")
    IsTrue(next(ITEM_TYPES_EQUIPPABLE_BY_CLASS[class]))
end

function Tests:MySpecHasNoxxicWeights()
    local spec = C_SpecializationInfo.GetSpecialization()
    -- Characters without a specialization yet have no weights
    if not spec or spec > GetNumSpecializations() then
        return
    end

    local templates = GearHelper.db.global.templates[C_SpecializationInfo.GetSpecializationInfo(spec)]
    IsTrue(templates and templates.NOX)
end

function Tests:StatsAreReadFromEquippedItems()
    for _, item in pairs(EquippedItems()) do
        IsTrue(next(item:GetStats()))
    end
end

function Tests:EquippedItemsCanBeCompared()
    for _, item in pairs(EquippedItems()) do
        local result = GearHelper:CompareWithEquipped(item)
        IsTrue(result and result.delta)
    end
end

function Tests:AnEquippedItemIsNotAnUpgrade()
    for _, item in pairs(EquippedItems()) do
        AreEqual(false, GearHelper:IsItemBetter(item))
    end
end
