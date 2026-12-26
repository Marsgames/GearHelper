function GHEvents:CHAT_MSG_LOOT(message, language, sender, channelString, target, flags, unknown1, channelNumber, channelName, unknown2, counter)
    GearHelper:CreateLinkAskIfHeNeeds(0, message, sender, language, channelString, target, flags, unknown1, channelNumber, channelName, unknown2, counter)
end

function GHEvents:CHAT_MSG_ADDON(prefix, message, channel)
    -- Since 12.0, payloads can be secret values that addons cannot read
    if issecretvalue and (issecretvalue(prefix) or issecretvalue(message)) then
        return
    end
    if prefix == GearHelperVars.prefixAddon then
        GearHelper:ReceiveVersion(message, channel)
    end
end

function GHEvents:GROUP_ROSTER_UPDATE()
    GearHelper:BroadcastGroupVersion()
end
