-- Affiche le score GearHelper de chaque pièce équipée et le total sur la fiche personnage

local SLOT_BUTTONS = {
    [INVSLOT_HEAD] = "CharacterHeadSlot",
    [INVSLOT_NECK] = "CharacterNeckSlot",
    [INVSLOT_SHOULDER] = "CharacterShoulderSlot",
    [INVSLOT_BACK] = "CharacterBackSlot",
    [INVSLOT_CHEST] = "CharacterChestSlot",
    [INVSLOT_WRIST] = "CharacterWristSlot",
    [INVSLOT_HAND] = "CharacterHandsSlot",
    [INVSLOT_WAIST] = "CharacterWaistSlot",
    [INVSLOT_LEGS] = "CharacterLegsSlot",
    [INVSLOT_FEET] = "CharacterFeetSlot",
    [INVSLOT_FINGER1] = "CharacterFinger0Slot",
    [INVSLOT_FINGER2] = "CharacterFinger1Slot",
    [INVSLOT_TRINKET1] = "CharacterTrinket0Slot",
    [INVSLOT_TRINKET2] = "CharacterTrinket1Slot",
    [INVSLOT_MAINHAND] = "CharacterMainHandSlot",
    [INVSLOT_OFFHAND] = "CharacterSecondaryHandSlot"
}

local slotTexts = {}
local totalText

local function GetSlotText(slotId)
    if not slotTexts[slotId] then
        local button = _G[SLOT_BUTTONS[slotId]]
        local text = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
        text:SetPoint("BOTTOM", 0, 2)
        slotTexts[slotId] = text
    end

    return slotTexts[slotId]
end

local function GetSlotScore(slotId)
    local link = GetInventoryItemLink("player", slotId)
    if not link then
        return nil
    end

    if not C_Item.IsItemDataCachedByID(link) then
        Item:CreateFromItemLink(link):ContinueOnItemLoad(
            function()
                GearHelper:UpdateCharacterScores()
            end
        )
        return nil
    end

    local item = GHItem:Create(link)
    if item.isEmpty then
        return nil
    end

    return item:GetScore()
end

function GearHelper:UpdateCharacterScores()
    if not PaperDollFrame:IsVisible() then
        return
    end

    local enabled = self.db.profile.showCharacterScore
    local total = 0

    for slotId in pairs(SLOT_BUTTONS) do
        local score = enabled and GetSlotScore(slotId)
        local text = GetSlotText(slotId)
        text:SetText(score and string.format("%.0f", score) or "")
        total = total + (score or 0)
    end

    if not totalText then
        totalText = PaperDollFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        totalText:SetPoint("BOTTOM", CharacterModelScene, "BOTTOM", 0, 30)
    end

    totalText:SetText(enabled and string.format(self.locals["characterScore"], total) or "")
end

function GearHelper:HookCharacterFrame()
    PaperDollFrame:HookScript(
        "OnShow",
        function()
            GearHelper:UpdateCharacterScores()
        end
    )
end
