--[[
  CraftFinder - logic.lua
  Pure Lua helpers (no Ashita calls, no packets, no files). Kept separate so the
  recipe matching can be tested outside the game.

  Recipe row layout (see recipes.lua):
    { level, crystalId, resultId, resultQty, keyItemId, 'Result Name', ingId, count, ... }
]]--

local logic = {}

logic.INVENTORY   = 0
logic.MOG_SATCHEL = 5
logic.NEXT_FREE_SLOT = 0x52   -- 82: "put it in the next free slot" (XiPackets 0x0029)

-- Crystal and HQ crystal item ids (Fire, Ice, Wind, Earth, Lightning, Water, Light, Dark).
logic.CRYSTALS = {
    [4096] = true, [4097] = true, [4098] = true, [4099] = true,
    [4100] = true, [4101] = true, [4102] = true, [4103] = true,
    [4238] = true, [4239] = true, [4240] = true, [4241] = true,
    [4242] = true, [4243] = true, [4244] = true, [4245] = true,
}

function logic.isCrystal(id)
    return logic.CRYSTALS[id] == true
end

-- Turn a compact recipe row into a table.
function logic.decode(row)
    local r = {
        level   = row[1],
        crystal = row[2],
        result  = row[3],
        qty     = row[4],
        keyItem = row[5],
        name    = row[6],
        ings    = {},
    }
    local i = 7
    while row[i] ~= nil do
        r.ings[#r.ings + 1] = { id = row[i], need = row[i + 1] or 1 }
        i = i + 2
    end
    return r
end

-- Build, once per job, the set of item ids that matter for that job
-- (every ingredient and every crystal used by the job's recipes).
function logic.relevantIds(rows)
    local set = {}
    for _, row in ipairs(rows) do
        set[row[2]] = true
        local i = 7
        while row[i] ~= nil do
            set[row[i]] = true
            i = i + 2
        end
    end
    return set
end

--[[
  Work out how many times a recipe can be made from the counts in "have"
  (have[itemId] = how many are in inventory).
  Returns:
    times    - limited by the scarcest ingredient, crystal included
    parts    - list of { id, need, have, crystal = true/false }
    missingKey - true if the recipe needs a key item the player doesn't have
  hasKeyItem(id) may be nil if key items can't be read; then key items are ignored.
]]--
function logic.evaluate(row, have, hasKeyItem)
    local r = logic.decode(row)
    local parts = {}
    local times = nil

    local crystalHave = have[r.crystal] or 0
    parts[#parts + 1] = { id = r.crystal, need = 1, have = crystalHave, crystal = true }
    times = crystalHave

    for _, ing in ipairs(r.ings) do
        local h = have[ing.id] or 0
        parts[#parts + 1] = { id = ing.id, need = ing.need, have = h, crystal = false }
        local n = math.floor(h / ing.need)
        if n < times then times = n end
    end

    local missingKey = false
    if r.keyItem ~= 0 and hasKeyItem ~= nil then
        missingKey = not hasKeyItem(r.keyItem)
    end
    if missingKey then times = 0 end

    return times, parts, missingKey, r
end

-- Recipes of one job that can be made at least once, best (most makeable) first.
-- Returns a list of { row, times, parts, recipe }.
function logic.craftable(rows, have, hasKeyItem)
    local out = {}
    for _, row in ipairs(rows) do
        local times, parts, _, r = logic.evaluate(row, have, hasKeyItem)
        if times >= 1 then
            out[#out + 1] = { row = row, times = times, parts = parts, recipe = r }
        end
    end
    table.sort(out, function (a, b)
        if a.times ~= b.times then return a.times > b.times end
        if a.recipe.level ~= b.recipe.level then return a.recipe.level > b.recipe.level end
        return a.recipe.name < b.recipe.name
    end)
    return out
end

--[[
  Build the 12-byte outgoing 0x029 ITEM_MOVE packet, exactly as the normal
  client sends it when moving an item to another container:
    0x00 u16 header (id 0x029, size 0x0C -> 0x29, 0x06)
    0x02 u16 sync
    0x04 u32 quantity
    0x08 u8  source container
    0x09 u8  destination container
    0x0A u8  source slot
    0x0B u8  destination slot (0x52 = next free slot)
]]--
function logic.buildMovePacket(qty, fromContainer, toContainer, fromSlot)
    return {
        0x29, 0x06, 0x00, 0x00,
        qty % 256, math.floor(qty / 256) % 256, 0x00, 0x00,
        fromContainer, toContainer, fromSlot, logic.NEXT_FREE_SLOT,
    }
end

-- Mog House storage bags an item may move between Inventory and.
-- Ids from LandSandBoat data/enums/container.yaml:
--   1 Mog Safe, 2 Storage, 4 Mog Locker, 5 Mog Satchel,
--   6 Mog Sack, 7 Mog Case, 9 Mog Safe 2.
logic.STORAGE_BAGS = {
    [1] = true, [2] = true, [4] = true, [5] = true,
    [6] = true, [7] = true, [9] = true,
}

-- Only Inventory -> one storage bag, or one storage bag -> Inventory.
-- Never bag to bag, and never any other container (wardrobes, temporary
-- items, recycle bin, ...).
function logic.isAllowedMove(fromContainer, toContainer)
    return (fromContainer == logic.INVENTORY and logic.STORAGE_BAGS[toContainer] == true)
        or (toContainer == logic.INVENTORY and logic.STORAGE_BAGS[fromContainer] == true)
end

return logic
