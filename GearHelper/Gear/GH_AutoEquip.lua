-- Liens déjà tentés pendant la session : évite de boucler sur un équipement refusé,
-- et de remettre un objet que le joueur a volontairement retiré.
local attempted = {}
local isPending = false

-- On n'équipe jamais un objet que l'équiper lierait au personnage
local function IsSafeToBind(bagId, slot, itemLink)
    local info = C_Container.GetContainerItemInfo(bagId, slot)
    if not info then
        return false
    end

    if info.isBound then
        return not C_Item.IsBoundToAccountUntilEquip(ItemLocation:CreateFromBagAndSlot(bagId, slot))
    end

    return select(14, C_Item.GetItemInfo(itemLink)) == Enum.ItemBind.None
end

-- Retourne le gain et l'emplacement à remplacer (0 = les deux mains, pour une arme à deux mains)
local function GetBestSlot(item)
    if not GearHelper:IsItemBetter(item) then
        return nil
    end

    local result = GearHelper:CompareWithEquipped(item)
    -- Une arme à une main face à une arme à deux mains demande deux objets : laissé au joueur
    if result.combinable then
        return nil
    end

    local bestGain, bestSlot = 0, nil
    for slotId, gain in pairs(result.delta) do
        if gain > bestGain then
            bestGain, bestSlot = gain, slotId
        end
    end

    return bestSlot and bestGain, bestSlot
end

local function FindBestUpgrade()
    local best

    for bagId = 0, NUM_BAG_SLOTS do
        for _, entry in pairs(GearHelperVars.bagsItems[bagId] or {}) do
            local link = entry.item.itemLink
            if
                not attempted[link] and C_Container.GetContainerItemLink(bagId, entry.slot) == link and
                    IsSafeToBind(bagId, entry.slot, link)
             then
                local gain, targetSlot = GetBestSlot(entry.item)
                if gain and (not best or gain > best.gain) then
                    best = {gain = gain, targetSlot = targetSlot, bagId = bagId, slot = entry.slot, link = link}
                end
            end
        end
    end

    return best
end

-- Un seul objet par passage : l'équiper redéclenche BAG_UPDATE_DELAYED, qui relance
-- la comparaison avec l'équipement à jour
local function AutoEquipBestUpgrade()
    isPending = false

    if not GearHelper.db.profile.autoEquipLooted.actual then
        return
    end

    -- En combat, PLAYER_REGEN_ENABLED relancera la recherche
    if InCombatLockdown() or UnitIsDeadOrGhost("player") or CursorHasItem() then
        return
    end

    local best = FindBestUpgrade()
    if not best then
        return
    end

    attempted[best.link] = true
    C_Container.PickupContainerItem(best.bagId, best.slot)
    if best.targetSlot == 0 then
        AutoEquipCursorItem()
    else
        EquipCursorItem(best.targetSlot)
    end
    ClearCursor()

    if GearHelper.db.profile.printWhenEquip then
        print(string.format(GearHelper.locals["autoEquipMessage"], best.link))
    end
end

function GearHelper:TriggerAutoEquip()
    if isPending then
        return
    end

    isPending = true
    C_Timer.After(0.5, AutoEquipBestUpgrade)
end
