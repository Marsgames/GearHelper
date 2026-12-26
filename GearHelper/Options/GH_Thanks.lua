-- Contributeurs, affichés dans Options > GearHelper > Remerciements
local contributors = {
    {"Nirek", "Bug report + bug fix"},
    {"titaniumcoder", "Bug report + bug fix"},
    {"deathcore01", "Bug report + DE translation"},
    {"Ricosoft", "DE translation"},
    {"gOOvER", "DE translation"},
    {"yasen", "ZH translation"},
    {"ArnosEmpero", "Bug report"},
    {"Schwoops", "Bug report"},
    {"666cursed666", "Bug report"},
    {"xevilgrin", "Bug report"},
    {"Comicus", "Bug report"},
    {"Merxion", "Bug report"},
    {"treyer75", "Bug report"},
    {"canlo21", "Bug report"},
    {"Veritias", "Bug report"},
    {"aresyyywang", "Bug report"},
    {"Seanross19", "Bug report"},
    {"jmac420", "Bug report"},
    {"cptcl", "Bug report"},
    {"NaomiErin", "Bug report"},
    {"CeloSG", "Bug report + DE translation"},
    {"MaYcKe25", "BR translation"},
    {"john_yasen", "CN translation"},
    {"Imna1975", "Bug report"},
    {"the777ahmad", "Bug report"},
    {"Newill-Kristin", "Bug report"},
    {"zloy-online", "Bug report"},
    {"vaendryl", "Bug report"},
    {"TheRedBull", "Bug report"},
    {"MarshallBuhl", "Bug report"},
    {"Zallanon", "Bug report"},
    {"cz016m", "Bug report"},
    {"tomas352000", "Bug report"},
    {"keithgeeker", "Bug report + improvement"},
    {"knightfire120", "Bug report"},
    {"netaras", "KR translation"}
}

function GHOptions:GenerateThanksTable()
    local args = {}
    for i, contributor in ipairs(contributors) do
        args["contributor" .. i] = {
            order = i,
            type = "description",
            fontSize = "medium",
            name = "|cffffff00" .. contributor[1] .. "|r - " .. contributor[2]
        }
    end

    return {name = GearHelper.locals["thanksPanel"], type = "group", args = args}
end
