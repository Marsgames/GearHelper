local function loadItems()
    -- Exists in the game's Lua 5.1, not in recent interpreters
    table.foreach = table.foreach or function(list, fn)
        for k, v in pairs(list) do fn(k, v) end
    end
    GearHelper = {Print = function() end}
    INVTYPE_TO_IGNORE = {}
    ITEM_TYPES_EQUIPPABLE_BY_CLASS = {WARRIOR = {"Plate"}, PRIEST = {Tissu = "Cloth"}}
    C_Item = {GetItemInventoryTypeByID = function() return 5 end}
    UnitLevel = function() return 90 end
    UnitClass = function() return "Warrior", "WARRIOR" end
    ARMOR, ARMOR_TEMPLATE = "Armor", "%s Armor"
    DPS_TEMPLATE = "(%s damage per second)"
    ITEM_MOD_DAMAGE_PER_SECOND_SHORT = "DPS"
    LARGE_NUMBER_SEPERATOR = ","
    dofile("GearHelper/Gear/GH_Items.lua")
end

local function item(equipLoc, subType)
    return setmetatable({id = 1, levelRequired = 1, equipLoc = equipLoc, subType = subType}, GHItem)
end

local function statsOf(text)
    GearHelper.GetTooltipDataForItem = function() return {lines = {{leftText = text}}} end
    local read = item("INVTYPE_CHEST", "Plate")
    read.itemLink, read.stats = "link", {}
    return read:GetStats()
end

test("a warrior cannot equip a cloth chest but can wear any cloak", function()
    loadItems()
    assertEquals(false, item("INVTYPE_CHEST", "Cloth"):IsEquippableByMe())
    assertEquals(true, item("INVTYPE_CLOAK", "Cloth"):IsEquippableByMe())
end)

test("stats with a thousands separator are read whole", function()
    loadItems()
    assertEquals(1234, statsOf("+1,234 Intellect").Intellect)
    assertEquals(2500, statsOf("2,500 Armor").Armor)
end)

test("damage per second keeps its integer part", function()
    loadItems()
    assertEquals(234.5, statsOf("(234.5 damage per second)").DPS)
    LARGE_NUMBER_SEPERATOR = "."
    assertEquals(1234.5, statsOf("(1.234,5 damage per second)").DPS)
end)

test("reset keeps the custom templates of every profile", function()
    local sv = {global = {x = 1}, profiles = {Main = {CW = {Tank = {Stamina = 2}}, sellGreyItems = false}, Alt = {CW = {}}}}
    GearHelper = {db = {sv = sv, ResetDB = function() sv.global, sv.profiles = nil, nil end}}
    ReloadUI = function() end
    LibStub = function() return {GetLocale = function() return {} end} end
    dofile("GearHelper/Commands/GH_SlashMethods.lua")
    GearHelper:SlashReset()
    assertEquals(2, sv.profiles.Main.CW.Tank.Stamina)
    assertEquals(nil, sv.profiles.Main.sellGreyItems)
    assertEquals(nil, sv.global)
end)
