GH_Social = LibStub("AceAddon-3.0"):NewAddon("GH_Social", "AceConsole-3.0", "AceEvent-3.0")

GH_Social.defaultSettings = {
    profile = {
        autoInvite = false,
        inviteMessage = "inv",
        whisperAlert = false,
        sayMyName = false,
        myNames = "",
        bossesKilled = false,
    }
}

function GH_Social:OnInitialize()
    self.db = LibStub("AceDB-3.0"):New("GH_SocialDB", GH_Social.defaultSettings)
    GH_Social_Options:GenerateOptions()
end

function GH_Social:OnEnable()
    GHSocialEvents:RegisterEvents()

    if RaidFinderQueueFrame then
        -- Les kills et la liste des raids ne sont pas toujours connus au login
        RaidFinderQueueFrame:HookScript(
            "OnShow",
            function()
                GH_Social:RefreshBossTracking()
            end
        )
    end

    if self.db.profile.bossesKilled then
        self:EnableBossTracking()
    end
end

function GH_Social:OnDisable()
    GHSocialEvents:UnregisterEvents()
end

function GH_Social:EnableBossTracking()
    self:RegisterEvent("LFG_UPDATE", GHSocialEvents.LFG_UPDATE)
    self:RegisterEvent("LFG_LOCK_INFO_RECEIVED", GHSocialEvents.LFG_UPDATE)
    RequestLFDPlayerLockInfo()
    self:RefreshBossTracking()
end

function GH_Social:DisableBossTracking()
    self:UnregisterEvent("LFG_UPDATE")
    self:UnregisterEvent("LFG_LOCK_INFO_RECEIVED")
    if RaidFinderQueueFrame then
        self:HideLfrButtons(RaidFinderQueueFrame)
    end
end

function GH_Social:RefreshBossTracking()
    if not self.db.profile.bossesKilled or not RaidFinderQueueFrame then
        return
    end

    self:CreateLfrButtons(RaidFinderQueueFrame)
    self:UpdateButtonsAndTooltips(RaidFinderQueueFrame)
    self:UpdateGHLfrButton()
    self:UpdateSelectCursor()
end

-- During chat lockdown the text and the sender are secret values that addons cannot read
function GH_Social:IsSecret(msg, sender)
    return issecretvalue ~= nil and (issecretvalue(msg) or issecretvalue(sender))
end

function GH_Social:IsMe(sender)
    return Ambiguate(sender or "", "none") == UnitName("player")
end

function GH_Social:SetInviteMessage(newMessage)
    if newMessage == nil then
        return
    end
    self.db.profile.inviteMessage = tostring(newMessage)
    print("GH_Social: Invite message set to: " .. tostring(self.db.profile.inviteMessage))
end

function GH_Social:ShowMessageSMN(channel, sender, msg)
    if not self.db.profile.sayMyName or self:IsSecret(msg, sender) or not msg or self:IsMe(sender) then
        return
    end

    local arrayNames = GHToolbox:MySplit(self.db.global.myNames or "", ",")
    if arrayNames[1] == nil then
        return
    end

    for _, name in ipairs(arrayNames) do
        name = strtrim(name):lower()
        -- Recherche littérale : un nom n'est pas un motif Lua
        if name ~= "" and string.find(msg:lower(), name, 1, true) then
            UIErrorsFrame:AddMessage(channel .. " [" .. sender .. "]: " .. msg, 0.0, 1.0, 0.0)
            PlaySound(5275, "Master")
            return
        end
    end
end
