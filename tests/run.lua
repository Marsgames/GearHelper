-- Minimal test runner, no dependency. From the repository root: lua tests/run.lua
local files = {"tests/test_toolbox.lua", "tests/test_update_notification.lua", "tests/test_item_tooltip.lua", "tests/test_audit_fixes.lua"}
local passed, failed = 0, 0

function test(name, body)
    local ok, err = pcall(body)
    if ok then
        passed = passed + 1
    else
        failed = failed + 1
        print("FAIL " .. name .. "\n  " .. tostring(err))
    end
end

function assertEquals(expected, actual)
    if expected ~= actual then
        error("expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
    end
end

for _, file in ipairs(files) do
    dofile(file)
end

print(passed .. " passed, " .. failed .. " failed")
os.exit(failed == 0 and 0 or 1)
