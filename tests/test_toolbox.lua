dofile("GH_Utils/GH_Toolbox.lua")

test("MySplit cuts on the separator", function()
    local parts = GHToolbox:MySplit("a,b,c", ",")
    assertEquals(3, #parts)
    assertEquals("b", parts[2])
end)

test("ColorizeString ignores the case of the color", function()
    assertEquals("|cFFFFFF00x", GHToolbox:ColorizeString("x", "Yellow"))
end)

test("ColorizeString keeps the text for an unknown color", function()
    assertEquals("x", GHToolbox:ColorizeString("x", "mauve"))
end)

test("TableConcat appends the second list", function()
    local result = GHToolbox:TableConcat({1}, {2, 3})
    assertEquals(3, #result)
    assertEquals(3, result[3])
end)

test("GetArraySize counts every key", function()
    assertEquals(2, GHToolbox:GetArraySize({a = 1, b = 2}))
end)
