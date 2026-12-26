-- Load a fresh copy of the module with a fake game client
local function load(options)
    local client = {sent = {}, printed = {}, now = 0}

    GearHelper = {
        locals = {newVersionAvailable = "%s %s %s"},
        IsAdmin = function() return options and options.admin or false end,
        Print = function(_, message) table.insert(client.printed, message) end
    }
    GearHelperVars = {version = "3.7.0", prefixAddon = "P"}
    C_ChatInfo = {SendAddonMessage = function(_, message, channel) table.insert(client.sent, channel .. " " .. message) end}
    GetTime = function() return client.now end
    IsInGuild = function() return true end
    IsInRaid = function() return false end
    IsInGroup = function() return false end

    dofile("GearHelper/GH_UpdateAddon.lua")
    return client
end

test("the version is sent to the guild, once a minute at most", function()
    local client = load()
    GearHelper:BroadcastVersion()
    GearHelper:BroadcastVersion()
    assertEquals(1, #client.sent)
    assertEquals("GUILD version;3.7.0", client.sent[1])
end)

test("developer characters never send their version", function()
    local client = load({admin = true})
    GearHelper:BroadcastVersion()
    GearHelper:ReceiveVersion("version;1.0.0", "GUILD")
    assertEquals(0, #client.sent)
end)

test("a newer version is announced once", function()
    local client = load()
    GearHelper:ReceiveVersion("version;3.10.0", "GUILD")
    GearHelper:ReceiveVersion("version;3.8.0", "GUILD")
    assertEquals(1, #client.printed)
end)

test("an older version gets our version back", function()
    local client = load()
    GearHelper:ReceiveVersion("version;3.6.0", "PARTY")
    assertEquals("PARTY version;3.7.0", client.sent[1])
end)

test("malformed messages are ignored", function()
    local client = load()
    GearHelper:ReceiveVersion("version;9.9", "GUILD")
    GearHelper:ReceiveVersion("askVersion;", "GUILD")
    assertEquals(0, #client.printed + #client.sent)
end)
