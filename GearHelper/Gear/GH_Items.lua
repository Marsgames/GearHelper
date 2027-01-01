GHItem = {}
GHItem.__index = GHItem

function GHItem:Create(itemLink)
    local this = {
        itemLink = "",
        itemString = "",
        rarity = 0,
        levelRequired = 0,
        id = 0,
        type = "",
        subType = "",
        equipLoc = "",
        equipLocIndex = 0,
        name = "",
        stats = {},
        iLvl = 0,
        isEmpty = true
    }

    setmetatable(this, GHItem)

    if not itemLink or securecall(C_Item.IsCosmeticItem, itemLink) or INVTYPE_TO_IGNORE[C_Item.GetItemInventoryTypeByID(itemLink)] then
        return this
    end

    local item = Item:CreateFromItemLink(itemLink)

    if item:IsItemEmpty() or GearHelper.itemSlot[select(4, securecall(C_Item.GetItemInfoInstant, itemLink))] == nil then
        return this
    end

    if (item:IsItemDataCached() == false) then
        GearHelper:Print("GHItem:Create - Item " .. itemLink .. " not in cache aborting waiting for loading", "item")
        return this
    end

    this.itemLink = itemLink
    this.itemString = string.match(this.itemLink, "item[%-?%d:]+")
    this.rarity = item:GetItemQuality()
    _, _, _, _, this.levelRequired = securecall(C_Item.GetItemInfo, this.itemLink)
    this.id, this.type, this.subType, this.equipLoc = securecall(C_Item.GetItemInfoInstant, this.itemLink)
    this.name = item:GetItemName()
    this.iLvl = item:GetCurrentItemLevel()
    this.isEmpty = false

    return this
end

function GHItem:CreateEmpty()
    return self:Create(nil)
end

-- "+1,234" -> "+1234", whatever the client uses to group digits
local function RemoveThousandsSeparators(text)
    local separator = (LARGE_NUMBER_SEPERATOR or ","):gsub("%p", "%%%0")
    if separator == "" then
        return text
    end

    local count
    repeat
        text, count = text:gsub("(%d)" .. separator .. "(%d%d%d)", "%1%2")
    until count == 0

    return text
end

local function GetBasicStatFromLine(line)
    local idxStart, _, statValue, statName = string.find(RemoveThousandsSeparators(line.leftText), "+(%d+) (.+)")

    if idxStart then
        return statName, statValue
    end

    return nil
end

local function GetArmorFromLine(line)
    local fixedArmorTemplate = ARMOR_TEMPLATE:gsub("%%s", "(%%d+)")
    local idxStartArmor, _, statValueArmor, _ = string.find(RemoveThousandsSeparators(line.leftText), fixedArmorTemplate)

    if idxStartArmor then
        return ARMOR, statValueArmor
    end

    return nil
end

local function GetDPSFromLine(line)
    local fixedDPSTemplate = DPS_TEMPLATE:gsub("%(", ""):gsub("%)", ""):gsub("%%s", "(%%d[%%d.,]*)")
    local idxStartDPS, _, statValueDPS, _ = string.find(RemoveThousandsSeparators(line.leftText), fixedDPSTemplate)

    if idxStartDPS then
        local formattedValue = statValueDPS:gsub(",", ".")
        return ITEM_MOD_DAMAGE_PER_SECOND_SHORT, tonumber(formattedValue)
    end

    return nil
end

function GHItem:GetStats()
    if next(self.stats) == nil then
        local tooltipData = GearHelper:GetTooltipDataForItem(self.itemLink)

        for _, line in ipairs(tooltipData.lines) do
            if GetBasicStatFromLine(line) then
                local statName, statValue = GetBasicStatFromLine(line)
                if statName == nil then
                    return
                end
                self.stats[statName] = tonumber(statValue)
            elseif GetArmorFromLine(line) then
                local statName, statValue = GetArmorFromLine(line)
                if statName == nil then
                    return
                end
                self.stats[statName] = tonumber(statValue)
            elseif GetDPSFromLine(line) then
                local statName, statValue = GetDPSFromLine(line)
                if statName == nil then
                    return
                end
                self.stats[statName] = tonumber(statValue)
            end
        end

        GearHelper:Print("Statistics extracted from tooltip for " .. self.itemLink, "item")
        GearHelper:Print(self.stats, "item")
    end

    return self.stats
end

---Check if the item is currently equipped
---Rely on C_Item.IsEquippedItem if the item is not equipped
---BUT compare item level with equipped item if C_Item.IsEquippedItem says it's equipped
---@param ghItem GHItem The result of GHItem:Create(itemLink)
---@return boolean True if the item is equipped, false otherwise
function GHItem:IsEquippedItem(ghItem)
    if not C_Item.IsEquippedItem(ghItem.id) then
        return false
    end

    local slotInfo = GearHelper.itemSlot[ghItem.equipLoc]
    if not slotInfo then
        return false
    end

    for _, slotId in ipairs(slotInfo.slots) do
        local equippedItem = GearHelperVars.charInventory[slotId]
        if equippedItem and not equippedItem.isEmpty and equippedItem.iLvl == ghItem.iLvl then
            return true
        end
    end

    return false
end

function GHItem:IsEquippableByMe()
    if (self.id == nil) then
        do
            return
        end
    end
    local inventoryType = C_Item.GetItemInventoryTypeByID(self.id)

    if INVTYPE_TO_IGNORE[inventoryType] or inventoryType == 0 then
        GearHelper:Print("IsEquippableByMe - InvType to ignore", "item")
        return false
    end

    local myLevel = UnitLevel("player")
    local _, myClass = UnitClass("player")

    if self.levelRequired > myLevel then
        GearHelper:Print("IsEquippableByMe - Required level not met", "item")
        return false
    elseif self.equipLoc == "INVTYPE_FINGER" or self.equipLoc == "INVTYPE_NECK" or self.equipLoc == "INVTYPE_TRINKET" or self.equipLoc == "INVTYPE_CLOAK" then -- Things that any class can equip
        return true
    else
        local isEquippable = false

        -- TODO: Find a better way to do this
        -- Assassination Rogues can only wear daggers
        if myClass == "ROGUE" and C_SpecializationInfo.GetSpecialization() == 1 then
            -- if subtype is not "Cuir", "Dague", or "Dagues" return false
            if self.subType ~= ITEM_TYPES_EQUIPPABLE_BY_CLASS[myClass].Cuir and self.subType ~= ITEM_TYPES_EQUIPPABLE_BY_CLASS[myClass].Dague and self.subType ~= ITEM_TYPES_EQUIPPABLE_BY_CLASS[myClass].Dagues then
                return false
            end
        end

        table.foreach(
            ITEM_TYPES_EQUIPPABLE_BY_CLASS[tostring(myClass)],
            function(_, v)
                if self.subType == v then
                    isEquippable = true
                end
            end
        )
        return isEquippable
    end
end

-- TODO: Re-Add Gems handling when DF is out
function GHItem:GetScore()
    local valueItem = 0

    if self.isEmpty then
        return 0
    end

    if GearHelper.db.profile.iLvlOption == true then
        if (GearHelper.db.profile.iLvlWeight == nil or GearHelper.db.profile.iLvlWeight == "") then
            GearHelper.db.profile.iLvlWeight = 10
        end

        valueItem = valueItem + self.iLvl * GearHelper.db.profile.iLvlWeight
    end

    for statName, statValue in pairs(self:GetStats()) do
        valueItem = valueItem + GearHelper:GetStatFromActiveTemplate(statName) * statValue
    end

    return valueItem
end
