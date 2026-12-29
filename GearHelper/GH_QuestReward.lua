-- Affiche sur chaque choix de récompense le gain de score par rapport à l'équipement porté,
-- marque le meilleur choix (flèche), ou à défaut le plus cher à revendre (pièce)

local overlays = {}

local function HideOverlays()
    for _, overlay in pairs(overlays) do
        overlay.icon:Hide()
        overlay.text:Hide()
    end
end

local function GetOverlay(button)
    if not overlays[button] then
        local icon = button:CreateTexture(nil, "OVERLAY")
        icon:SetSize(18, 18)
        icon:SetPoint("TOPLEFT")

        local text = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        text:SetPoint("BOTTOMRIGHT", -2, 2)

        overlays[button] = {icon = icon, text = text}
    end

    return overlays[button]
end

local function GetGain(item)
    if GHItem:IsEquippedItem(item) then
        return 0
    end

    local result = GearHelper:CompareWithEquipped(item)
    if result.combinable then
        return result.combinable.combinedScoreDelta
    end

    local best
    for _, delta in pairs(result.delta) do
        if not best or delta > best then
            best = delta
        end
    end

    return best
end

-- allGear est faux si un choix n'est pas une pièce d'équipement ou n'est pas encore chargé :
-- dans ce cas on ne choisit jamais à la place du joueur
local function EvaluateChoices(onItemLoaded)
    local choices = {gains = {}, allGear = true}
    local bestPrice = 0

    for i = 1, GetNumQuestChoices() do
        local link = GetQuestItemLink("choice", i)

        if not link then
            choices.allGear = false
        elseif not C_Item.IsItemDataCachedByID(link) then
            choices.allGear = false
            if onItemLoaded then
                Item:CreateFromItemLink(link):ContinueOnItemLoad(onItemLoaded)
            end
        else
            local _, _, quantity = GetQuestItemInfo("choice", i)
            local price = (select(11, C_Item.GetItemInfo(link)) or 0) * math.max(quantity or 1, 1)
            if price > bestPrice then
                bestPrice, choices.mostExpensive = price, i
            end

            local item = GHItem:Create(link)
            if item.isEmpty then
                choices.allGear = false
            elseif item:IsEquippableByMe() then
                local gain = GetGain(item)
                choices.gains[i] = gain
                if gain and gain > 0 and (not choices.best or gain > choices.gains[choices.best]) then
                    choices.best = i
                end
            end
        end
    end

    return choices
end

local function IsQuestFrameShowingRewards()
    return QuestFrame:IsShown() and not QuestInfoFrame.questLog
end

function GearHelper:ShowQuestRewardScores()
    HideOverlays()

    if not IsQuestFrameShowingRewards() then
        return
    end

    local choices = EvaluateChoices(
        function()
            GearHelper:ShowQuestRewardScores()
        end
    )

    for _, button in ipairs(QuestInfoFrame.rewardsFrame.RewardButtons) do
        if button:IsShown() and button.type == "choice" then
            local index = button:GetID()
            local gain = choices.gains[index]
            local overlay = GetOverlay(button)

            if gain then
                local color = gain > 0 and "|cff00ff00+" or "|cffff4040"
                overlay.text:SetText(color .. string.format("%.1f", gain) .. "|r")
                overlay.text:Show()
            end

            if index == choices.best then
                overlay.icon:SetAtlas("bags-greenarrow")
                overlay.icon:Show()
            elseif not choices.best and index == choices.mostExpensive then
                overlay.icon:SetAtlas("bags-junkcoin")
                overlay.icon:Show()
            end
        end
    end
end

-- Option désactivée par défaut. Ne rend jamais une quête qui coûte de l'or, et ne choisit
-- qu'une amélioration certaine quand il y a plusieurs récompenses
function GearHelper:AutoAcceptQuestReward()
    if not self.db.profile.autoAcceptQuestReward or GetQuestMoneyToGet() > 0 then
        return
    end

    local numChoices = GetNumQuestChoices()
    if numChoices <= 1 then
        GetQuestReward(numChoices)
        return
    end

    local choices = EvaluateChoices()
    if choices.allGear and choices.best then
        GetQuestReward(choices.best)
    end
end

function GearHelper:HookQuestRewards()
    -- Les boutons de récompense sont partagés avec le journal de quêtes : on repart de zéro
    -- à chaque affichage
    hooksecurefunc(
        "QuestInfo_Display",
        function()
            GearHelper:ShowQuestRewardScores()
        end
    )
end
