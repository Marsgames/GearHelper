local function TryAutoInvite(msg, sender)
    if GH_Social:IsSecret(msg, sender) then
        return
    end

    if not GH_Social.db.profile.autoInvite or not msg or GH_Social:IsMe(sender) then
        return
    end

    if msg:lower() ~= GH_Social.db.profile.inviteMessage:lower() then
        return
    end

    if not IsInRaid() and GetNumGroupMembers() == 5 then
        C_PartyInfo.ConvertToRaid()
    end
    C_PartyInfo.InviteUnit(sender)
end

function GHSocialEvents:CHAT_MSG_CHANNEL(msg, sender, lang, channel)
    TryAutoInvite(msg, sender)
    GH_Social:ShowMessageSMN(channel, sender, msg)
end

function GHSocialEvents:CHAT_MSG_WHISPER(msg, sender)
    TryAutoInvite(msg, sender)

    if GH_Social.db.profile.whisperAlert then
        PlaySound(SOUNDKIT.IG_CHAT_WHISPER_INFORM, "Master")
    end
end

function GHSocialEvents:CHAT_MSG_EMOTE(msg, sender)
    GH_Social:ShowMessageSMN("Emote", sender, msg)
end

function GHSocialEvents:CHAT_MSG_GUILD(msg, sender)
    GH_Social:ShowMessageSMN("Guild", sender, msg)
end

function GHSocialEvents:CHAT_MSG_OFFICER(msg, sender)
    GH_Social:ShowMessageSMN("Officer", sender, msg)
end

function GHSocialEvents:CHAT_MSG_PARTY(msg, sender)
    GH_Social:ShowMessageSMN("Party", sender, msg)
end

function GHSocialEvents:CHAT_MSG_PARTY_LEADER(msg, sender)
    GH_Social:ShowMessageSMN("Party", sender, msg)
end

function GHSocialEvents:CHAT_MSG_RAID(msg, sender)
    GH_Social:ShowMessageSMN("Raid", sender, msg)
end

function GHSocialEvents:CHAT_MSG_RAID_LEADER(msg, sender)
    GH_Social:ShowMessageSMN("Raid", sender, msg)
end

function GHSocialEvents:CHAT_MSG_RAID_WARNING(msg, sender)
    GH_Social:ShowMessageSMN("Raid_warning", sender, msg)
end

function GHSocialEvents:CHAT_MSG_SAY(msg, sender)
    TryAutoInvite(msg, sender)
    GH_Social:ShowMessageSMN("Say", sender, msg)
end

function GHSocialEvents:CHAT_MSG_YELL(msg, sender)
    GH_Social:ShowMessageSMN("Yell", sender, msg)
end
