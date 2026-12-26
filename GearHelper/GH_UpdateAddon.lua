---Tell the player when someone in their guild or group runs a newer GearHelper

local DOWNLOAD_URL = "https://www.curseforge.com/projects/101055"
local SEND_INTERVAL = 60 -- seconds between two messages on the same channel

local lastSent = {}
local notifiedVersion

---@param version string "major.minor.fix"
---@return number|nil Comparable value, nil if the version is malformed
local function VersionValue(version)
    local major, minor, fix = string.match(version or "", "^(%d+)%.(%d+)%.(%d+)$")
    if not major then
        return nil
    end

    return major * 1000000 + minor * 1000 + fix
end

---Send our version on a channel, at most once per SEND_INTERVAL
---@param channel string GUILD, PARTY, RAID or INSTANCE_CHAT
local function SendVersion(channel)
    -- Developer characters run unreleased versions: never advertise them
    if GearHelper:IsAdmin() then
        return
    end

    if lastSent[channel] and GetTime() - lastSent[channel] < SEND_INTERVAL then
        return
    end

    lastSent[channel] = GetTime()
    C_ChatInfo.SendAddonMessage(GearHelperVars.prefixAddon, "version;" .. GearHelperVars.version, channel)
end

---@return string|nil Channel of the current group
local function GetGroupChannel()
    if IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then
        return "INSTANCE_CHAT"
    elseif IsInRaid() then
        return "RAID"
    elseif IsInGroup() then
        return "PARTY"
    end
end

function GearHelper:BroadcastGroupVersion()
    local channel = GetGroupChannel()
    if channel then
        SendVersion(channel)
    end
end

function GearHelper:BroadcastVersion()
    if IsInGuild() then
        SendVersion("GUILD")
    end
    self:BroadcastGroupVersion()
end

---@param message string Addon message received with our prefix
---@param channel string Channel it came from
function GearHelper:ReceiveVersion(message, channel)
    local version = string.match(message, "^version;(.+)$")
    local theirs = VersionValue(version)
    local mine = VersionValue(GearHelperVars.version)
    if not theirs or not mine then
        return
    end

    if theirs < mine then
        SendVersion(channel)
    elseif theirs > mine and theirs > (VersionValue(notifiedVersion) or 0) then
        notifiedVersion = version
        self:Print(string.format(self.locals["newVersionAvailable"], version, GearHelperVars.version, DOWNLOAD_URL))
    end
end
