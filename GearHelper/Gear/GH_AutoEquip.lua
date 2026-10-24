local L = LibStub("AceLocale-3.0"):GetLocale("GearHelper")

local function AutoEquipBetterItems()
    if not GearHelper.db.profile.autoEquipLooted.actual then
        return
    end

    AUTO_EQUIP_ONGOING = true

    for bagId, bagItems in pairs(GearHelperVars.bagsItems) do
        for _, entry in pairs(bagItems) do
            local item = entry.item
            if GearHelper:IsItemBetter(item) then
                GearHelper:Print("AutoEquip: equipping " .. item.itemLink, "autoEquip")
                C_Container.PickupContainerItem(bagId, entry.slot)
                AutoEquipCursorItem()
            end
        end
    end

    AUTO_EQUIP_ONGOING = false
end

function GearHelper:TriggerAutoEquip()
    C_Timer.After(0.5, AutoEquipBetterItems)
end
