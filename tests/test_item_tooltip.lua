local function hover(showNotEquippable)
    local hook, lines
    GearHelper = {
        db = {profile = {computeNotEquippable = showNotEquippable}},
        locals = {itemNotEquippable = "not equippable"},
        Print = function() end,
        GetDropInfo = function() return {} end,
        AddLinesOnTooltip = function(_, _, added) lines = added end
    }
    GHToolbox = {
        ColorizeString = function(_, text) return text end,
        TableConcat = function(_, first) return first end
    }
    GHItem = {
        Create = function() return {itemLink = "link", IsEquippableByMe = function() return false end} end,
        IsEquippedItem = function() return false end
    }
    INVTYPE_TO_IGNORE = {}
    ITEM_DOWNGRADE_TOOLTIP_BORDER = {r = 1, g = 0, b = 0}
    C_Item = {GetItemInventoryTypeByID = function() return 1 end}
    TooltipUtil = {GetDisplayedItem = function() return "name", "link" end}
    Enum = {TooltipDataType = {Item = 0}}
    TooltipDataProcessor = {AddTooltipPostCall = function(_, callback) hook = callback end}
    GameTooltip = {HookScript = function() end, NineSlice = {SetBorderColor = function() end}}

    dofile("GearHelper/Hooks/GH_ItemTooltip.lua")
    GearHelper:HookItemTooltip()
    hook(GameTooltip)
    return lines
end

test("non equippable items are marked when the option is on", function()
    assertEquals("not equippable", hover(true)[1])
end)

test("non equippable items are left alone when the option is off", function()
    assertEquals(0, #hover(false))
end)
